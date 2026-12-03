import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/category_models.dart';
import '../data/category_repository.dart';
import '../data/category_suggester.dart';
import '../data/keyword_category_suggester.dart';
import '../data/mock_category_repository.dart';

/// TODO(M2): return SupabaseCategoryRepository when not using mocks.
final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => MockCategoryRepository(),
);

final categoriesProvider = StreamProvider.family<List<Category>, EntryType?>(
  (ref, type) => ref.watch(categoryRepositoryProvider).watchCategories(type: type),
);

/// M1 owns this. Week 6: swap to the Naive Bayes implementation.
final categorySuggesterProvider = Provider<CategorySuggester>(
  (ref) => KeywordCategorySuggester(),
);
