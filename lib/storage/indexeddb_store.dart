import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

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
  Future<List<StoredRow>> getAllCalorieRecords() => _getAll(_calories);

  Future<List<StoredRow>> _getAll(String table) async {
    late List<StoredRow> rows;
    await _run([table], 'readonly', (batch) {
      batch.onResult(batch.tx.objectStore(table).getAll(), (result) {
        rows = (result as JSArray<JSObject>).toDart.map(_asRow).toList();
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
