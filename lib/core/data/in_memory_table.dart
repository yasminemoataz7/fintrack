import 'dart:async';

/// Tiny in-memory "table" used by mock repositories.
/// `watch()` emits the current rows immediately and again after every change.
class InMemoryTable<T> {
  InMemoryTable([List<T>? seed]) : _rows = [...?seed];

  final List<T> _rows;
  final _changes = StreamController<List<T>>.broadcast();

  List<T> get rows => List.unmodifiable(_rows);

  Stream<List<T>> watch() async* {
    yield rows;
    yield* _changes.stream;
  }

  void insert(T row) => _mutate(() => _rows.add(row));

  void replaceWhere(bool Function(T) test, T row) => _mutate(() {
        final i = _rows.indexWhere(test);
        if (i == -1) throw StateError('Row not found');
        _rows[i] = row;
      });

  void removeWhere(bool Function(T) test) => _mutate(() => _rows.removeWhere(test));

  void _mutate(void Function() change) {
    change();
    _changes.add(rows);
  }
}

/// Simple id generator for mocks (real rows use Postgres / client UUIDs).
int _counter = 0;
String mockId(String prefix) => '$prefix-${++_counter}';
