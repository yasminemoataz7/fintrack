import 'sync_models.dart';
//this class explains what local storgae need to do bzbt
abstract class LocalStore {

  Stream<List<Map<String, dynamic>>> watchRows(String entity);//gives all the live rows of feature de
  Future<List<Map<String, dynamic>>> getRows(String entity, {bool includeDeleted = false});//list of map (rows)
  Future<Map<String, dynamic>?> getRow(String entity, String id);//row wahed
  Future<void> writeLocal(String entity, Map<String, dynamic> row);//save row
  Future<void> writeLocalMany(List<({String entity, Map<String, dynamic> row})> writes);//save rows
  Future<List<QueuedChange>> pendingChanges({int limit = 500, int maxAttempts = 5});//bt reutrn queue of all changes hslt
  Stream<int> watchPendingCount();//stream keeps sending while evrything is updating
  Future<void> markPushed(int seq); //yaany kol ama push tghyer ala supabase btshelo
  Future<void> markFailed(int seq, String error); //al error al hsl ashan myt3mlsh push ala supabase
  Future<void> applyRemote(String entity, List<Map<String, dynamic>> rows); //get rows from supabase
  Future<String?> cursor(String entity); //al cursor function al kona aamlenha ashan tget akher update
  Future<void> setCursor(String entity, String serverUpdatedAt); //baad ama download akher updated version set new curoser
  Future<void> clear(); //empty kol haga at signout
  Future<void> close();
}
