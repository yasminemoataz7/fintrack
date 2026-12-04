import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/category_models.dart';
import '../data/category_suggester.dart';
import '../logic/category_providers.dart';

/// "✨ Suggested: Transport" chip for M2's add-transaction form.
///
/// Put it under the note / merchant field:
/// ```dart
/// CategorySuggestionChip(
///   textController: _note,
///   type: _type,                       // EntryType.expense / income
///   categories: categories,            // what the picker shows
///   selectedCategoryId: _categoryId,   // hides the chip once it's chosen
///   onUse: (s) => setState(() {
///     _categoryId = s.categoryId;
///     _aiConfidence = s.confidence;    // save in transactions.ai_confidence
///     _suggestedId = s.categoryId;     // pass to recordChoice when saving
///   }),
/// )
/// ```
/// When the transaction is saved, call
/// `ref.read(categorySuggesterProvider).recordChoice(...)` so the app learns.
class CategorySuggestionChip extends ConsumerStatefulWidget {
  const CategorySuggestionChip({
    super.key,
    required this.textController,
    required this.type,
    required this.categories,
    required this.onUse,
    this.selectedCategoryId,
    this.onSuggestion,
  });

  final TextEditingController textController;
  final EntryType type;
  final List<Category> categories;
  final String? selectedCategoryId;

  /// The user tapped the chip.
  final ValueChanged<CategorySuggestion> onUse;

  /// Every time the suggestion changes (null = no suggestion). Optional.
  final ValueChanged<CategorySuggestion?>? onSuggestion;

  @override
  ConsumerState<CategorySuggestionChip> createState() => _CategorySuggestionChipState();
}

class _CategorySuggestionChipState extends ConsumerState<CategorySuggestionChip> {
  CategorySuggestion? _suggestion;
  Timer? _debounce;
  String _lastText = '';
  int _request = 0;

  @override
  void initState() {
    super.initState();
    widget.textController.addListener(_onTextChanged);
    _lastText = widget.textController.text;
    if (_lastText.trim().isNotEmpty) _lookup();
  }

  @override
  void didUpdateWidget(CategorySuggestionChip old) {
    super.didUpdateWidget(old);
    if (old.textController != widget.textController) {
      old.textController.removeListener(_onTextChanged);
      widget.textController.addListener(_onTextChanged);
    }
    if (old.type != widget.type) _lookup();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.textController.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    final text = widget.textController.text;
    if (text == _lastText) return; // cursor moved, text unchanged
    _lastText = text;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _lookup);
  }

  Future<void> _lookup() async {
    final request = ++_request;
    final text = widget.textController.text;
    final result = text.trim().isEmpty
        ? null
        : await ref.read(categorySuggesterProvider).suggest(text, type: widget.type);
    if (!mounted || request != _request) return; // a newer lookup started
    setState(() => _suggestion = result);
    widget.onSuggestion?.call(result);
  }

  @override
  Widget build(BuildContext context) {
    final s = _suggestion;
    Category? category;
    if (s != null) {
      for (final c in widget.categories) {
        if (c.id == s.categoryId) category = c;
      }
    }
    final show = s != null && category != null && category.id != widget.selectedCategoryId;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: AlignmentDirectional.topStart,
      child: !show
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Material(
                  color: isDark ? AppColors.mint.withValues(alpha: 0.15) : AppColors.mintSoft,
                  shape: const StadiumBorder(side: BorderSide(color: AppColors.mint)),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => widget.onUse(s),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.auto_awesome, size: 16, color: AppColors.mint),
                          const SizedBox(width: 6),
                          Text(
                            AppLocalizations.of(context).suggestedCategory(category.name),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.mint,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppLocalizations.of(context).tapToUse,
                            style: const TextStyle(fontSize: 11, color: AppColors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
