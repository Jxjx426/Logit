import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../models/calorie_cycle.dart';
import '../web_import/v1_import.dart';

typedef StoredRow = Map<String, Object?>;

class ImportConflictException implements Exception {
  const ImportConflictException();
}

class IndexedDbStore {
  IndexedDbStore.forDatabase(this._name);

  final String _name;
  static final instance = IndexedDbStore.forDatabase('logit-web');
  static const _finance = 'transactions';
  static const _calories = 'calorie_records';

  Future<web.IDBDatabase> _open() {
    final ready = Completer<web.IDBDatabase>();
    final request = web.window.indexedDB.open(_name, 1);
    request.onblocked = ((web.Event _) {
      if (!ready.isCompleted) {
        ready.completeError(
          StateError('Close other Logit tabs and try again.'),
        );
      }
    }).toJS;
    request.onupgradeneeded = ((web.Event _) {
      if (ready.isCompleted) {
        request.transaction!.abort();
        return;
      }
      final db = request.result as web.IDBDatabase;
      final options = web.IDBObjectStoreParameters(keyPath: 'id'.toJS);
      db.createObjectStore(_finance, options);
      db.createObjectStore(_calories, options);
    }).toJS;
    request.onerror = ((web.Event _) {
      if (!ready.isCompleted) {
        ready.completeError(
          StateError(request.error?.message ?? 'Could not open local storage.'),
        );
      }
    }).toJS;
    request.onsuccess = ((web.Event _) {
      final db = request.result as web.IDBDatabase;
      if (ready.isCompleted) {
        db.close();
      } else {
        ready.complete(db);
      }
    }).toJS;
    return ready.future;
  }

  Future<void> _run(
    List<String> tables,
    String mode,
    void Function(_Batch batch) schedule,
  ) async {
    final db = await _open();
    try {
      final tx = db.transaction(
        tables.map((name) => name.toJS).toList().toJS,
        mode,
      );
      final batch = _Batch(tx);
      try {
        schedule(batch);
      } catch (error) {
        batch.abort(error);
      }
      await batch.completed;
    } finally {
      db.close();
    }
  }

  Future<List<StoredRow>> getAllTransactions() => _getAll(_finance);
  Future<List<StoredRow>> getAllCalorieRecords() async {
    final rows = await _getAll(_calories);
    return _orderCalorieRows(rows);
  }

