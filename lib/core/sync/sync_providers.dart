import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/auth_models.dart';
import '../../features/auth/logic/auth_providers.dart';
import '../providers.dart';
import 'drift/app_database.dart';
import 'drift/drift_local_store.dart';
import 'in_memory_local_store.dart';
import 'local_store.dart';
import 'remote_api.dart';
import 'sync_models.dart';
import 'sync_service.dart';
import 'synced_table.dart';

/// The phone's database (in memory in mock mode).
final localStoreProvider = Provider<LocalStore>((ref) {
  final LocalStore store =
      ref.watch(useMocksProvider) ? InMemoryLocalStore() : DriftLocalStore(AppDatabase());
  ref.onDispose(store.close);
  return store;
});

final syncServiceProvider = Provider<SyncService>((ref) {
  final RemoteApi remote = ref.watch(useMocksProvider)
      ? NoopRemoteApi()
      : SupabaseRemoteApi(ref.watch(supabaseClientProvider));
  final service = SyncService(local: ref.watch(localStoreProvider), remote: remote);
  ref.onDispose(service.dispose);
  return service;
});

/// For a sync indicator: idle / syncing / offline / error.
final syncStatusProvider = StreamProvider<SyncStatus>(
  (ref) => ref.watch(syncServiceProvider).watchStatus(),
);

/// Number of local changes not uploaded yet.
final pendingChangesCountProvider = StreamProvider<int>(
  (ref) => ref.watch(localStoreProvider).watchPendingCount(),
);

/// What repositories use: `ref.watch(syncedTableProvider('transactions'))`.
final syncedTableProvider = Provider.family<SyncedTable, String>((ref, entity) {
  final sync = ref.watch(syncServiceProvider);
  return SyncedTable(
    entity: entity,
    local: ref.watch(localStoreProvider),
    currentUserId: () => ref.read(authServiceProvider).currentUser?.id,
    onChanged: sync.scheduleSoon,
  );
});

/// Starts syncing after sign-in, stops and wipes the phone's copy on
/// sign-out, and syncs when the app comes back to the foreground.
/// Watched once by FinTrackApp.
final syncLifecycleProvider = Provider<void>((ref) {
  if (ref.watch(useMocksProvider)) return; // mock mode: nothing to sync

  final sync = ref.watch(syncServiceProvider);
  final local = ref.watch(localStoreProvider);

  final lifecycle = AppLifecycleListener(onResume: sync.syncNow);
  ref.onDispose(lifecycle.dispose);

  ref.listen<AsyncValue<AppUser?>>(
    authStateProvider,
    (previous, next) async {
      final before = previous?.valueOrNull;
      final now = next.valueOrNull;
      if (now != null && now.id != before?.id) {
        if (before != null) await local.clear(); // switched accounts
        sync.start();
      } else if (now == null && before != null) {
        sync.stop();
        await local.clear();
      }
    },
    fireImmediately: true,
  );
});
