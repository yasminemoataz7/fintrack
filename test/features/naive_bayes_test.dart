import 'dart:convert';

import 'package:fintrack/features/categories/logic/naive_bayes.dart';
import 'package:flutter_test/flutter_test.dart';

// Fixtures produced by the REAL Edge Function code
// (supabase/functions/train-category-model/naive_bayes.ts) so these tests
// prove the phone predicts exactly like the server trains.
const _modelFromEdgeFunction = r'''{"version": 1, "vocab_size": 37, "total_docs": 15, "classes": {"transport": {"docs": 6, "total": 17, "words": {"ride": 1, "to": 3, "zayed": 2, "trip": 1, "home": 1, "uber": 1, "campus": 1, "careem": 1, "maadi": 1, "metro": 1, "ticket": 1, "مواصلات": 1, "للجامعه": 1, "جامعه": 1}}, "food": {"docs": 5, "total": 13, "words": {"lunch": 2, "in": 1, "zayed": 1, "koshary": 1, "pizza": 1, "with": 1, "friends": 1, "talabat": 1, "dinner": 1, "coffee": 1, "before": 1, "class": 1}}, "groceries": {"docs": 4, "total": 12, "words": {"carrefour": 1, "weekly": 1, "shopping": 1, "milk": 1, "and": 1, "bread": 1, "kazyon": 1, "groceries": 1, "عيش": 1, "من": 1, "الفرن": 1, "فرن": 1}}}}''';

const _examples = [
    ("ride to Zayed", 'transport'),
    ("Zayed trip home", 'transport'),
    ("uber to campus", 'transport'),
    ("careem to Maadi", 'transport'),
    ("metro ticket", 'transport'),
    ("lunch in Zayed", 'food'),
    ("koshary lunch", 'food'),
    ("pizza with friends", 'food'),
    ("talabat dinner", 'food'),
    ("coffee before class", 'food'),
    ("carrefour weekly shopping", 'groceries'),
    ("milk and bread", 'groceries'),
    ("kazyon groceries", 'groceries'),
    ("عيش من الفرن", 'groceries'),
    ("مواصلات للجامعة", 'transport'),
];

/// (text, expected label, expected probability) from the TypeScript code.
const _expected = <(String, String?, double?)>[
    ("Zayed again", 'transport', 0.5420353982300884),
    ("lunch in Maadi", 'food', 0.6853083205251427),
    ("bread from carrefour", 'groceries', 0.6215443779168863),
    ("uber", 'transport', 0.5502526670409882),
    ("عيش", 'groceries', 0.4360993337371289),
    ("الجامعة", 'transport', 0.5502526670409882),
    ("xyz qwerty", null, null),
];

void main() {
  final serverModel = NaiveBayesModel.fromJson(
    Map<String, dynamic>.from(jsonDecode(_modelFromEdgeFunction) as Map),
  );

  test('features match the server', () {
    expect(modelFeatures('تذكرة المترو 50'), ['تذكره', 'المترو', 'مترو']);
    expect(modelFeatures('Uber 50 to Zayed'), ['uber', 'to', 'zayed']);
  });

  test('phone predictions equal the Edge Function predictions', () {
    for (final (text, label, probability) in _expected) {
      final p = serverModel.predict(text);
      expect(p?.label, label, reason: text);
      if (probability != null) expect(p!.probability, closeTo(probability, 1e-9), reason: text);
    }
  });

  test('training on the phone gives the same model as the server', () {
    final local = NaiveBayesModel.train(_examples);
    expect(local.totalDocs, serverModel.totalDocs);
    expect(local.vocabSize, serverModel.vocabSize);
    for (final label in serverModel.classes.keys) {
      expect(local.classes[label]!.words, serverModel.classes[label]!.words);
      expect(local.classes[label]!.total, serverModel.classes[label]!.total);
    }
  });

  test('learns words no keyword rule knows', () {
    expect(serverModel.predict('Zayed again')!.label, 'transport');
  });

  test('empty model or unknown words → no prediction', () {
    expect(NaiveBayesModel.train(const []).predict('uber'), isNull);
    expect(serverModel.predict('xyz qwerty'), isNull);
  });
}
