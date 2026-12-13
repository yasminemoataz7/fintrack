import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../../logic/report_providers.dart';

class ReportMonthSelector extends ConsumerWidget {
  const ReportMonthSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final selectedMonth = ref.watch(selectedReportMonthProvider);

    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);

    final canGoNext = selectedMonth.isBefore(currentMonth);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      child: Card(
        child: Row(
          children: [
            IconButton(
              key: const Key('reports-previous-month'),
              tooltip: t.previousMonth,
              icon: const Icon(Icons.chevron_left),
              onPressed: () {
                ref.read(selectedReportMonthProvider.notifier).state = DateTime(
                  selectedMonth.year,
                  selectedMonth.month - 1,
                );
              },
            ),
            Expanded(
              child: Text(
                DateFormat.yMMMM(locale).format(selectedMonth),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            IconButton(
              key: const Key('reports-next-month'),
              tooltip: t.nextMonth,
              icon: const Icon(Icons.chevron_right),
              onPressed: canGoNext
                  ? () {
                      ref
                          .read(
                            selectedReportMonthProvider.notifier,
                          )
                          .state = DateTime(
                        selectedMonth.year,
                        selectedMonth.month + 1,
                      );
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
