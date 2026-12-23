import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/sync/in_memory_local_store.dart';
import 'package:fintrack/core/sync/remote_api.dart';
import 'package:fintrack/core/sync/sync_models.dart';
import 'package:fintrack/core/sync/sync_providers.dart';
import 'package:fintrack/core/sync/sync_service.dart';
import 'package:fintrack/features/auth/data/mock_auth_service.dart';
import 'package:fintrack/features/auth/logic/auth_providers.dart';
import 'package:fintrack/features/profile/ui/profile_screen.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Finder byKey(String k) => find.byKey(Key(k));

class CountingAuthService extends MockAuthService {
  int signOuts = 0;

  @override
  Future<void> signOut() async => signOuts++;
}

class FakeRemote extends NoopRemoteApi {
  FakeRemote({required this.online});
  final bool online;

  @override
  Future<void> upsert(String entity, Map<String, dynamic> row) async {
    if (!online) throw const RemoteUnavailable('no internet');
  }
}

void main() {
  /// Profile with one change waiting to upload, after confirming "Sign out".
  Future<(CountingAuthService, InMemoryLocalStore)> signOut(WidgetTester tester, {required bool online}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 1800);
    addTearDown(tester.view.reset);
    final auth = CountingAuthService();
    final store = InMemoryLocalStore();
    final sync = SyncService(local: store, remote: FakeRemote(online: online));
    addTearDown(sync.dispose);
    await store.writeLocal('wallets', {'id': 'w1', 'name': 'Cash'});

    await tester.pumpWidget(ProviderScope(
      overrides: [
        useMocksProvider.overrideWithValue(true),
        authServiceProvider.overrideWithValue(auth),
        localStoreProvider.overrideWithValue(store),
        syncServiceProvider.overrideWithValue(sync),
      ],
      child: const MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ProfileScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(byKey('profile-sign-out'));
    await tester.pumpAndSettle();
    await tester.tap(byKey('sign-out-confirm'));
    await tester.pumpAndSettle();
    return (auth, store);
  }

  testWidgets('online: uploads first, then signs out without a warning', (tester) async {
    final (auth, store) = await signOut(tester, online: true);
    expect(await store.pendingChanges(), isEmpty);
    expect(byKey('sign-out-stay'), findsNothing);
    expect(auth.signOuts, 1);
  });

  testWidgets('offline: warns, and staying keeps the change', (tester) async {
    final (auth, store) = await signOut(tester, online: false);
    expect(find.textContaining('1 change is only on this phone'), findsOneWidget);
    await tester.tap(byKey('sign-out-stay'));
    await tester.pumpAndSettle();
    expect(auth.signOuts, 0);
    expect(await store.pendingChanges(), hasLength(1));
  });

  testWidgets('offline: signs out only after "Sign out anyway"', (tester) async {
    final (auth, _) = await signOut(tester, online: false);
    expect(auth.signOuts, 0);
    await tester.tap(byKey('sign-out-anyway'));
    await tester.pumpAndSettle();
    expect(auth.signOuts, 1);
  });
}
