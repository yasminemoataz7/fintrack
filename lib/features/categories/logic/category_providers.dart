import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/sync/sync_providers.dart';
import '../data/category_models.dart';
import '../data/category_repository.dart';
import '../data/category_suggester.dart';
import '../data/local_category_suggester.dart';
import '../data/mock_category_repository.dart';

/// TODO(M2): return an offline repository built on
/// `syncedTableProvider('categories')` when not using mocks.
final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => MockCategoryRepository(),
);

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

/// M1 owns this. Week 6: add the Naive Bayes model behind the same interface.
final categorySuggesterProvider = Provider<CategorySuggester>((ref) {
  final feedback = ref.watch(syncedTableProvider('category_feedback'));
  final useMocks = ref.watch(useMocksProvider);
  final repo = ref.watch(categoryRepositoryProvider);
  final categories = ref.watch(syncedTableProvider('categories'));

  return LocalCategorySuggester(
    loadCategories: useMocks
        ? () => repo.getCategories()
        : () async => (await categories.getAll()).map(Category.fromJson).toList(),
    loadFeedback: feedback.getAll,
    saveFeedback: feedback.save,
  );
});
