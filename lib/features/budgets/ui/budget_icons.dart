import 'package:flutter/material.dart';

/// Categories store a Material icon *name* (see the SQL seed). Flutter can't
/// look icons up by name at runtime, so the default ones are mapped here.
const _icons = <String, IconData>{
  'restaurant': Icons.restaurant,
  'local_grocery_store': Icons.local_grocery_store,
  'directions_bus': Icons.directions_bus,
  'home': Icons.home,
  'phone_android': Icons.phone_android,
  'school': Icons.school,
  'movie': Icons.movie,
  'shopping_bag': Icons.shopping_bag,
  'local_hospital': Icons.local_hospital,
  'subscriptions': Icons.subscriptions,
  'more_horiz': Icons.more_horiz,
  // income
  'account_balance_wallet': Icons.account_balance_wallet,
  'laptop': Icons.laptop,
  'menu_book': Icons.menu_book,
  'card_giftcard': Icons.card_giftcard,
  'attach_money': Icons.attach_money,
};

IconData budgetIconFor(String? name) => _icons[name] ?? Icons.category_outlined;
