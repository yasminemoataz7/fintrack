import '../../../core/sync/synced_table.dart';
import 'category_models.dart';
import 'category_repository.dart';

/// Offline-first categories: shared defaults (user_id = null, downloaded by
/// sync) + the user's own. Used by M4's categories manager.
class LocalCategoryRepository implements CategoryRepository {
  LocalCategoryRepository(this._categories);

  final SyncedTable _categories;

  static List<Category> _parse(List<Map<String, dynamic>> rows, EntryType? type) => rows
      .map(Category.fromJson)
      .where((c) => type == null || c.type == type)
      .toList()
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  @override
  Stream<List<Category>> watchCategories({EntryType? type}) =>
      _categories.watchAll().map((rows) => _parse(rows, type));

  @override
  Future<List<Category>> getCategories({EntryType? type}) async =>
      _parse(await _categories.getAll(), type);

  @override
  Future<Category> addCategory({required String name, required EntryType type, String? icon}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('Category name is required');
    final saved = await _categories.save({'name': trimmed, 'type': type.name, 'icon': icon});
    return Category.fromJson(saved);
  }

  @override
  Future<void> updateCategory(Category category) async {
    final existing = await _categories.get(category.id);
    if (existing == null) throw StateError('Category not found');
    if (existing['user_id'] == null) throw ArgumentError('Default categories cannot be edited');
    await _categories.save({...existing, ...category.toJson()});
  }

  @override
  Future<void> deleteCategory(String id) async {
    final existing = await _categories.get(id);
    if (existing == null || existing['user_id'] == null) return; // defaults stay
    await _categories.delete(id);
  }
}
