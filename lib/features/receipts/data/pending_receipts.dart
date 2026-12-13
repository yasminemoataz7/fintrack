import 'dart:io';

/// A receipt photo waiting on the phone to be uploaded.
class PendingReceipt {
  const PendingReceipt({
    required this.userId,
    required this.transactionId,
    required this.fileName,
    required this.localPath,
    required this.addedAt,
  });

  final String userId;
  final String transactionId;

  /// Also the file's name in Storage.
  final String fileName;
  final String localPath;
  final DateTime addedAt;
}

/// The upload queue. Each user has their own, so a photo is never uploaded to
/// another account that signs in on the same phone.
abstract class PendingReceipts {
  /// Keeps a copy of the photo. Replaces one still waiting for the same
  /// transaction.
  Future<void> keep({
    required String userId,
    required String transactionId,
    required String photoPath,
  });

  Future<List<PendingReceipt>> list(String userId);

  Future<void> remove(PendingReceipt receipt);
}

/// `<transaction id>__<time>.jpg`. The time makes a re-scanned receipt a new
/// file, so it never clashes with the one uploaded before.
String _fileName(String transactionId, String photoPath, DateTime now) {
  final png = photoPath.toLowerCase().endsWith('.png');
  return '${transactionId}__${now.millisecondsSinceEpoch}.${png ? 'png' : 'jpg'}';
}

/// Photos in the app's own folder. The folder listing is the queue, so it
/// survives restarts without a database table.
class FilePendingReceipts implements PendingReceipts {
  FilePendingReceipts(this._root);

  final Future<Directory> Function() _root;

  Future<Directory> _folder(String userId) async =>
      Directory('${(await _root()).path}/receipts_pending/$userId').create(recursive: true);

  @override
  Future<void> keep({
    required String userId,
    required String transactionId,
    required String photoPath,
  }) async {
    final folder = await _folder(userId);
    final older = await list(userId);
    final name = _fileName(transactionId, photoPath, DateTime.now());
    await File(photoPath).copy('${folder.path}/$name');
    for (final r in older) {
      if (r.transactionId == transactionId && r.fileName != name) await remove(r);
    }
  }

  @override
  Future<List<PendingReceipt>> list(String userId) async {
    final found = <PendingReceipt>[];
    await for (final entry in (await _folder(userId)).list()) {
      if (entry is! File) continue;
      final name = entry.uri.pathSegments.last;
      final parts = name.split('__');
      if (parts.length != 2) continue;
      final millis = int.tryParse(parts[1].split('.').first);
      if (millis == null) continue;
      found.add(
        PendingReceipt(
          userId: userId,
          transactionId: parts[0],
          fileName: name,
          localPath: entry.path,
          addedAt: DateTime.fromMillisecondsSinceEpoch(millis),
        ),
      );
    }
    return found..sort((a, b) => a.addedAt.compareTo(b.addedAt));
  }

  @override
  Future<void> remove(PendingReceipt receipt) async {
    final file = File(receipt.localPath);
    if (await file.exists()) await file.delete();
  }
}

/// Mock mode and tests: remembers the photo's path without touching the disk.
class InMemoryPendingReceipts implements PendingReceipts {
  InMemoryPendingReceipts({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final _items = <PendingReceipt>[];

  @override
  Future<void> keep({
    required String userId,
    required String transactionId,
    required String photoPath,
  }) async {
    final now = _clock();
    _items
      ..removeWhere((r) => r.userId == userId && r.transactionId == transactionId)
      ..add(
        PendingReceipt(
          userId: userId,
          transactionId: transactionId,
          fileName: _fileName(transactionId, photoPath, now),
          localPath: photoPath,
          addedAt: now,
        ),
      );
  }

  @override
  Future<List<PendingReceipt>> list(String userId) async =>
      _items.where((r) => r.userId == userId).toList();

  @override
  Future<void> remove(PendingReceipt receipt) async => _items.remove(receipt);
}
