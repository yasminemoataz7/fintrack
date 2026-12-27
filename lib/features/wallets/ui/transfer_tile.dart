import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/wallet_models.dart';

/// A transfer in the home feed. Grey and unsigned: the money only changed
/// wallets, so it is neither income nor spending.
class TransferTile extends StatelessWidget {
  const TransferTile({
    super.key,
    required this.transfer,
    required this.from,
    required this.to,
    required this.amount,
  });

  final Transfer transfer;
  final String from;
  final String to;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final date = MaterialLocalizations.of(context).formatMediumDate(transfer.occurredAt);
    return ListTile(
      leading: const CircleAvatar(child: Icon(Icons.swap_horiz, size: 20)),
      title: Text(t.transferBetween(from, to), maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${transfer.note ?? t.transfer} · $date',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        amount,
        style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.grey),
      ),
    );
  }
}
