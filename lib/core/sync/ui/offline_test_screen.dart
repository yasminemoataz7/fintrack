import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/app_theme.dart';
import '../../widgets/error_snackbar.dart';
import '../sync_models.dart';
import '../sync_providers.dart';
import '../synced_table.dart';

final _localWalletsProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) => ref.watch(syncedTableProvider('wallets')).watchAll(),
);

/// Developer tool (debug builds only): try offline sync by hand using
/// wallets. Add / rename / delete while offline, then go online and sync.
class OfflineTestScreen extends ConsumerWidget {
  const OfflineTestScreen({super.key});

  static String _clock() {
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(n.hour)}:${two(n.minute)}:${two(n.second)}';
  }

  Future<void> _run(BuildContext context, Future<Object?> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted) showErrorSnackBar(context, e);
    }
  }

  Future<void> _rename(BuildContext context, SyncedTable table, Map<String, dynamic> row) async {
    final controller = TextEditingController(text: row['name'] as String? ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename wallet'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || !context.mounted) return;
    await _run(context, () => table.save({...row, 'name': name}));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncStatusProvider).valueOrNull ?? SyncStatus.initial;
    final pending = ref.watch(pendingChangesCountProvider).valueOrNull ?? 0;
    final wallets = ref.watch(_localWalletsProvider);
    final table = ref.watch(syncedTableProvider('wallets'));
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Offline test')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.mint,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add test wallet'),
        onPressed: () => _run(
          context,
          () => table.save({'name': 'Test wallet ${_clock()}', 'type': 'cash', 'balance': 0}),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          _StatusCard(
            status: status,
            pending: pending,
            onSync: () => ref.read(syncServiceProvider).syncNow(),
          ),
          const SizedBox(height: 20),
          Text('Wallets saved on this phone', style: text.titleSmall),
          const SizedBox(height: 4),
          const Text(
            'Tap a wallet to rename it. These are read from the phone, so they '
            'show up even with no internet.',
            style: TextStyle(fontSize: 12, color: AppColors.grey),
          ),
          const SizedBox(height: 8),
          ...wallets.when<List<Widget>>(
            loading: () => const [Center(child: CircularProgressIndicator())],
            error: (e, _) => [Text('$e')],
            data: (rows) => rows.isEmpty
                ? const [
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text('No wallets yet', textAlign: TextAlign.center),
                    ),
                  ]
                : [
                    for (final w in rows)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(Icons.account_balance_wallet_outlined, color: AppColors.mint),
                          title: Text('${w['name']}'),
                          subtitle: Text('EGP ${w['balance']} · ${w['type']}'),
                          onTap: () => _rename(context, table, w),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _run(context, () => table.delete(w['id'] as String)),
                          ),
                        ),
                      ),
                  ],
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.status, required this.pending, required this.onSync});

  final SyncStatus status;
  final int pending;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (IconData icon, Color color, String label) = switch (status.state) {
      SyncState.syncing => (Icons.sync, AppColors.mint, 'Syncing…'),
      SyncState.offline => (Icons.cloud_off_outlined, AppColors.grey, 'Offline'),
      SyncState.error => (Icons.error_outline, theme.colorScheme.error, 'Sync error'),
      SyncState.idle => (Icons.cloud_done_outlined, AppColors.mint, 'Online'),
    };
    final last = status.lastSyncedAt;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerTheme.color ?? AppColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 10),
              Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(
                pending == 0 ? 'Nothing waiting' : '$pending waiting to upload',
                style: TextStyle(
                  fontSize: 13,
                  color: pending == 0 ? AppColors.grey : theme.colorScheme.onSurface,
                  fontWeight: pending == 0 ? FontWeight.w400 : FontWeight.w600,
                ),
              ),
            ],
          ),
          if (last != null) ...[
            const SizedBox(height: 6),
            Text(
              'Last synced at ${TimeOfDay.fromDateTime(last).format(context)}',
              style: const TextStyle(fontSize: 12, color: AppColors.grey),
            ),
          ],
          if (status.message != null && status.state != SyncState.idle) ...[
            const SizedBox(height: 6),
            Text(
              status.message!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.grey),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: status.state == SyncState.syncing ? null : onSync,
            icon: const Icon(Icons.sync),
            label: const Text('Sync now'),
          ),
        ],
      ),
    );
  }
}
