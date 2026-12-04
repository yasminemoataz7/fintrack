import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../data/category_models.dart';
import '../data/category_suggester.dart';
import '../logic/category_providers.dart';
import 'category_suggestion_chip.dart';

final _feedbackRowsProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) => ref.watch(syncedTableProvider('category_feedback')).watchAll(),
);

/// Developer tool (debug builds only): try auto-categorisation by hand.
/// Type a note, see the suggestion, pick a category and save it — then type
/// the same text again to see the app learn.
class CategoriseTestScreen extends ConsumerStatefulWidget {
  const CategoriseTestScreen({super.key});

  @override
  ConsumerState<CategoriseTestScreen> createState() => _CategoriseTestScreenState();
}

class _CategoriseTestScreenState extends ConsumerState<CategoriseTestScreen> {
  final _note = TextEditingController();
  EntryType _type = EntryType.expense;
  String? _chosenId;
  CategorySuggestion? _suggestion;
  bool _busy = false;
  bool _training = false;

  Future<void> _train() async {
    setState(() => _training = true);
    final message = await ref.read(categoryModelTrainerProvider).trainNow();
    if (!mounted) return;
    setState(() => _training = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final chosen = _chosenId;
    if (chosen == null || _note.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      await ref.read(categorySuggesterProvider).recordChoice(
            text: _note.text,
            chosenCategoryId: chosen,
            suggestedCategoryId: _suggestion?.categoryId,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved. Type the same text again to see it learned.')),
      );
      setState(() {
        _note.clear();
        _chosenId = null;
      });
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(pickableCategoriesProvider(_type)).valueOrNull ?? const <Category>[];
    final feedback = ref.watch(_feedbackRowsProvider).valueOrNull ?? const [];
    final names = {for (final c in categories) c.id: c.name};
    final modelRow = ref.watch(categoryModelRowProvider).valueOrNull;
    final s = _suggestion;

    return Scaffold(
      appBar: AppBar(title: const Text('Categorisation test')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<EntryType>(
            segments: const [
              ButtonSegment(value: EntryType.expense, label: Text('Expense')),
              ButtonSegment(value: EntryType.income, label: Text('Income')),
            ],
            selected: {_type},
            onSelectionChanged: (v) => setState(() {
              _type = v.first;
              _chosenId = null;
            }),
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _note,
            hint: 'Note or merchant, e.g. "Uber to campus" or "كشري"',
            icon: Icons.edit_note,
            textInputAction: TextInputAction.done,
          ),
          CategorySuggestionChip(
            textController: _note,
            type: _type,
            categories: categories,
            selectedCategoryId: _chosenId,
            onSuggestion: (v) => setState(() => _suggestion = v),
            onUse: (v) => setState(() => _chosenId = v.categoryId),
          ),
          if (s != null) ...[
            const SizedBox(height: 8),
            Text(
              'Why: ${s.reason ?? '-'} · source: ${s.source.name} · '
              'confidence: ${(s.confidence * 100).round()}%',
              style: const TextStyle(fontSize: 11, color: AppColors.grey),
            ),
          ],
          const SizedBox(height: 20),
          const Text('Category', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          if (categories.isEmpty)
            const Text(
              'No categories on this phone yet. Go to Profile → Sync now.',
              style: TextStyle(color: AppColors.grey, fontSize: 12),
            ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final c in categories)
                ChoiceChip(
                  label: Text(c.name),
                  selected: c.id == _chosenId,
                  selectedColor: AppColors.mint.withValues(alpha: 0.2),
                  onSelected: (_) => setState(() => _chosenId = c.id),
                ),
            ],
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Save choice (teaches the app)',
            busy: _busy,
            onPressed: _chosenId == null ? null : _save,
          ),
          const SizedBox(height: 24),
          _ModelCard(row: modelRow, training: _training, onTrain: _train),
          const SizedBox(height: 24),
          Text(
            'Saved choices (${feedback.length})',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          for (final row in feedback.reversed.take(8))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.history, size: 18),
              title: Text('${row['text']}'),
              trailing: Text(
                names[row['chosen_category_id']] ?? '…',
                style: const TextStyle(color: AppColors.mint),
              ),
            ),
        ],
      ),
    );
  }
}

/// What the Naive Bayes model has learned, plus a "Train now" button.
class _ModelCard extends StatelessWidget {
  const _ModelCard({required this.row, required this.training, required this.onTrain});

  final Map<String, dynamic>? row;
  final bool training;
  final VoidCallback onTrain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = row;
    final trainedOn = (r?['trained_on'] as num?)?.toInt() ?? 0;
    final accuracy = r?['accuracy'] as num?;
    final updated = DateTime.tryParse('${r?['updated_at']}')?.toLocal();

    final String status;
    if (r == null) {
      status = 'No model yet. Save at least 5 choices, then tap "Train model now".';
    } else if (trainedOn < 5) {
      status = 'Learned from $trainedOn choices. Needs 5 before it is used.';
    } else {
      status = 'Learned from $trainedOn choices'
          '${accuracy == null ? ' (accuracy shown from 10 choices)' : ' · accuracy ${(accuracy * 100).round()}%'}';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerTheme.color ?? AppColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.psychology_outlined, color: AppColors.mint),
              SizedBox(width: 8),
              Text('Naive Bayes model', style: TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 8),
          Text(status, style: const TextStyle(fontSize: 13)),
          if (updated != null)
            Text(
              'Last trained ${TimeOfDay.fromDateTime(updated).format(context)}',
              style: const TextStyle(fontSize: 12, color: AppColors.grey),
            ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: training ? null : onTrain,
            icon: training
                ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.model_training),
            label: Text(training ? 'Training…' : 'Train model now'),
          ),
        ],
      ),
    );
  }
}
