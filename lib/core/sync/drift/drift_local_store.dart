import 'dart:convert'; // jsonEncode / jsonDecode: map <-> text

import 'package:drift/drift.dart'; // drift nfso: select, insert, watch, transaction

import '../local_store.dart'; // al contract al ana bnfzo hena
import '../sync_models.dart'; // QueuedChange we rowUpdatedAt
import 'app_database.dart'; // al 3 tables: LocalRows, SyncQueue, SyncCursors

//da al real version bta3 local_store: by3ml al CRUD bgd 3la sqlite fel phone
class DriftLocalStore implements LocalStore { //implements = mdy 3la al contract fa lazem a3ml kol functions
  DriftLocalStore(this.db, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;
  //bakhod al db, we clock optional lel tests, lw mfesh ast3ml al w2t al 7a2e2y

  final AppDatabase db; //al real local db, by3mlha localStoreProvider mara whda bs (singleton)
  final DateTime Function() _clock; //function btdeny al w2t delw2ty

  //bt7wel al text (json) al mt5zn fel payload le map tany
  static Map<String, dynamic> _decode(String json) =>
      Map<String, dynamic>.from(jsonDecode(json) as Map); //jsonDecode: text -> map

  //bt7wel al map le row gahz yt7at fe LocalRows (companion = shakl al row abl al insert)
  LocalRowsCompanion _companion(String entity, Map<String, dynamic> row) =>
      LocalRowsCompanion.insert(
        entity: entity, //anhy feature: 'transactions'
        id: row['id'] as String, //al id bta3 al row
        payload: jsonEncode(row), //al row kolo ka text (zy toMap fel lec)
        updatedAt: Value(row['updated_at'] as String?), //emta et3dl (lel last write wins)
        deleted: Value(row['deleted_at'] != null), //lw feh deleted_at ybaa deleted = true (soft delete)
      );

  //READ live: kol al rows bta3t feature, we bt3ml stream
  @override
  Stream<List<Map<String, dynamic>>> watchRows(String entity) =>
      (db.select(db.localRows)..where((r) => r.entity.equals(entity) & r.deleted.equals(false)))
      //select mn LocalRows: al feature de bs we msh deleted
          .watch() //hena baa al drift feature: tb3t tany lwhdha kol ama al table yt8yr (msh mwgoda fe sqflite)
          .map((rows) => rows.map((r) => _decode(r.payload)).toList()); //kol row: payload text -> map

  //READ once: kol al rows mara whda bs
  @override
  Future<List<Map<String, dynamic>>> getRows(String entity, {bool includeDeleted = false}) async {
    final query = db.select(db.localRows)..where((r) => r.entity.equals(entity)); //al feature de bs
    if (!includeDeleted) query.where((r) => r.deleted.equals(false)); //lw msh 3ayza al deleted, ashelhom
    final rows = await query.get(); //.get() = run mara whda (zy db.query fe sqflite)
    return rows.map((r) => _decode(r.payload)).toList(); //text -> map
  }

  //READ one: row whda bel id
  @override
  Future<Map<String, dynamic>?> getRow(String entity, String id) async {
    final row = await (db.select(db.localRows)
      ..where((r) => r.entity.equals(entity) & r.id.equals(id))) //al feature de we al id da
        .getSingleOrNull(); //row whda aw null lw msh mwgoda
    return row == null ? null : _decode(row.payload); //lw mwgoda text -> map
  }


  /// Saves one row and queues it. Must run inside a transaction.
  //helper: save + queue lel row whda, lazem yt3ml gowa transaction
  Future<void> _writeInside(String entity, Map<String, dynamic> row) async {
    final stamped = Map<String, dynamic>.of(row) //copy mn al row
      ..['updated_at'] = _clock().toUtc().toIso8601String(); //w a7ot updated_at = delw2ty
    final id = stamped['id'] as String; //al id
    await db.into(db.localRows).insertOnConflictUpdate(_companion(entity, stamped));
    //1. save: lw al id mwgod replace (upsert = ConflictAlgorithm.replace fel lec)
    // Only the latest version of a row needs uploading.
    await (db.delete(db.syncQueue)
      ..where((q) => q.entity.equals(entity) & q.rowId.equals(id))) //2. bams7 ay change adem lel row da fel queue
        .go(); //go = nfz al delete
    await db.into(db.syncQueue).insert( //3. a7ot al change al gded fel queue
      SyncQueueCompanion.insert(
        entity: entity, //anhy feature
        rowId: id, //anhy row
        payload: jsonEncode(stamped), //al row ka text
        createdAt: _clock(), //emta et3ml
      ),
    );
  }

  //save row whda: save + queue fe transaction whda (ya al etnen ya wala wahed)
  @override
  Future<void> writeLocal(String entity, Map<String, dynamic> row) =>
      db.transaction(() => _writeInside(entity, row));

  //save kaza row m3 b3d fe transaction whda (zy transfer: 2 wallets + transfer)
  @override
  Future<void> writeLocalMany(List<({String entity, Map<String, dynamic> row})> writes) =>
      db.transaction(() async { //transaction: lw wahed fail kolo yrg3
        for (final write in writes) { //kol row
          await _writeInside(write.entity, write.row); //save + queue
        }
      });

  //al changes al mstnya upload, bel tarteeb
  @override
  Future<List<QueuedChange>> pendingChanges({int limit = 500, int maxAttempts = 5}) async {
    final rows = await (db.select(db.syncQueue)
      ..where((q) => q.attempts.isSmallerThanValue(maxAttempts)) //skip ay change fail 5 marat
      ..orderBy([(q) => OrderingTerm.asc(q.seq)]) //al adem al awel (seq al autoincrement)
      ..limit(limit)) //max 500
        .get(); //mara whda
    return rows
        .map(
          (r) => QueuedChange( //bt7wel row drift le QueuedChange (sync_models)
        seq: r.seq,
        entity: r.entity,
        rowId: r.rowId,
        payload: _decode(r.payload), //text -> map
        attempts: r.attempts,
      ),
    )
        .toList();
  }

  //3dd al changes al mstnya, live
  @override
  Stream<int> watchPendingCount() {
    final count = db.syncQueue.seq.count(); //count(seq) fel queue
    return (db.selectOnly(db.syncQueue)..addColumns([count])) //select al count bs
        .watchSingle() //stream: rakam whd, ytb3t tany kol ama al queue yt8yr
        .map((row) => row.read(count) ?? 0); //a2ra al rakam, lw null ybaa 0
  }

  //uploaded tmam: ams7o mn al queue
  @override
  Future<void> markPushed(int seq) =>
      (db.delete(db.syncQueue)..where((q) => q.seq.equals(seq))).go();

  //upload fail: attempts + 1 we a7fz al error
  @override
  Future<void> markFailed(int seq, String error) => db.customUpdate(
    'UPDATE sync_queue SET attempts = attempts + 1, last_error = ? WHERE seq = ?', //raw sql
    variables: [Variable.withString(error), Variable.withInt(seq)], //al ? bel tarteeb: error we seq
    updates: {db.syncQueue},
    //b2ol l drift en syncQueue et8yr, 3shan watchPendingCount ytb3t tany (raw sql drift msh bshofo lwhdo)
  );

  //al rows al gaya mn supabase: a7fzha bel last write wins
  @override
  Future<void> applyRemote(String entity, List<Map<String, dynamic>> rows) =>
      db.transaction(() async { //kolohom fe transaction whda
        for (final remote in rows) { //kol row gay mn supabase
          final local = await getRow(entity, remote['id'] as String); //al nos5a al 3ndy fel phone
          if (local != null) { //lw 3ndy nos5a
            final localAt = rowUpdatedAt(local); //emta al phone 3dlha
            final remoteAt = rowUpdatedAt(remote); //emta supabase 3dlha
            // Last-write-wins: keep the local copy if it is newer.
            if (localAt != null && remoteAt != null && localAt.isAfter(remoteAt)) continue;
            //lw bta3ty ahdas, skip we sebha
          }
          await db.into(db.localRows).insertOnConflictUpdate(_companion(entity, remote));
          //save (upsert), msh fel queue 3shan hya aslun 3la supabase. we da by5ly watchRows ytb3t tany
        }
      });

  //al bookmark: a5er server_updated_at nzlto lel feature de
  @override
  Future<String?> cursor(String entity) async {
    final row = await (db.select(db.syncCursors)..where((c) => c.entity.equals(entity)))
        .getSingleOrNull(); //row whda aw null
    return row?.serverUpdatedAt; //lw null ybaa 3omry ma nzlt, fa nzl kolo
  }

  //a7rk al bookmark le w2t gded
  @override
  Future<void> setCursor(String entity, String serverUpdatedAt) => db
      .into(db.syncCursors)
      .insertOnConflictUpdate( //upsert: lw al feature leha cursor a8yro, lw la a3ml wahed
    SyncCursorsCompanion.insert(entity: entity, serverUpdatedAt: serverUpdatedAt),
  );

  //sign out: ams7 kol 7aga fel 3 tables
  @override
  Future<void> clear() => db.transaction(() async {
    await db.delete(db.localRows).go(); //al data
    await db.delete(db.syncQueue).go(); //al queue
    await db.delete(db.syncCursors).go(); //al bookmarks
  });

  //a2fl al db (zy db.close() fel lec)
  @override
  Future<void> close() => db.close();
}
