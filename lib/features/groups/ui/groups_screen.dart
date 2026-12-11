import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/load_error_view.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/group_providers.dart';
import 'group_dialogs.dart';
import 'group_ui_helpers.dart';

/// Groups list (M4): every group the user is in, with their balance in it.
class GroupsScreen extends ConsumerWidget {
  const GroupsScreen({super.key});

  static const maxContentWidth = 640.0;

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final name = await askGroupName(context, title: t.newGroup);
    if (name == null || !context.mounted) return;
    try {
      final group = await ref.read(groupRepositoryProvider).createGroup(name);
      if (context.mounted) context.push(Routes.groupDetail(group.id));
    } catch (e) {
      if (context.mounted) showGroupError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final summaries = ref.watch(groupSummariesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(t.groups)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('groups-fab'),
        onPressed: () => _create(context, ref),
        icon: const Icon(Icons.group_add_outlined),
        label: Text(t.newGroup),
      ),
      body: summaries.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => LoadErrorView(
          key: const Key('groups-error'),
          message: t.groupsLoadError,
          retryKey: const Key('groups-retry'),
          onRetry: () => refreshGroups(ref),
        ),
        data: (list) => RefreshIndicator(
          onRefresh: () async => refreshGroups(ref),
          child: list.isEmpty
              ? ListView(children: [
                  const SizedBox(height: 120),
                  Icon(Icons.groups_outlined, size: 64, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(t.noGroups, key: const Key('groups-empty'), textAlign: TextAlign.center),
                  ),
                ])
              : Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: maxContentWidth),
                    child: ListView.separated(
                      key: const Key('groups-list'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final s = list[i];
                        final (text, color) = balanceLook(context, s.myBalance);
                        return GroupCard(
                          key: Key('group-tile-${s.group.id}'),
                          onTap: () => context.push(Routes.groupDetail(s.group.id)),
                          child: Row(
                            children: [
                              InitialAvatar(s.group.name, radius: 22),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.group.name,
                                        style: const TextStyle(fontWeight: FontWeight.w600),
                                        overflow: TextOverflow.ellipsis),
                                    const SizedBox(height: 2),
                                    Text(text, style: TextStyle(color: color, fontSize: 13)),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
