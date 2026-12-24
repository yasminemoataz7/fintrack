import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/sync/sync_providers.dart';
import '../data/category_models.dart';
import '../data/category_repository.dart';
import '../data/local_category_repository.dart';
import '../data/mock_category_repository.dart';

/// Mock data in mock mode, otherwise offline-first (Drift + sync).
final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  if (ref.watch(useMocksProvider)) return MockCategoryRepository();
  return LocalCategoryRepository(ref.watch(syncedTableProvider('categories')));
});

final categoriesProvider = StreamProvider.family<List<Category>, EntryType?>(
      (ref, type) => ref.watch(categoryRepositoryProvider).watchCategories(type: type),
);

/// Categories the user can pick from (defaults + their own), read from the
/// phone so it works offline. Mock mode uses the mock repository.
final pickableCategoriesProvider = StreamProvider.family<List<Category>, EntryType>((ref, type) {
  if (ref.watch(useMocksProvider)) {
    return ref.watch(categoryRepositoryProvider).watchCategories(type: type);
  }
  return ref.watch(syncedTableProvider('categories')).watchAll().map(
        (rows) => rows.map(Category.fromJson).where((c) => c.type == type).toList()
      ..sort((a, b) => a.name.compareTo(b.name)),
  );
});