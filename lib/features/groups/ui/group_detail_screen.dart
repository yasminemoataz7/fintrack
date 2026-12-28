import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../core/widgets/load_error_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../transactions/data/transaction_models.dart';
import '../../transactions/logic/transaction_providers.dart';
import '../../wallets/logic/wallet_providers.dart';
import '../data/group_models.dart';
import '../logic/group_providers.dart';
import 'group_dialogs.dart';
import 'group_ui_helpers.dart';
import 'settle_up_sheet.dart';
import 'settle_wallet.dart';

enum _MenuAction { rename, delete, leave }

/// Group details (M4): expenses, balances + settle up, and members.
class GroupDetailScreen extends ConsumerWidget {
  const GroupDetailScreen({super.key, required this.groupId});

  final String groupId;

  Future<void> _onMenu(BuildContext context, WidgetRef ref, GroupDetail d, _MenuAction a) async {
    final t = AppLocalizations.of(context);
    final repo = ref.read(groupRepositoryProvider);
    try {
      switch (a) {
        case _MenuAction.rename:
          final name = await askGroupName(context, initial: d.group.name, title: t.renameGroup);
          if (name != null) await repo.renameGroup(groupId, name);
        case _MenuAction.delete:
          final ok = await confirmDelete(context,
              title: t.deleteGroupTitle,
              body: d.allSettled ? t.deleteGroupBody : t.deleteGroupUnsettledBody, keyPrefix: 'group');
          if (!ok) return;
          await repo.deleteGroup(groupId);
          if (context.mounted) context.pop();
        case _MenuAction.leave:
          if (d.myBalance.abs() >= 0.005) {
            showErrorSnackBar(context, t.leaveGroupUnsettled);
            return;
          }
          final ok = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: Text(t.leaveGroupTitle),
              content: Text(t.leaveGroupBody),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
                TextButton(
                    key: const Key('leave-confirm'),
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(t.leaveGroup)),
              ],
            ),
          );
          if (ok != true) return;
          await repo.leaveGroup(groupId);
          if (context.mounted) context.pop();
      }
    } catch (e) {
      if (context.mounted) showGroupError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final detail = ref.watch(groupDetailProvider(groupId));
    final d = detail.valueOrNull;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(d?.group.name ?? t.groups),
          actions: [
            if (d != null && d.isCreator)
              IconButton(
                key: const Key('group-add-member'),
                tooltip: t.addMember,
                icon: const Icon(Icons.person_add_alt_1_outlined),
                onPressed: () => showAddMemberSheet(context, groupId),
              ),
            if (d != null)
              PopupMenuButton<_MenuAction>(
                key: const Key('group-menu'),
                onSelected: (a) => _onMenu(context, ref, d, a),
                itemBuilder: (_) => [
                  if (d.isCreator) PopupMenuItem(value: _MenuAction.rename, child: Text(t.renameGroup)),
                  if (d.isCreator)
                    PopupMenuItem(value: _MenuAction.delete, child: Text(t.deleteGroup))
                  else
                    PopupMenuItem(value: _MenuAction.leave, child: Text(t.leaveGroup)),
                ],
              ),
          ],
          bottom: d == null
              ? null
              : TabBar(tabs: [
                  Tab(key: const Key('tab-expenses'), text: t.groupExpenses),
                  Tab(key: const Key('tab-balances'), text: t.groupBalances),
                  Tab(key: const Key('tab-members'), text: t.groupMembers),
                ]),
        ),
        floatingActionButton: d == null
            ? null
            : FloatingActionButton.extended(
                key: const Key('group-add-expense'),
                onPressed: () => context.push(Routes.addSharedExpense(groupId)),
                icon: const Icon(Icons.add),
                label: Text(t.addExpense),
              ),
        body: detail.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => LoadErrorView(
            key: const Key('group-error'),
            message: t.groupsLoadError,
            onRetry: () => refreshGroups(ref, groupId),
          ),
          data: (d) => d == null
              ? Center(child: Text(t.groupNotFound, key: const Key('group-not-found')))
              : RefreshIndicator(
                  onRefresh: () async => refreshGroups(ref, groupId),
                  child: TabBarView(children: [
                    _ExpensesTab(detail: d),
                    _BalancesTab(detail: d),
                    _MembersTab(detail: d),
                  ]),
                ),
        ),
      ),
    );
  }
}

