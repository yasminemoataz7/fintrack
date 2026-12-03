/// CONTRACT (M1 → M2's add-transaction form).
/// Week 5: keyword rules. Week 6: Naive Bayes Edge Function behind the same
/// interface, so M2's form never changes.
abstract class CategorySuggester {
  /// Suggests a category for a note or merchant text, or null if unsure.
  Future<CategorySuggestion?> suggest(String text);

  /// Call when the user saves a transaction, so suggestions learn from
  /// corrections (writes a row to `category_feedback`).
  Future<void> recordChoice({
    required String text,
    required String chosenCategoryId,
    String? suggestedCategoryId,
  });
}

class CategorySuggestion {
  const CategorySuggestion({required this.categoryId, required this.confidence});

  final String categoryId;

  /// 0.0 – 1.0, stored in transactions.ai_confidence.
  final double confidence;
}
