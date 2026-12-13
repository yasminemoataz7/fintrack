import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/providers.dart';
import '../../../core/sync/sync_models.dart';
import '../../../core/sync/sync_providers.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/logic/auth_providers.dart';
import '../../transactions/logic/transaction_providers.dart';
import '../data/pending_receipts.dart';
import '../data/receipt_scanner.dart';
import '../data/receipt_storage.dart';
import 'receipt_uploader.dart';

/// Tests replace this with a fake that returns fixed text.
final receiptScannerProvider = Provider<ReceiptScanner>((ref) => MlKitReceiptScanner());

final pendingReceiptsProvider = Provider<PendingReceipts>(
  (ref) => ref.watch(useMocksProvider)
      ? InMemoryPendingReceipts()
      : FilePendingReceipts(getApplicationDocumentsDirectory),
);

final receiptStorageProvider = Provider<ReceiptStorage>(
  (ref) => ref.watch(useMocksProvider)
      ? MockReceiptStorage()
      : SupabaseReceiptStorage(ref.watch(supabaseClientProvider)),
);

final receiptUploaderProvider = Provider<ReceiptUploader>(
  (ref) => ReceiptUploader(
    pending: ref.watch(pendingReceiptsProvider),
    storage: ref.watch(receiptStorageProvider),
    transactions: ref.watch(transactionRepositoryProvider),
    userId: () => ref.read(authServiceProvider).currentUser?.id,
  ),
);

/// Retries waiting uploads after sign-in, when the app comes back to the
/// foreground, and whenever a sync succeeds (so the phone is online).
/// Watched once by FinTrackApp.
final receiptUploadLifecycleProvider = Provider<void>((ref) {
  Future<void> upload() async {
    try {
      await ref.read(receiptUploaderProvider).run();
    } catch (_) {
      // Tried again next time.
    }
  }

  final lifecycle = AppLifecycleListener(onResume: upload);
  ref.onDispose(lifecycle.dispose);

  ref.listen<AsyncValue<AppUser?>>(
    authStateProvider,
    (previous, next) {
      final now = next.valueOrNull;
      if (now != null && now.id != previous?.valueOrNull?.id) unawaited(upload());
    },
    fireImmediately: true,
  );
  ref.listen<AsyncValue<SyncStatus>>(syncStatusProvider, (previous, next) {
    final state = next.valueOrNull?.state;
    if (state == SyncState.idle && previous?.valueOrNull?.state == SyncState.syncing) {
      unawaited(upload());
    }
  });
});
