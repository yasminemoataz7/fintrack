import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// The phone's local SQLite database (Drift).
// After changing anything here, run:
//   dart run build_runner build --delete-conflicting-outputs

/// Rows of every synced table, stored as JSON with Supabase column names.
@DataClassName('LocalRowEntry')
class LocalRows extends Table {
  /// Supabase table name, e.g. 'transactions'.
  TextColumn get entity => text()();
  TextColumn get id => text()();
  TextColumn get payload => text()();
  TextColumn get updatedAt => text().nullable()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {entity, id};
}

/// Changes made on this phone that still need uploading, oldest first.
@DataClassName('QueuedChangeEntry')
class SyncQueue extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get entity => text()();
  TextColumn get rowId => text()();
  TextColumn get payload => text()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Per table: server_updated_at of the newest row already downloaded.
@DataClassName('SyncCursorEntry')
class SyncCursors extends Table {
  TextColumn get entity => text()();
  TextColumn get serverUpdatedAt => text()();

  @override
  Set<Column> get primaryKey => {entity};
}

@DriftDatabase(tables: [LocalRows, SyncQueue, SyncCursors])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'fintrack'));

  @override
  int get schemaVersion => 1;
}
