import '../../../l10n/app_localizations.dart';
import '../data/category_models.dart';

/// The name to show for a category. Default categories are stored in English
/// and translated here; the user's own categories stay as typed. Compare and
/// save `category.name`, never this label.
String categoryLabel(AppLocalizations t, Category c) {
  if (!c.isDefault) return c.name;
  final slug = c.name.toLowerCase().replaceAll(RegExp('[^a-z]+'), '_');
  return t.defaultCategoryName('cat_$slug', c.name);
}
