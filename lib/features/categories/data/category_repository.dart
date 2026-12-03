import 'category_models.dart';

/// CONTRACT (M2 data, M4 manager screen, M1 auto-categorisation).
abstract class CategoryRepository {
  /// Defaults + the user's own categories, optionally filtered by type.
  Stream<List<Category>> watchCategories({EntryType? type});
  Future<List<Category>> getCategories({EntryType? type});
  Future<Category> addCategory({required String name, required EntryType type, String? icon});
  Future<void> updateCategory(Category category);

  /// Only the user's own categories can be deleted, not defaults.
  Future<void> deleteCategory(String id);
}
