import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// "Delete this …?" dialog. True only if the user confirms. Buttons get the
/// keys `<keyPrefix>-delete-cancel` and `<keyPrefix>-delete-confirm`.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String body,
  required String keyPrefix,
}) async {
  final t = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          key: Key('$keyPrefix-delete-cancel'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(t.cancel),
        ),
        TextButton(
          key: Key('$keyPrefix-delete-confirm'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(foregroundColor: Theme.of(dialogContext).colorScheme.error),
          child: Text(t.delete),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