  // Keep the original calendar's date-text sort, including its handling of
  // ties on the primary-key-ordered results of IndexedDB getAll().
  static List<StoredRow> _orderCalorieRows(List<StoredRow> rows) =>
      rows
        ..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));

  Future<List<StoredRow>> _getAll(String table) async {
    late List<StoredRow> rows;
    await _run([table], 'readonly', (batch) {
      batch.onResult(batch.tx.objectStore(table).getAll(), (result) {
        rows = _asRows(result);
      });
    });
    return rows;
  }

  Future<void> insertTransaction(StoredRow row) => _insert(_finance, row);
  Future<void> insertCalorieRecord(StoredRow row) => _insert(_calories, row);

  Future<void> _insert(String table, StoredRow row) =>
      _run([table], 'readwrite', (batch) {
        batch.tx.objectStore(table).add(row.jsify());
      });

  Future<void> deleteTransaction(String id) => _delete(_finance, id);
  Future<void> deleteCalorieRecord(String id) => _delete(_calories, id);

  // Meal saves must respect weights written by other tabs since the form was
  // loaded, including old weights on records that aren't Day 1.
  Future<void> updateCalorieIntake(StoredRow intake) => _run(
    [_calories],
    'readwrite',
    (batch) {
      final store = batch.tx.objectStore(_calories);
      final key = (intake['id'] as String).toJS;
      batch.onResult(store.get(key), (result) {
        if (result == null) throw StateError('The calorie record was removed.');
        final row = _asRow(result);
        const meals = ['breakfast', 'lunch', 'dinner', 'snack'];
        if (meals.every((meal) => row[meal] == intake[meal])) return;
        const fields = [...meals, 'total'];
        for (final field in fields) {
          row[field] = intake[field];
        }
        if (row['weight'] == null && fields.every((field) => row[field] == 0)) {
          store.delete(key);
        } else {
          store.put(row.jsify());
        }
      });
    },
  );

  Future<void> updateCycleStartWeight(
    String id,
    double weight, {
    required double? expectedWeight,
  }) => _run([_calories], 'readwrite', (batch) {
    _validateWeight(weight);
    final store = batch.tx.objectStore(_calories);
    batch.onResult(store.getAll(), (result) {
      final row = _cycleStart(_asRows(result), id);
      if (row['weight'] == weight) return;
      if (row['weight'] != expectedWeight) {
        throw StateError('The starting weight changed. Reload and try again.');
      }
      row['weight'] = weight;
      store.put(row.jsify());
    });
  });

  Future<void> insertDailyCalorieRecord(StoredRow row) => _run(
    [_calories],
    'readwrite',
    (batch) {
      final store = batch.tx.objectStore(_calories);
      final id = row['id'] as String;
      final weight = row['weight'] as num?;
      if (weight != null) _validateWeight(weight);
      // Verify after queuing the new row so IndexedDB supplies the same key
      // order as on any subsequent read. Aborting rolls back the insertion.
      store.add(row.jsify());
      batch.onResult(store.getAll(), (result) {
        final rows = _asRows(result);
        if (weight != null) _cycleStart(rows, id);
        final day = DateTime.parse(row['date'] as String);
        for (final other in rows) {
          if (other['id'] == id) continue;
          final date = DateTime.parse(other['date'] as String);
          if (date.year == day.year &&
              date.month == day.month &&
              date.day == day.day) {
            throw StateError('A calorie record already exists for this date.');
          }
        }
      });
    },
  );

  static StoredRow _cycleStart(List<StoredRow> rows, String id) {
    _orderCalorieRows(rows);
    final index = rows.indexWhere((row) => row['id'] == id);
    if (index < 0 || index % CalorieCycle.length != 0) {
      throw StateError('This record is no longer the first day of a cycle.');
    }
    return rows[index];
  }

  static void _validateWeight(num weight) {
    if (!weight.isFinite || weight <= 0) {
      throw ArgumentError('Enter a positive, finite weight.');
    }
  }

  Future<void> _delete(String table, String id) =>
      _run([table], 'readwrite', (batch) {
        batch.tx.objectStore(table).delete(id.toJS);
      });

  Future<void> updateTransaction(
    StoredRow row, {
    void Function(StoredRow previous, StoredRow next)? onEdit,
  }) => _update(_finance, row, onEdit);
  Future<void> updateCalorieRecord(
    StoredRow row, {
    void Function(StoredRow previous, StoredRow next)? onEdit,
  }) => _update(_calories, row, onEdit);

  Future<void> _update(
    String table,
    StoredRow row,
    void Function(StoredRow previous, StoredRow next)? onEdit,
  ) => _run([table], 'readwrite', (batch) {
    final store = batch.tx.objectStore(table);
    final id = row['id'] as String;
    batch.onResult(store.get(id.toJS), (result) {
      if (result == null) throw StateError('The record no longer exists.');
      final next = StoredRow.of(row);
      onEdit?.call(_asRow(result), next);
      store.put(next.jsify());
    });
  });

  Future<({int inserted, int unchanged})> importV1(V1ImportData data) async {
    var inserted = 0;
    var unchanged = 0;
    final tables = {
      _finance: data.transactions,
      _calories: data.calorieRecords,
    };
    await _run(tables.keys.toList(), 'readwrite', (batch) {
      for (final table in tables.entries) {
        final store = batch.tx.objectStore(table.key);
        final seen = <String>{};
        for (final row in table.value) {
          final id = row['id'] as String;
          if (!seen.add(id)) {
            throw FormatException('Duplicate ID in ${table.key}.');
          }
          batch.onResult(store.get(id.toJS), (existing) {
            if (existing == null) {
              store.add(row.jsify());
              inserted++;
            } else if (_identicalRow(_asRow(existing), row)) {
              unchanged++;
            } else {
              throw const ImportConflictException();
            }
          });
        }
      }
    });
    return (inserted: inserted, unchanged: unchanged);
  }

  static StoredRow _asRow(JSAny value) =>
      StoredRow.from(value.dartify() as Map);

  static List<StoredRow> _asRows(JSAny? result) =>
      (result as JSArray<JSObject>).toDart.map(_asRow).toList();

  static bool _identicalRow(StoredRow left, StoredRow right) {
    if (left.length != right.length) return false;
    for (final field in left.entries) {
      if (!right.containsKey(field.key)) return false;
      final a = field.value;
      final b = right[field.key];
      if (a != b || (a is num && b is num && a.isNegative != b.isNegative)) {
        return false;
      }
    }
    return true;
  }
}

// IndexedDB transactions only remain active while scheduling requests or inside
// their native result callbacks. Keep all dependent reads and writes there.
class _Batch {
  _Batch(this.tx) {
    tx.oncomplete = ((web.Event _) => _done.complete()).toJS;
    tx.onabort = ((web.Event _) {
      _done.completeError(
        _failure ??
            StateError(
              tx.error?.message ?? 'Local storage transaction aborted.',
            ),
      );
    }).toJS;
  }

  final web.IDBTransaction tx;
  final _done = Completer<void>();
  Object? _failure;
  Future<void> get completed => _done.future;

  void abort(Object reason) {
    if (_failure != null) return;
    _failure = reason;
    tx.abort();
  }

  void onResult(web.IDBRequest request, void Function(JSAny? result) callback) {
    request.onsuccess = ((web.Event _) {
      if (_failure != null) return;
      try {
        callback(request.result);
      } catch (error) {
        abort(error);
      }
    }).toJS;
  }
}
