import 'package:supabase_flutter/supabase_flutter.dart';

import 'sync_models.dart';

/// The server side of sync. [SupabaseRemoteApi] in the app; fakes in tests.
abstract class RemoteApi {
  /// Inserts or updates one row. Throws [RemoteUnavailable] or [RemoteRejected].
  Future<void> upsert(String entity, Map<String, dynamic> row);

  /// Rows changed on the server after [since] (`server_updated_at`),
  /// oldest first. Deleted rows are included (they have `deleted_at`).
  Future<List<Map<String, dynamic>>> pullSince(String entity, String? since, {int limit = 500});
}

class SupabaseRemoteApi implements RemoteApi {
  SupabaseRemoteApi(this._client);

  final SupabaseClient _client;

  @override
  Future<void> upsert(String entity, Map<String, dynamic> row) async {
    // server_updated_at is owned by the server.
    final payload = Map<String, dynamic>.of(row)..remove('server_updated_at');
    await _guard(() => _client.from(entity).upsert(payload, onConflict: 'id'));
  }

  @override
  Future<List<Map<String, dynamic>>> pullSince(
    String entity,
    String? since, {
    int limit = 500,
  }) async {
    final rows = await _guard(() {
      var query = _client.from(entity).select();
      if (since != null) query = query.gt('server_updated_at', since);
      return query.order('server_updated_at', ascending: true).limit(limit);
    });
    return List<Map<String, dynamic>>.from(rows as List);
  }

  Future<Object?> _guard(Future<Object?> Function() call) async {
    try {
      return await call();
    } on PostgrestException catch (e) {
      // Expired session → try again after the token refreshes.
      final expired = e.code == 'PGRST301' || e.message.toLowerCase().contains('jwt');
      if (expired) throw RemoteUnavailable(e.message);
      throw RemoteRejected(e.message);
    } catch (e) {
      // No internet, DNS failure, timeout…
      throw RemoteUnavailable(e.toString());
    }
  }
}

/// Never reaches a server; used in mock mode.
class NoopRemoteApi implements RemoteApi {
  @override
  Future<void> upsert(String entity, Map<String, dynamic> row) async {}

  @override
  Future<List<Map<String, dynamic>>> pullSince(String entity, String? since, {int limit = 500}) async =>
      const [];
}
