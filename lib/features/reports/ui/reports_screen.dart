import 'package:flutter/material.dart';

import '../../../core/widgets/placeholder_screen.dart';
import '../../../l10n/app_localizations.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) => PlaceholderScreen(
        title: AppLocalizations.of(context).reports,
        owner: 'M5',
        icon: Icons.bar_chart,
      );
}
