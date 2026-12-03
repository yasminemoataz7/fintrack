enum EntryType { income, expense }

/// Mirrors the `categories` table. `isDefault` = shared default (user_id null).
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.type,
    this.icon,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final EntryType type;

  /// Material icon name, e.g. 'restaurant'.
  final String? icon;
  final bool isDefault;

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: j['id'] as String,
        name: j['name'] as String,
        type: EntryType.values.byName(j['type'] as String),
        icon: j['icon'] as String?,
        isDefault: j['user_id'] == null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'icon': icon,
      };
}