class _ExpensesTab extends ConsumerWidget {
  const _ExpensesTab({required this.detail});
  final GroupDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final d = detail;
    final (text, color) = balanceLook(context, d.myBalance);
    final alone = d.members.length < 2;

    return ListView(
      key: const Key('expenses-list'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // A new group has no balance to show yet.
        if (d.expenses.isNotEmpty || d.settlements.isNotEmpty) ...[
          GroupCard(
            child: Row(children: [
              Icon(Icons.account_balance_wallet_outlined, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Text(text,
                    key: const Key('my-balance'),
                    style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 16)),
              ),
            ]),
          ),
          const SizedBox(height: 12),
        ],
        if (d.expenses.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 48),
            child: Text(alone ? t.groupAddFriendsFirst : t.noGroupExpenses,
                key: const Key('expenses-empty'), textAlign: TextAlign.center),
          ),
        if (d.expenses.isEmpty && alone && d.isCreator) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('empty-add-member'),
            onPressed: () => showAddMemberSheet(context, d.group.id),
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: Text(t.addMember),
          ),
        ],
        for (final e in d.expenses) ...[
          _ExpenseTile(expense: e, detail: d),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _ExpenseTile extends ConsumerWidget {
  const _ExpenseTile({required this.expense, required this.detail});
  final SharedExpense expense;
  final GroupDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final e = expense;
    final me = detail.currentUserId;
    final myShare = e.splits.where((s) => s.userId == me).fold<double>(0, (a, s) => a + s.share);
    final canDelete = e.createdBy == me;

    return GroupCard(
      key: Key('expense-tile-${e.id}'),
      onTap: () => _showExpense(context, ref),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: AppColors.mintSoft, borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.receipt_long_outlined, color: AppColors.ink),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.description?.isNotEmpty == true ? e.description! : t.groupExpenses,
                style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
            Text(_paidLine(context), style: Theme.of(context).textTheme.bodySmall),
            if (myShare > 0)
              Text(t.yourShare(egpOf(context, myShare)), style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(egpOf(context, e.amount), style: const TextStyle(fontWeight: FontWeight.w600)),
          if (canDelete)
            IconButton(
              key: Key('expense-delete-${e.id}'),
              visualDensity: VisualDensity.compact,
              tooltip: t.delete,
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: () => _delete(context, ref),
            ),
        ]),
      ]),
    );
  }

  /// "You paid · Dec 23, 2026"
  String _paidLine(BuildContext context) {
    final t = AppLocalizations.of(context);
    final date = MaterialLocalizations.of(context).formatShortDate(expense.occurredAt);
    return expense.paidBy == detail.currentUserId
        ? t.youPaidOn(date)
        : t.paidByOn(detail.nameOf(expense.paidBy), date);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final ok = await confirmDelete(context,
        title: t.deleteExpenseTitle, body: t.deleteExpenseBody, keyPrefix: 'expense');
    if (!ok || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final transactions = ref.read(transactionRepositoryProvider);
    try {
      await ref.read(groupRepositoryProvider).deleteExpense(expense.id);
    } catch (e) {
      if (context.mounted) showGroupError(context, e);
      return;
    }
    if (expense.paidBy != detail.currentUserId) return;
    // If I had taken it from a wallet, put the money back.
    try {
      final mine = walletEntryOfExpense(await transactions.list(), expense);
      if (mine != null) await transactions.delete(mine.id);
    } catch (_) {
      showGroupMessage(messenger, t.walletNotRestored);
    }
  }

  void _showExpense(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final splitName = switch (expense.splitType) {
      SplitType.equal => t.splitEqual,
      SplitType.exact => t.splitExact,
      SplitType.percentage => t.splitPercent,
    };
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text(expense.description ?? '', style: Theme.of(c).textTheme.titleLarge, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text('${egpOf(c, expense.amount)} · $splitName', textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(_paidLine(c),
              key: const Key('expense-paid-line'),
              textAlign: TextAlign.center,
              style: Theme.of(c).textTheme.bodySmall),
          // I paid, but it isn't in my wallet (a friend added it, for example).
          if (expense.paidBy == detail.currentUserId)
            _AddToWalletButton(
              isAdded: (all) => walletEntryOfExpense(all, expense) != null,
              iPay: true,
              onPressed: () {
                Navigator.pop(c);
                showAddToWalletSheet(context,
                    iPay: true,
                    amount: expense.amount,
                    when: expense.occurredAt,
                    note: expense.description ?? '');
              },
            ),
          const Divider(height: 24),
          for (final s in expense.splits)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: InitialAvatar(detail.nameOf(s.userId)),
              title: Text(s.userId == detail.currentUserId ? t.you : detail.nameOf(s.userId)),
              trailing: Text(s.percentage == null
                  ? egpOf(c, s.share)
                  : '${egpOf(c, s.share)} (${s.percentage!.toStringAsFixed(s.percentage! % 1 == 0 ? 0 : 2)}%)'),
            ),
        ],
      ),
    );
  }
}

