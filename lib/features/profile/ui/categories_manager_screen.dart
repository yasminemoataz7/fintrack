import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../core/widgets/load_error_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../categories/data/category_models.dart';
import '../../categories/logic/category_providers.dart';
import '../../categories/ui/category_icons.dart';
import '../../categories/ui/category_labels.dart';

/// Categories manager (M4): the default categories plus the student's own,
/// for expenses and income. Only your own categories can be edited.
class CategoriesManagerScreen extends ConsumerWidget {
  const CategoriesManagerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Builder(builder: (context) {
        return Scaffold(
          appBar: AppBar(
            title: Text(t.categoriesManager),
            bottom: TabBar(tabs: [
              Tab(key: const Key('cat-tab-expense'), text: t.expense),
              Tab(key: const Key('cat-tab-income'), text: t.income),
            ]),
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('category-fab'),
            onPressed: () {
              final type = DefaultTabController.of(context).index == 0 ? EntryType.expense : EntryType.income;
              showCategoryEditor(context, type: type);
            },
            icon: const Icon(Icons.add),
            label: Text(t.addCategory),
          ),
          body: const TabBarView(children: [
            _CategoryList(type: EntryType.expense),
            _CategoryList(type: EntryType.income),
          ]),
        );
      }),
    );
  }
}

class _CategoryList extends ConsumerWidget {
  const _CategoryList({required this.type});
  final EntryType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final categories = ref.watch(categoriesProvider(type));

    return categories.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => LoadErrorView(
        message: t.errGeneric,
        onRetry: () => ref.invalidate(categoriesProvider(type)),
      ),
      data: (all) {
        final mine = all.where((c) => !c.isDefault).toList()
          ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        final defaults = all.where((c) => c.isDefault).toList();
        return ListView(
          key: Key('categories-${type.name}'),
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            _Header(t.myCategories),
            if (mine.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(t.noCustomCategories, style: Theme.of(context).textTheme.bodySmall),
              ),
            for (final c in mine)
              ListTile(
                key: Key('category-${c.id}'),
                leading: _IconBubble(c.icon),
                title: Text(c.name),
                onTap: () => showCategoryEditor(context, type: type, existing: c),
                trailing: IconButton(
                  key: Key('category-delete-${c.id}'),
                  tooltip: t.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(context, ref, c),
                ),
              ),
            _Header(t.defaultCategories),
            for (final c in defaults)
              ListTile(
                key: Key('category-${c.id}'),
                leading: _IconBubble(c.icon),
                title: Text(categoryLabel(t, c)),
                trailing: Tooltip(
                  message: t.defaultCategoryLocked,
                  child: const Icon(Icons.lock_outline, size: 18, color: AppColors.grey),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Category c) async {
    final t = AppLocalizations.of(context);
    final ok = await confirmDelete(context,
        title: t.deleteCategoryTitle, body: t.deleteCategoryBody, keyPrefix: 'category');
    if (!ok) return;
    try {
      await ref.read(categoryRepositoryProvider).deleteCategory(c.id);
    } catch (_) {
      if (context.mounted) showErrorSnackBar(context, t.errGeneric);
    }
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 4),
        child: Text(text, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.mint)),
      );
}

class _IconBubble extends StatelessWidget {
  const _IconBubble(this.icon, {this.selected = false});
  final String? icon;
  final bool selected;

  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: selected ? AppColors.mint : AppColors.mintSoft,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(categoryIcon(icon), color: selected ? Colors.white : AppColors.ink, size: 20),
      );
}

/// Checks a category name: required, at most 30 characters, and not the same
/// as another category of the same type (ignoring case).
String? validateCategoryName(
  AppLocalizations t,
  String? value, {
  required List<Category> sameType,
  String? editingId,
}) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return t.categoryNameRequired;
  if (name.length > 30) return t.nameTooLong(30);
  final wanted = name.toLowerCase();
  final taken = sameType.any((c) =>
      c.id != editingId &&
      (c.name.trim().toLowerCase() == wanted || categoryLabel(t, c).toLowerCase() == wanted));
  if (taken) return t.categoryNameTaken;
  return null;
}

/// Add / edit sheet. [existing] null = new category of [type].
Future<void> showCategoryEditor(BuildContext context, {required EntryType type, Category? existing}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => CategoryEditorSheet(type: type, existing: existing),
    );

class CategoryEditorSheet extends ConsumerStatefulWidget {
  const CategoryEditorSheet({super.key, required this.type, this.existing});
  final EntryType type;
  final Category? existing;

  @override
  ConsumerState<CategoryEditorSheet> createState() => _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends ConsumerState<CategoryEditorSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late String _icon =
      widget.existing?.icon ?? (widget.type == EntryType.expense ? 'more_horiz' : 'attach_money');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = ref.read(categoryRepositoryProvider);
    try {
      final existing = widget.existing;
      if (existing == null) {
        await repo.addCategory(name: _name.text.trim(), type: widget.type, icon: _icon);
      } else {
        await repo.updateCategory(Category(
          id: existing.id,
          name: _name.text.trim(),
          type: existing.type,
          icon: _icon,
        ));
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => _error = AppLocalizations.of(context).errGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final sameType = ref.watch(categoriesProvider(widget.type)).valueOrNull ?? const <Category>[];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.existing == null ? t.addCategory : t.editCategory,
                style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(widget.type == EntryType.expense ? t.expense : t.income,
                textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),
            AppTextField(
              key: const Key('category-name'),
              controller: _name,
              hint: t.categoryName,
              icon: Icons.label_outline,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              validator: (v) =>
                  validateCategoryName(t, v, sameType: sameType, editingId: widget.existing?.id),
            ),
            const SizedBox(height: 16),
            Text(t.categoryIcon, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in pickableCategoryIconNames)
                  Semantics(
                    label: t.categoryIconName(name),
                    button: true,
                    selected: name == _icon,
                    child: InkWell(
                      key: Key('icon-$name'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _icon = name),
                      child: _IconBubble(name, selected: name == _icon),
                    ),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('category-save'),
              onPressed: _busy ? null : _save,
              child: Text(t.save),
            ),
          ],
        ),
      ),
    );
  }
}
