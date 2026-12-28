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

//create and connect everything oncce
final localStoreProvider = Provider<LocalStore>((ref) { //one db connection
  final LocalStore store = //hena baa providoe by create db only once
      ref.watch(useMocksProvider) ? InMemoryLocalStore() : DriftLocalStore(AppDatabase());
  ref.onDispose(store.close);
  return store;
});

final syncServiceProvider = Provider<SyncService>((ref) {
  final RemoteApi remote = ref.watch(useMocksProvider)
      ? NoopRemoteApi()
      : SupabaseRemoteApi(ref.watch(supabaseClientProvider));
  final service = SyncService(local: ref.watch(localStoreProvider), remote: remote);
 //cretae the engine and gives it both sides phone db and server
  ref.onDispose(service.dispose);
  return service;
});


// For a sync indicator: idle / syncing / offline / error.
//hold bs data bta3t state
final syncStatusProvider = StreamProvider<SyncStatus>(
  (ref) => ref.watch(syncServiceProvider).watchStatus(),
);

// Number of local changes not uploaded yet.
//al queue bta3 changes
final pendingChangesCountProvider = StreamProvider<int>(
  (ref) => ref.watch(localStoreProvider).watchPendingCount(),
);

// What repositories use: `ref.watch(syncedTableProvider('transactions'))`.
//hena da bycreate baa al table al ana htah fe sync table tmam b kol hagto bs b real input to save data in it while offline
final syncedTableProvider = Provider.family<SyncedTable, String>((ref, entity) {
  // .family to take on input
  final sync = ref.watch(syncServiceProvider);
  return SyncedTable(
    entity: entity, //hwa da input al hkhdo
    local: ref.watch(localStoreProvider), //hena baa al local db bta3tyy
    currentUserId: () => ref.read(authServiceProvider).currentUser?.id,
    onChanged: sync.scheduleSoon, //give it this function
  );
});

//HENA DE AL BTKRR SYNC YSHTGHL EMTA
final syncLifecycleProvider = Provider<void>((ref) {
  if (ref.watch(useMocksProvider)) return; // mock mode: nothing to sync

  final sync = ref.watch(syncServiceProvider);
  final local = ref.watch(localStoreProvider);

  final lifecycle = AppLifecycleListener(onResume: sync.syncNow); //lw mslan hd galo msg fa rah rd we sab app
                                                                  //when hd da y come back syncnow
  ref.onDispose(lifecycle.dispose);

  ref.listen<AsyncValue<AppUser?>>(  //meen signedin user or null
    authStateProvider,
    (previous, next) async {
      final before = previous?.valueOrNull;
      final now = next.valueOrNull;
      if (now != null && now.id != before?.id) { //y3ny hd 3ml sigin we msh nfs al hd
        if (before != null) await local.clear(); // switched accounts so wipe the phone mn data al acc al adema
        sync.start(); //start  baa syncing for the new user
      } else if (now == null && before != null) { //hena baa case2 he signed out
        sync.stop();
        await local.clear();
      }
    },
    fireImmediately: true, //run the function once 3ltol bel id al mwgod dlw2ty anyways
  );
});
