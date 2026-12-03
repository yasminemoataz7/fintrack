import 'package:flutter/material.dart';

import '../../../core/widgets/placeholder_screen.dart';
import '../../../l10n/app_localizations.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) => PlaceholderScreen(
        title: AppLocalizations.of(context).budgets,
        owner: 'M3',
        icon: Icons.pie_chart,
      );
}
