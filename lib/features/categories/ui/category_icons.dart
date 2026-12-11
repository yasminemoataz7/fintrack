import 'package:flutter/material.dart';

/// Material icon for a category's `icon` column (names used in the SQL seed).
/// Unknown or empty names fall back to a neutral icon.
IconData categoryIcon(String? name) => _icons[name] ?? Icons.label_outline;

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
  'account_balance_wallet': Icons.account_balance_wallet,
  'laptop': Icons.laptop,
  'menu_book': Icons.menu_book,
  'card_giftcard': Icons.card_giftcard,
  'attach_money': Icons.attach_money,
};
