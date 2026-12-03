import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Temporary screen for modules that are not built yet.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title, required this.owner, this.icon});

  final String title;
  final String owner;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon ?? Icons.construction, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(AppLocalizations.of(context).comingSoon(owner)),
          ],
        ),
      ),
    );
  }
}
