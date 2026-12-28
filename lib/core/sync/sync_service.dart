import 'dart:async';

import 'local_store.dart';
import 'remote_api.dart';
import 'sync_models.dart';

//when online push queue to supabse and pull new rows
class SyncService {
  SyncService({//lazem takhod both phone db and supabase
    required this.local,
    required this.remote,
    this.entities = syncedEntities,
    this.interval = const Duration(seconds: 30), //sync kol 30 secs
    this.maxAttempts = 5,  //max times of attempt 5
    this.pageSize = 500,  //download 500 rows at a time
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final LocalStore local;
  final RemoteApi remote;
  final List<String> entities;
  final Duration interval;
  final int maxAttempts;
  final int pageSize;
  final DateTime Function() _clock;


  final _statusController = StreamController<SyncStatus>.broadcast(); //.broadcast y3ny many listerns to listen at once
  SyncStatus _status = SyncStatus.initial;//da baa ycall intial status al hwa idle
  Timer? _timer; //ready made dart class m3nato every 30 seconds run de
  Timer? _debounce;//every 2 sec after a change
  Future<SyncStatus>? _running; //if the sync is currently running

  SyncStatus get status => _status;  //read the current status

  Stream<SyncStatus> watchStatus() async* {
    yield _status; //send the status 3ltol
    yield* _statusController.stream; //send stream al status kolo
  }

  //Starts automatic syncing (call after sign-in).
  void start() {
    _timer?.cancel(); //awel haga cancel any old timer ashan mybash fe 2
    _timer = Timer.periodic(interval, (_) => syncNow()); //.periodic run haga again and again , interval and do syncnow
    syncNow(); //we de ashan a sync autamotially m3odsh 30 sec
  }

  // Stops automatic syncing (call on sign-out).
  void stop() {
    _timer?.cancel();
    _timer = null;
    _debounce?.cancel();
    _debounce = null;
  }

  void scheduleSoon() { //hena changes bthsl after 2s mn ama user yghyr ay haga
    if (_timer == null) return; // not signed in / not started
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), syncNow);
  }

//lw fe sync already shghal rg3o lw mfesh aamel new one we lw khls sync afdeeh
  Future<SyncStatus> syncNow() => _running ??= _run().whenComplete(() => _running = null);


//al function de al syncnow bt3mlha call
  Future<SyncStatus> _run() async {
    _emit(_status.copyWith(state: SyncState.syncing)); //ashan ytl3 ano bysync y3ny
    try {
      await _push();//aamelhom bltrteeb
      await _pull();
      _emit(SyncStatus(state: SyncState.idle, lastSyncedAt: _clock()));
    } on RemoteUnavailable catch (e) {
      _emit(_status.copyWith(state: SyncState.offline, message: e.message));
    } catch (e) {
      _emit(_status.copyWith(state: SyncState.error, message: e.toString()));
    }
    return _status;
  }

  Future<void> _push() async { //upload baa al changes mn queue ala supabase
    final changes = await local.pendingChanges(maxAttempts: maxAttempts);
    for (final change in changes) { //go through baa queue od pending changes one by one
      try {
        await remote.upsert(change.entity, change.payload); //de bthot f supabase
        await local.markPushed(change.seq); //shleeh baa mn queue
      } on RemoteRejected catch (e) {
        await local.markFailed(change.seq, e.message);
      }
      // RemoteUnavailable is not caught: stop pushing and keep the order.
    }
  }

  Future<void> _pull() async { //download new rows mn supabse
    for (final entity in entities) { //for every table
      while (true) {
        final since = await local.cursor(entity);
        final rows = await remote.pullSince(entity, since, limit: pageSize); //hal rows atghyrt mn sa3t since al fo2eha
        if (rows.isEmpty) break; //nothing new next table
        await local.applyRemote(entity, rows);//save them on the phone
        final newest = rows.last['server_updated_at'];
        if (newest is String) await local.setCursor(entity, newest); //set baa new cursor ala akher update hsl
        if (rows.length < pageSize || newest is! String) break; //lw a2l mn 500 khlas lw 500 kml momken ybaa fe rows tnya
      }
    }
  }

  void _emit(SyncStatus s) {  //de emit al fo2 bakhod status we bb3tha lel providor
    _status = s;
    if (!_statusController.isClosed) _statusController.add(s); //status controler de al fo2 wna aamlaha broadcast ashan kol
                                                               //notifiers ysm3o
  }

  void dispose() { //khlas bt shut down
    stop();
    _statusController.close();
  }
}
