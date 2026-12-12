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
  // Extra icons for custom categories (M4's categories manager).
  'local_cafe': Icons.local_cafe,
  'fastfood': Icons.fastfood,
  'local_taxi': Icons.local_taxi,
  'local_gas_station': Icons.local_gas_station,
  'flight': Icons.flight,
  'sports_esports': Icons.sports_esports,
  'fitness_center': Icons.fitness_center,
  'checkroom': Icons.checkroom,
  'spa': Icons.spa,
  'pets': Icons.pets,
  'celebration': Icons.celebration,
  'volunteer_activism': Icons.volunteer_activism,
  'work': Icons.work_outline,
  'savings': Icons.savings_outlined,
  'music_note': Icons.music_note,
  'build': Icons.build_outlined,
  'local_laundry_service': Icons.local_laundry_service,
  'print': Icons.print_outlined,
};

/// Icon names offered when the user creates a category, in display order.
List<String> get pickableCategoryIconNames => _icons.keys.toList();
