import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/sync/sync_models.dart';

/// Where receipt photos are uploaded to.
abstract class ReceiptStorage {
  /// Succeeds if the file is there afterwards, including when it already was.
  /// Throws [RemoteUnavailable] with no connection and [RemoteRejected] when
  /// the server refuses the file.
  Future<void> upload({required String remotePath, required String localPath});

  /// A link that shows the uploaded file for a limited time.
  Future<String> viewUrl(String remotePath);
}

/// The private `receipts` bucket. Files are stored as `<user id>/<file name>`,
/// so the bucket's policies can limit each user to their own folder.
class SupabaseReceiptStorage implements ReceiptStorage {
  SupabaseReceiptStorage(this._client);

  static const bucket = 'receipts';

  final SupabaseClient _client;

  @override
  Future<void> upload({required String remotePath, required String localPath}) async {
    try {
      await _client.storage.from(bucket).upload(
            remotePath,
            File(localPath),
            fileOptions: FileOptions(
              contentType: remotePath.endsWith('.png') ? 'image/png' : 'image/jpeg',
            ),
          );
    } on StorageException catch (e) {
      // The app stopped after an earlier upload, before noting it.
      if (e.statusCode == '409' || e.message.toLowerCase().contains('already exists')) return;
      throw RemoteRejected(e.message);
    } catch (e) {
      throw RemoteUnavailable(e.toString());
    }
  }

  @override
  Future<String> viewUrl(String remotePath) =>
      _client.storage.from(bucket).createSignedUrl(remotePath, 60 * 60);
}

/// Mock mode and tests: records what would have been uploaded.
class MockReceiptStorage implements ReceiptStorage {
  final uploaded = <String>[];

  /// Set to make every upload fail with this.
  Object? failWith;

  @override
  Future<void> upload({required String remotePath, required String localPath}) async {
    if (failWith != null) throw failWith!;
    uploaded.add(remotePath);
  }

  @override
  Future<String> viewUrl(String remotePath) async {
    if (failWith != null) throw failWith!;
    return 'https://receipts.test/$remotePath';
  }
}
