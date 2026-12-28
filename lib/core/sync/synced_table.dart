import '../utils/uuid.dart';
import 'local_store.dart';



//prepare map and saves it offline we in the queue

class SyncedTable {  //kol teammate 3ndo synched table for his feature
  SyncedTable({
    required this.entity,  //asm feature
    required LocalStore local,  //obj mn local_store
    required String? Function() currentUserId,
    void Function()? onChanged,
    DateTime Function()? clock,
  })  : _local = local,
        _currentUserId = currentUserId,
        _onChanged = onChanged,
        _clock = clock ?? DateTime.now;
  final String entity;
  final LocalStore _local;
  final String? Function() _currentUserId;
  final void Function()? _onChanged;
  final DateTime Function() _clock;


  Stream<List<Map<String, dynamic>>> watchAll() => _local.watchRows(entity);

  Future<List<Map<String, dynamic>>> getAll() => _local.getRows(entity);

  Future<Map<String, dynamic>?> get(String id) async {
    final row = await _local.getRow(entity, id); //b read row b id we entity mo3ynen
    return row == null || row['deleted_at'] != null ? null : row;
  }
  Map<String, dynamic> _prepare(Map<String, dynamic> row) { //get row ready before saving
    final userId = _currentUserId();
    if (userId == null) throw StateError('Not signed in');
    final r = Map<String, dynamic>.of(row)..remove('server_updated_at');//b3ml copy mn row we ashel hett server updated at mno
    final id = r['id'];
    if (id is! String || id.isEmpty) r['id'] = uuidV4();
    r['user_id'] ??= userId;
    return r;
  }
  Future<Map<String, dynamic>> save(Map<String, dynamic> row) async {
    final r = _prepare(row);
    await _local.writeLocal(entity, r); //save
    _onChanged?.call(); //bt2oly ano fe haga atghyrt
    return r;
  }

  Future<List<Map<String, dynamic>>> saveAll(List<Map<String, dynamic>> rows) =>
      saveMany([for (final row in rows) (this, row)]);

  static Future<List<Map<String, dynamic>>> saveMany(//return lost of saved rows as maps
      List<(SyncedTable, Map<String, dynamic>)> writes, //input is list of rows (which table,which row)
      ) async {
    if (writes.isEmpty) return const [];
    final prepared = [for (final (table, row) in writes) table._prepare(row)];//prepare every row in the list
    await writes.first.$1._local.writeLocalMany([ //write.first is the first pair al hwa table bt2oly a savve f anhy
      for (var i = 0; i < writes.length; i++)//for loop ashan a save al egbat
        (entity: writes[i].$1.entity, row: prepared[i]),
    ]);
    for (final table in writes.map((w) => w.$1).toSet()) {
      table._onChanged?.call();  //bt set hagat al atghyrt
    }
    return prepared;
  }
  Future<void> delete(String id) async {
    final row = await _local.getRow(entity, id);
    if (row == null || row['deleted_at'] != null) return;
    row['deleted_at'] = _clock().toUtc().toIso8601String(); //mark it dleted we ahot date
    await _local.writeLocal(entity, row);
    _onChanged?.call();
  }
}