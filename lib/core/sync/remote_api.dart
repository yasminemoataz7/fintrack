import 'package:supabase_flutter/supabase_flutter.dart';

import 'sync_models.dart';
//HENA BAA DA SERVER SIDE BTA3 SYNC
//DA ONLY FILE AL BYTALK TO SUPABASE
abstract class RemoteApi {
  //de bthot fel supabase
  Future<void> upsert(String entity, Map<String, dynamic> row);
  Future<List<Map<String, dynamic>>> pullSince(String entity, String? since, {int limit = 500});
  //btshof lw hwa hsl ay change

}

class SupabaseRemoteApi implements RemoteApi {
  SupabaseRemoteApi(this._client);
  final SupabaseClient _client;

  @override
  Future<void> upsert(String entity, Map<String, dynamic> row) async {
    // server_updated_at is owned by the server.
    final payload = Map<String, dynamic>.of(row)..remove('server_updated_at'); //bageeb row we bsheel al hta de
    await _guard(() => _client.from(entity).upsert(payload, onConflict: 'id'));
    //go to the tabke from db and save it b upsert ,if i already have row b nfs id replace it

  }

  @override
  Future<List<Map<String, dynamic>>> pullSince(   //pull row mn supabase
    String entity,
    String? since, {
    int limit = 500,
  }) async {
    final rows = await _guard(() {
      var query = _client.from(entity).select(); //!!from this table give me everything
      if (since != null) query = query.gt('server_updated_at', since);// lw 3ndna time fe row
                                      //.gt =greater than (ybaa newer y3ny)
      return query.order('server_updated_at', ascending: true).limit(limit);
      //return them we by order al hwa oldest first//awdeh supabase
    });
    return List<Map<String, dynamic>>.from(rows as List); //turn supabase answer into list of maps
  }

  Future<Object?> _guard(Future<Object?> Function() call) async { //when something goes wrong
    try {
      return await call();
    } on PostgrestException catch (e) {
      // Expired session → try again after the token refreshes.
      final expired = e.code == 'PGRST301' || e.message.toLowerCase().contains('jwt'); //bashof lw expired
      if (expired) throw RemoteUnavailable(e.message); //y3ny oly couldn't get there, try later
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
