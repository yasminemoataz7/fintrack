import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/sync/sync_providers.dart';
import '../data/category_models.dart';
import '../data/category_repository.dart';
import '../data/category_suggester.dart';
import '../data/local_category_repository.dart';
import '../data/local_category_suggester.dart';
import '../data/mock_category_repository.dart';
import 'category_model_trainer.dart';
import 'naive_bayes.dart';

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

/// Retrains the user's Naive Bayes model on Supabase (Edge Function).
final categoryModelTrainerProvider = Provider<CategoryModelTrainer>((ref) {
  final useMocks = ref.watch(useMocksProvider);
  final trainer = CategoryModelTrainer(
    sync: ref.watch(syncServiceProvider),
    callEdgeFunction: () async {
      if (useMocks) return const {'trained_on': 0};
      final res = await ref.read(supabaseClientProvider).functions.invoke('train-category-model');
      final data = res.data;
      return data is Map ? Map<String, dynamic>.from(data) : null;
    },
  );
  ref.onDispose(trainer.dispose);
  return trainer;
});

/// The user's trained model row (download only); null until first training.
final categoryModelRowProvider = StreamProvider<Map<String, dynamic>?>(
  (ref) => ref
      .watch(syncedTableProvider('category_models'))
      .watchAll()
      .map((rows) => rows.isEmpty ? null : rows.first),
);

/// M1 owns this: history → Naive Bayes model → keywords.
final categorySuggesterProvider = Provider<CategorySuggester>((ref) {
  final feedback = ref.watch(syncedTableProvider('category_feedback'));
  final models = ref.watch(syncedTableProvider('category_models'));
  final useMocks = ref.watch(useMocksProvider);
  final repo = ref.watch(categoryRepositoryProvider);
  final categories = ref.watch(syncedTableProvider('categories'));

  // Parse the model once per version, not on every keystroke.
  NaiveBayesModel? cachedModel;
  String? cachedVersion;
  Future<NaiveBayesModel?> loadModel() async {
    final rows = await models.getAll();
    if (rows.isEmpty) return null;
    final row = rows.first;
    final version = '${row['updated_at']}';
    if (cachedModel == null || version != cachedVersion) {
      final json = row['model'];
      if (json is! Map) return null;
      cachedModel = NaiveBayesModel.fromJson(Map<String, dynamic>.from(json));
      cachedVersion = version;
    }
    return cachedModel;
  }

  return LocalCategorySuggester(
    loadCategories: useMocks
        ? () => repo.getCategories()
        : () async => (await categories.getAll()).map(Category.fromJson).toList(),
    loadFeedback: feedback.getAll,
    saveFeedback: feedback.save,
    loadModel: loadModel,
    onChoiceRecorded: () => ref.read(categoryModelTrainerProvider).schedule(),
  );
});
