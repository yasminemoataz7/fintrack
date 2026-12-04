import 'category_models.dart';

/// CONTRACT (M1 → M2's add-transaction form).
/// Week 5: keyword rules + the user's own past choices.
/// Week 6: Naive Bayes model behind the same interface, so M2's form never
/// changes.
abstract class CategorySuggester {
  /// Suggests a category for a note or merchant text, or null if unsure.
  /// Pass [type] so only income or only expense categories are suggested.
  Future<CategorySuggestion?> suggest(String text, {EntryType? type});

  /// Call when the user saves a transaction, so suggestions learn from
  /// their choices (writes a row to `category_feedback`, works offline).
  Future<void> recordChoice({
    required String text,
    required String chosenCategoryId,
    String? suggestedCategoryId,
  });
}

/// Where a suggestion came from.
enum SuggestionSource { history, keywords, model }

class CategorySuggestion {
  const CategorySuggestion({
    required this.categoryId,
    required this.confidence,
    this.source = SuggestionSource.keywords,
    this.reason,
  });

  final String categoryId;

  /// 0.0 – 1.0, stored in transactions.ai_confidence.
  final double confidence;
  final SuggestionSource source;

  /// Short explanation for debugging, e.g. 'matched "uber"'.
  final String? reason;
}
