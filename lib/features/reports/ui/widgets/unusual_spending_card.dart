import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/money.dart';
import '../../../../core/widgets/load_error_view.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../categories/ui/category_labels.dart';
import '../../../transactions/logic/transaction_providers.dart';
import '../../data/anomaly_models.dart';
import '../../logic/anomaly_detector.dart';
import '../../logic/anomaly_providers.dart';
import '../../logic/report_providers.dart';
import '../charts/chart_colors.dart';

/// Lists the selected month's unusually high spending days and explains,
/// in plain words, why each one stands out.
class UnusualSpendingCard extends ConsumerWidget {
  const UnusualSpendingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    final anomalies = ref.watch(monthlyAnomaliesProvider);

    final Widget body = anomalies.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => LoadErrorView(
        retryKey: const Key('anomaly-retry'),
        message: t.reportLoadError,
        onRetry: () => ref.invalidate(reportTransactionsProvider),
      ),
      data: (report) {
        if (!report.hasEnoughData) {
          return Text(
            t.reportAnomalyNotEnoughData(AnomalyDetector.baselineDays),
            key: const Key('anomaly-not-enough-data'),
          );
        }
        if (report.isEmpty) {
          return Text(
            t.reportAnomalyNone,
            key: const Key('anomaly-none'),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, anomaly) in report.anomalies.indexed) ...[
              if (index > 0) const Divider(height: 24),
              _AnomalyTile(anomaly: anomaly),
            ],
          ],
        );
      },
    );

    return Card(
      key: const Key('anomaly-card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: ReportChartColors.expense,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t.reportAnomalyTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            body,
            const SizedBox(height: 12),
            Text(t.reportAnomalyExplanation, style: muted),
          ],
        ),
      ),
    );
  }
}

class _AnomalyTile extends ConsumerWidget {
  const _AnomalyTile({required this.anomaly});

  final SpendingAnomaly anomaly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final categories = ref.watch(categoriesByIdProvider);

    final usual = formatEgp(anomaly.mean, locale: locale);
    final times = anomaly.timesUsual;
    final timesText = times == null
        ? null
        : (NumberFormat.decimalPattern(locale)..maximumFractionDigits = 1)
            .format(times);

    String categoryName(String? id) => id == null
        ? t.reportUncategorized
        : switch (categories[id]) {
            final category? => categoryLabel(t, category),
            null => t.reportUnknownCategory,
          };

    final breakdown = anomaly.categories
        .take(3)
        .map(
          (c) =>
              '${categoryName(c.categoryId)} ${formatEgp(c.amount, locale: locale)}',
        )
        .join(' · ');

    return Column(
      key: Key('anomaly-${anomaly.date.day}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                DateFormat.MMMEd(locale).format(anomaly.date),
                style: theme.textTheme.labelLarge,
              ),
            ),
            Text(
              formatEgp(anomaly.amount, locale: locale),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: ReportChartColors.expense,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          timesText == null
              ? t.reportAnomalyAboveUsual(usual)
              : t.reportAnomalyTimesUsual(timesText, usual),
        ),
        Text(
          t.reportAnomalyLimit(formatEgp(anomaly.threshold, locale: locale)),
          style: muted,
        ),
        if (breakdown.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(breakdown, style: muted),
        ],
      ],
    );
  }
}
