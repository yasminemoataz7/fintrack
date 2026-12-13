import '../../../core/sync/sync_models.dart';
import '../../transactions/data/transaction_repository.dart';
import '../data/pending_receipts.dart';
import '../data/receipt_storage.dart';

/// Uploads the receipt photos waiting on the phone and writes each one's
/// Storage path into its transaction's `receipt_url`.
///
/// The bucket is private, so `receipt_url` holds the path inside it
/// (`<user id>/<file>`), not a public link. To show a photo, ask Storage for a
/// signed URL.
class ReceiptUploader {
  ReceiptUploader({
    required this.pending,
    required this.storage,
    required this.transactions,
    required this.userId,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final PendingReceipts pending;
  final ReceiptStorage storage;
  final TransactionRepository transactions;
  final String? Function() userId;
  final DateTime Function() _clock;

  /// A photo whose transaction cannot be found is dropped after this long.
  static const _keepOrphansFor = Duration(days: 30);

  Future<int>? _running;
  bool _again = false;

  /// Returns how many photos were uploaded and linked. A call made while a run
  /// is in progress shares it, and makes it look once more before finishing.
  Future<int> run() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _runUntilDone().whenComplete(() => _running = null);
  }

  Future<int> _runUntilDone() async {
    var done = 0;
    do {
      _again = false;
      done += await _uploadWaiting();
    } while (_again);
    return done;
  }

  Future<int> _uploadWaiting() async {
    final user = userId();
    if (user == null) return 0;
    var done = 0;
    for (final receipt in await pending.list(user)) {
      try {
        if (await transactions.getById(receipt.transactionId) == null) {
          // Deleted, or not downloaded yet after signing in again.
          if (_clock().difference(receipt.addedAt) > _keepOrphansFor) {
            await pending.remove(receipt);
          }
          continue;
        }
        final path = '$user/${receipt.fileName}';
        await storage.upload(remotePath: path, localPath: receipt.localPath);
        // Read again: it may have been edited while the photo was uploading.
        final latest = await transactions.getById(receipt.transactionId);
        if (latest == null || userId() != user) continue;
        await transactions.update(latest.withReceipt(path));
        await pending.remove(receipt);
        done++;
      } on RemoteUnavailable {
        break; // offline: try the whole queue again later
      } catch (_) {
        // Refused or unreadable: keep it, and carry on with the others.
      }
    }
    return done;
  }
}
