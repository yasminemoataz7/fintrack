import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/categories/data/category_suggester.dart';
import 'package:fintrack/features/categories/data/local_category_suggester.dart';
import 'package:fintrack/features/categories/data/mock_category_repository.dart';
import 'package:fintrack/features/categories/logic/naive_bayes.dart';
import 'package:fintrack/features/categories/logic/text_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<Map<String, dynamic>> feedback;
  late LocalCategorySuggester suggester;
  var clock = 0;

  setUp(() {
    feedback = [];
    clock = 0;
    suggester = LocalCategorySuggester(
      loadCategories: () async => defaultCategories,
      loadFeedback: () async => feedback,
      saveFeedback: (row) async {
        feedback.add({...row, 'updated_at': '2026-12-04T10:00:${(clock++).toString().padLeft(2, '0')}Z'});
        return null;
      },
    );
  });

  Future<String?> idFor(String text, {EntryType? type}) async =>
      (await suggester.suggest(text, type: type))?.categoryId;

  group('normalizeText', () {
    test('cleans English', () => expect(normalizeText('  Uber  to CAMPUS!! '), 'uber to campus'));
    test('unifies Arabic letters and removes diacritics', () {
      expect(normalizeText('الكُشري'), 'الكشري');
      expect(normalizeText('أكلة'), 'اكله');
      expect(normalizeText('مستشفى'), 'مستشفي');
    });
    test('Arabic prefixes', () {
      expect(arabicStem('والمترو'), 'مترو');
      expect(arabicStem('بالكارت'), 'كارت');
    });
  });

  group('keyword rules', () {
    test('English merchants', () async {
      expect(await idFor('Uber to campus'), 'c-transport');
      expect(await idFor('Talabat order'), 'c-food');
      expect(await idFor('Carrefour'), 'c-groceries');
      expect(await idFor('Vodafone recharge'), 'c-mobile');
      expect(await idFor('Netflix'), 'c-subs');
    });

    test('Arabic and Egyptian words', () async {
      expect(await idFor('كشري التحرير'), 'c-food');
      expect(await idFor('تذكرة المترو'), 'c-transport');
      expect(await idFor('اشتراك نتفليكس'), 'c-subs');
      expect(await idFor('دوا من الصيدلية'), 'c-health');
    });

    test('whole words only: "business" is not "bus"', () async {
      expect(await idFor('business lunch'), 'c-food');
    });

    test('phrases beat single words', () async {
      expect(await idFor('Metro Market'), 'c-groceries');
      expect(await idFor('gas bill'), 'c-rent');
      expect(await idFor('uber eats'), 'c-food');
    });

    test('plural / longer words still match', () async {
      expect(await idFor('bought books'), 'c-education');
    });

    test('income vs expense filter', () async {
      expect(await idFor('freelance project on upwork', type: EntryType.income), 'c-freelance');
      expect(await idFor('Uber', type: EntryType.income), isNull);
    });

    test('unknown text → no suggestion', () async {
      expect(await idFor('xyz qwerty'), isNull);
      expect(await idFor('   '), isNull);
    });
  });

  group('learning from choices', () {
    test('exact text the user categorised before wins over keywords', () async {
      // Keywords say Food, but this user files "Talabat" under Gift.
      await suggester.recordChoice(text: 'Talabat', chosenCategoryId: 'c-gift');
      final s = await suggester.suggest('talabat');
      expect(s!.categoryId, 'c-gift');
      expect(s.source, SuggestionSource.history);
      expect(s.confidence, greaterThan(0.9));
    });

    test('same merchant (first word) is reused', () async {
      await suggester.recordChoice(text: 'Ahmed', chosenCategoryId: 'c-gift');
      expect(await idFor('ahmed birthday dinner'), 'c-gift');
    });

    test('the newest choice wins', () async {
      await suggester.recordChoice(text: 'Spinneys', chosenCategoryId: 'c-groceries');
      await suggester.recordChoice(text: 'Spinneys', chosenCategoryId: 'c-food');
      expect(await idFor('spinneys'), 'c-food');
    });

    test('saved feedback has the right columns', () async {
      await suggester.recordChoice(
        text: '  Uber  ',
        chosenCategoryId: 'c-transport',
        suggestedCategoryId: 'c-transport',
      );
      expect(feedback.single['text'], 'Uber');
      expect(feedback.single['chosen_category_id'], 'c-transport');
      expect(feedback.single['suggested_category_id'], 'c-transport');
    });

    test('empty text is not saved', () async {
      await suggester.recordChoice(text: '  ', chosenCategoryId: 'c-food');
      expect(feedback, isEmpty);
    });
  });

  group('Naive Bayes model', () {
    // The user files trips to "Zayed" under Transport; no keyword knows "Zayed".
    final model = NaiveBayesModel.train(const [
      ('ride to Zayed', 'c-transport'),
      ('Zayed trip home', 'c-transport'),
      ('back from Zayed', 'c-transport'),
      ('koshary lunch', 'c-food'),
      ('pizza with friends', 'c-food'),
      ('milk and bread', 'c-groceries'),
    ]);

    LocalCategorySuggester withModel(NaiveBayesModel? m, {List<Map<String, dynamic>>? history}) =>
        LocalCategorySuggester(
          loadCategories: () async => defaultCategories,
          loadFeedback: () async => history ?? const [],
          saveFeedback: (_) async => null,
          loadModel: () async => m,
        );

    test('suggests from learned words', () async {
      final s = await withModel(model).suggest('Zayed again');
      expect(s!.categoryId, 'c-transport');
      expect(s.source, SuggestionSource.model);
    });

    test('not used until it has learned from 5 choices', () async {
      final tiny = NaiveBayesModel.train(const [('ride to Zayed', 'c-transport')]);
      expect(await withModel(tiny).suggest('Zayed again'), isNull);
    });

    test('exact history still wins over the model', () async {
      final s = await withModel(model, history: [
        {'text': 'Zayed again', 'chosen_category_id': 'c-gift', 'updated_at': '2026-12-04T10:00:00Z'},
      ]).suggest('zayed again');
      expect(s!.categoryId, 'c-gift');
      expect(s.source, SuggestionSource.history);
    });

    test('keywords still work for words the model never saw', () async {
      final s = await withModel(model).suggest('Netflix');
      expect(s!.categoryId, 'c-subs');
      expect(s.source, SuggestionSource.keywords);
    });

    test('saving a choice asks for retraining', () async {
      var asked = 0;
      final sug = LocalCategorySuggester(
        loadCategories: () async => defaultCategories,
        loadFeedback: () async => const [],
        saveFeedback: (_) async => null,
        onChoiceRecorded: () => asked++,
      );
      await sug.recordChoice(text: 'Zayed', chosenCategoryId: 'c-transport');
      expect(asked, 1);
    });
  });
}
