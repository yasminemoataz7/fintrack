import '../../../core/data/in_memory_table.dart';
import 'category_models.dart';
import 'category_repository.dart';

/// Same defaults as the SQL seed in fintrack_schema.sql.
const defaultCategories = <Category>[
  Category(id: 'c-food', name: 'Food & Drinks', icon: 'restaurant', type: EntryType.expense, isDefault: true),
  Category(id: 'c-groceries', name: 'Groceries', icon: 'local_grocery_store', type: EntryType.expense, isDefault: true),
  Category(id: 'c-transport', name: 'Transport', icon: 'directions_bus', type: EntryType.expense, isDefault: true),
  Category(id: 'c-rent', name: 'Rent & Housing', icon: 'home', type: EntryType.expense, isDefault: true),
  Category(id: 'c-mobile', name: 'Mobile & Internet', icon: 'phone_android', type: EntryType.expense, isDefault: true),
  Category(id: 'c-education', name: 'Education', icon: 'school', type: EntryType.expense, isDefault: true),
  Category(id: 'c-fun', name: 'Entertainment', icon: 'movie', type: EntryType.expense, isDefault: true),
  Category(id: 'c-shopping', name: 'Shopping', icon: 'shopping_bag', type: EntryType.expense, isDefault: true),
  Category(id: 'c-health', name: 'Health', icon: 'local_hospital', type: EntryType.expense, isDefault: true),
  Category(id: 'c-subs', name: 'Subscriptions', icon: 'subscriptions', type: EntryType.expense, isDefault: true),
  Category(id: 'c-other', name: 'Other', icon: 'more_horiz', type: EntryType.expense, isDefault: true),
  Category(id: 'c-allowance', name: 'Allowance', icon: 'account_balance_wallet', type: EntryType.income, isDefault: true),
  Category(id: 'c-freelance', name: 'Freelance', icon: 'laptop', type: EntryType.income, isDefault: true),
  Category(id: 'c-tutoring', name: 'Tutoring', icon: 'menu_book', type: EntryType.income, isDefault: true),
  Category(id: 'c-gift', name: 'Gift', icon: 'card_giftcard', type: EntryType.income, isDefault: true),
  Category(id: 'c-other-income', name: 'Other income', icon: 'attach_money', type: EntryType.income, isDefault: true),
];

class MockCategoryRepository implements CategoryRepository {
  final _table = InMemoryTable<Category>(defaultCategories);

  List<Category> _filter(List<Category> all, EntryType? type) =>
      type == null ? all : all.where((c) => c.type == type).toList();

  @override
  Stream<List<Category>> watchCategories({EntryType? type}) =>
      _table.watch().map((all) => _filter(all, type));

  @override
  Future<List<Category>> getCategories({EntryType? type}) async => _filter(_table.rows, type);

  @override
  Future<Category> addCategory({required String name, required EntryType type, String? icon}) async {
    final c = Category(id: mockId('c'), name: name, type: type, icon: icon);
    _table.insert(c);
    return c;
  }

  @override
  Future<void> updateCategory(Category category) async =>
      _table.replaceWhere((c) => c.id == category.id, category);

  @override
  Future<void> deleteCategory(String id) async =>
      _table.removeWhere((c) => c.id == id && !c.isDefault);
}