class _BalancesTab extends ConsumerWidget {
  const _BalancesTab({required this.detail});
  final GroupDetail detail;

  Future<void> _deletePayment(BuildContext context, WidgetRef ref, Settlement s) async {
    final t = AppLocalizations.of(context);
    final ok = await confirmDelete(context,
        title: t.deletePaymentTitle, body: t.deletePaymentBody, keyPrefix: 'payment');
    if (!ok || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final transactions = ref.read(transactionRepositoryProvider);
    try {
      await ref.read(groupRepositoryProvider).deleteSettlement(s.id);
    } catch (e) {
      if (context.mounted) showGroupError(context, e);
      return;
    }
    // If I had added it to a wallet, put the wallet back too.
    try {
      final mine = walletEntryOf(await transactions.list(), s, detail.currentUserId);
      if (mine != null) await transactions.delete(mine.id);
    } catch (_) {
      showGroupMessage(messenger, t.walletNotRestored);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final d = detail;
    final me = d.currentUserId;
    String name(String id) => id == me ? t.you : d.nameOf(id);
    final ids = {...d.members.map((m) => m.userId), ...d.balances.keys}.toList();

    return ListView(
      key: const Key('balances-list'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        Text(t.settleUp, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          d.allSettled ? t.allSettled : t.simplifiedHint(d.payments.length),
          key: const Key('settle-summary'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        for (final p in d.payments) ...[
          GroupCard(
            key: Key('payment-${p.from}-${p.to}'),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(paysSentence(t, d, p.from, p.to), style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(egpOf(context, p.amount)),
                  if (p.to == me)
                    Text(t.waitingForPayer(d.nameOf(p.from)), style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
              // Only the person who owes the money says they paid it.
              if (p.from == me)
                FilledButton.tonal(
                  key: Key('settle-${p.from}-${p.to}'),
                  // The theme makes buttons full-width; this one sits in a row.
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  onPressed: () => showSettleUpSheet(context,
                      groupId: d.group.id,
                      payment: p,
                      title: paysSentence(t, d, p.from, p.to),
                      walletNote: paidSentence(t, d, p.from, p.to),
                      fromName: d.nameOf(p.from),
                      toName: d.nameOf(p.to)),
                  child: Text(t.markPaid),
                ),
            ]),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 16),
        Text(t.groupBalances, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final id in ids)
          ListTile(
            key: Key('balance-$id'),
            contentPadding: EdgeInsets.zero,
            leading: InitialAvatar(d.nameOf(id)),
            title: Text(name(id)),
            trailing: _BalanceText(balance: d.balances[id] ?? 0, isMe: id == me),
          ),
        if (d.settlements.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(t.paymentsHistory, style: Theme.of(context).textTheme.titleMedium),
          for (final s in d.settlements) ...[
            ListTile(
              key: Key('settlement-${s.id}'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.check_circle_outline, color: AppColors.mint),
              title: Text(paidSentence(t, d, s.fromUser, s.toUser)),
              subtitle: Text(MaterialLocalizations.of(context).formatShortDate(s.settledAt)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(egpOf(context, s.amount)),
                // Both people in the payment can undo it.
                if (s.fromUser == me || s.toUser == me)
                  IconButton(
                    key: Key('settlement-delete-${s.id}'),
                    visualDensity: VisualDensity.compact,
                    tooltip: t.delete,
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () => _deletePayment(context, ref, s),
                  ),
              ]),
            ),
            if (s.toUser == me)
              _AddToWalletButton(
                key: Key('settlement-wallet-${s.id}'),
                isAdded: (all) => walletEntryOf(all, s, me) != null,
                iPay: false,
                onPressed: () => showAddToWalletSheet(context,
                    iPay: false,
                    amount: s.amount,
                    when: s.settledAt,
                    note: paidSentence(t, d, s.fromUser, s.toUser)),
              ),
          ],
        ],
      ],
    );
  }
}

/// "Add to my wallet", until the money is in one of my wallets.
class _AddToWalletButton extends ConsumerWidget {
  const _AddToWalletButton({super.key, required this.isAdded, required this.iPay, required this.onPressed});

  final bool Function(List<AppTransaction> all) isAdded;
  final bool iPay;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final all = ref.watch(myTransactionsProvider).valueOrNull;
    final hasWallets = ref.watch(walletsProvider).valueOrNull?.isNotEmpty ?? false;
    if (all == null || !hasWallets || isAdded(all)) return const SizedBox.shrink();
    return Center(
      child: FilledButton.tonalIcon(
        style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
        onPressed: onPressed,
        icon: const Icon(Icons.account_balance_wallet_outlined, size: 20),
        label: Text(iPay ? t.takeFromWallet : t.settleAddToWallet),
      ),
    );
  }
}

class _BalanceText extends StatelessWidget {
  const _BalanceText({required this.balance, required this.isMe});
  final double balance;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (balance.abs() < 0.005) {
      return Text(t.settledUp, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant));
    }
    return balance > 0
        ? Text((isMe ? t.youGetBack : t.getsBack)(egpOf(context, balance)),
            style: const TextStyle(color: AppColors.mint))
        : Text((isMe ? t.youOweShort : t.owes)(egpOf(context, -balance)),
            style: TextStyle(color: Theme.of(context).colorScheme.error));
  }
}

class _MembersTab extends StatelessWidget {
  const _MembersTab({required this.detail});
  final GroupDetail detail;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final d = detail;
    return ListView(
      key: const Key('members-list'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        for (final m in d.members)
          ListTile(
            key: Key('member-${m.userId}'),
            contentPadding: EdgeInsets.zero,
            leading: InitialAvatar(m.name),
            title: Text(m.userId == d.currentUserId ? '${m.name} (${t.you})' : m.name),
            subtitle: m.email == null ? null : Text(m.email!),
            trailing: m.userId == d.group.createdBy
                ? Chip(label: Text(t.groupCreator), visualDensity: VisualDensity.compact)
                : null,
          ),
        if (d.isCreator) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('members-add'),
            onPressed: () => showAddMemberSheet(context, d.group.id),
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: Text(t.addMember),
          ),
        ],
      ],
    );
  }
}
