import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// The phone's local SQLite database (Drift).
// After changing anything here, run:
// dart run build_runner build --delete-conflicting-outputs

/// Rows of every synced table, stored as JSON with Supabase column names.
@DataClassName('LocalRowEntry')

//da row bta3 ay local data bthsl msh kol feature leha bta3
class LocalRows extends Table { //tells it to run it like create table
//()() first one build the column and the seconf finishes it we momken aktb ay haga fl nos
  TextColumn get entity => text()();//bt2ol anhe feature this row bellongs to
  TextColumn get id => text()();
  TextColumn get payload => text()(); //actual row data baa
  TextColumn get updatedAt => text().nullable()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
//bshof row da got deleted or no constant de deafult val yaany eno false msh deleted
  @override
  Set<Column> get primaryKey => {entity, id};
}

/// Changes made on this phone that still need uploading, oldest first.
@DataClassName('QueuedChangeEntry')
class SyncQueue extends Table {
  IntColumn get seq => integer().autoIncrement()(); //baamel auto inc ashan kol shwya yzed we a update oldest first
  TextColumn get entity => text()();
  TextColumn get rowId => text()(); //anho row baa atghyr bzbt
  TextColumn get payload => text()();
  IntColumn get attempts => integer().withDefault(const Constant(0))(); //kam mra i tried
  TextColumn get lastError => text().nullable()(); //last error
  DateTimeColumn get createdAt => dateTime()(); //bt2oly al w2t bta3 tghyer
}

/// Per table: server_updated_at of the newest row already downloaded.
@DataClassName('SyncCursorEntry')  //ashan the next time we will ask supabase only for the newest updated data
class SyncCursors extends Table {
  TextColumn get entity => text()();
  TextColumn get serverUpdatedAt => text()();

  @override
  Set<Column> get primaryKey => {entity};
}

//database class
@DriftDatabase(tables: [LocalRows, SyncQueue, SyncCursors])
class AppDatabase extends _$AppDatabase { //da asm class al hyt3ml fe appdatabase .g
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'fintrack'));
//da constructor al byfth db, executor al mkan al feh db lw fe haga use it lw mfesh use fintrack al already mwgoda ala mobiline
  @override
  int get schemaVersion => 1; //we de version ashan lw aamlt migration aw ghyrt f haga
}
