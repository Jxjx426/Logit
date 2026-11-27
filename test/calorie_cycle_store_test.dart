@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:flutter_test/flutter_test.dart';
import 'package:logit/models/calorie_record.dart';
import 'package:logit/storage/indexeddb_store.dart';
import 'package:logit/storage/web_logit_store.dart';
import 'package:logit/web_import/v1_import.dart';
import 'package:web/web.dart' as web;

StoredRow _row(int day, {String? id, double? weight}) => {
  'id': id ?? 'record-$day',
  'date': '2024-03-${day.toString().padLeft(2, '0')}T00:00:00.123456',
  'breakfast': 0.123456789,
  'lunch': 0,
  'dinner': 0,
  'snack': 0,
  'total': 77.75,
  'weight': weight,
};

CalorieRecord _intake(int day, {String? id, double? weight}) => CalorieRecord(
  id: id ?? 'record-$day',
  date: DateTime(2024, 3, day, 12),
  breakfast: 0,
  lunch: 0,
  dinner: 0,
  snack: 0,
  total: 0,
  weight: weight,
);

void main() {
  late IndexedDbStore raw;
  late WebLogitStore ui;
  late String dbName;
  var counter = 0;

  setUp(() {
    dbName =
        'logit-test-cycles-${DateTime.now().microsecondsSinceEpoch}-${counter++}';
    raw = IndexedDbStore.forDatabase(dbName);
    ui = WebLogitStore.forStore(raw);
  });

  tearDown(() async {
    final request = web.window.indexedDB.deleteDatabase(dbName);
    final done = Completer<void>();
    request.onsuccess = ((web.Event _) => done.complete()).toJS;
    request.onerror = ((web.Event _) => done.completeError(
      StateError('Could not remove test DB.'),
    )).toJS;
    await done.future;
  });

  Future<void> seed(List<StoredRow> rows) => raw
      .importV1(V1ImportData(transactions: [], calorieRecords: rows))
      .then((_) {});

  test(
    'edits only the target Day 1 weight and rejects stale editors',
    () async {
      final rows = [
        for (var day = 1; day <= 13; day++)
          _row(day, weight: day == 10 ? 98.7654321 : null),
      ];
      await seed(rows.reversed.toList());
      await ui.updateCycleStartWeight(
        'record-11',
        68.125,
        expectedWeight: null,
      );
      final indexed = await raw.getAllCalorieRecords();
      expect(indexed, [
        ...rows.take(10),
        {...rows[10], 'weight': 68.125},
        ...rows.skip(11),
      ]);
      await expectLater(
        ui.updateCycleStartWeight('record-10', 70, expectedWeight: 98.7654321),
        throwsStateError,
      );
      await expectLater(
        ui.updateCycleStartWeight('record-11', 69, expectedWeight: null),
        throwsStateError,
      );
      // Inserting a record before this cycle changes its first record.
      await seed([_row(1, id: 'extra-earlier')]);
      await expectLater(
        ui.updateCycleStartWeight('record-11', 69, expectedWeight: 68.125),
        throwsStateError,
      );
      expect(
        (await raw.getAllCalorieRecords()).firstWhere(
          (r) => r['id'] == 'record-11',
        )['weight'],
        68.125,
      );
    },
  );

  test(
    'clearing meals respects the latest stored weight and exact original date',
    () async {
      final legacy = _row(2, weight: 75.1234567);
      await seed([_row(1), legacy, _row(3)]);
      final stale = _intake(1);
      await ui.updateCycleStartWeight('record-1', 70, expectedWeight: null);
      await ui.updateCalorieIntake(stale);
      await ui.updateCalorieRecord(_intake(2, weight: 123));
      await ui.updateCalorieIntake(_intake(3));
      final rows = await raw.getAllCalorieRecords();
      expect(rows.length, 2);
      expect(rows[0]['weight'], 70);
      expect(rows[1]['weight'], legacy['weight']);
      expect(rows[1]['date'], legacy['date']);
      for (final row in rows) {
        expect(row['total'], 0);
      }
    },
  );

  test(
    'identical meals retain imported totals and empty historical rows',
    () async {
      final empty = {..._row(1), 'breakfast': 0, 'total': 0};
      final historical = {..._row(2), 'breakfast': 0};
      await seed([empty, historical]);
      await ui.updateCalorieIntake(_intake(1));
      await ui.updateCalorieIntake(_intake(2));
      expect(await raw.getAllCalorieRecords(), [empty, historical]);
    },
  );

  test(
    'membership uses the original date-sort behavior even for many ties',
    () async {
      final rows = [
        for (var i = 0; i < 43; i++)
          _row(i.isEven ? 1 : 2, id: 'key-${i.toString().padLeft(2, '0')}'),
      ];
      await seed(rows.reversed.toList());
      // The previous PWA sorted the date strings on key-ordered getAll results.
      final expected = [...rows]
        ..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
      final displayed = await ui.getAllCalorieRecords();
      expect(displayed.map((r) => r.id), expected.map((r) => r['id']));
      for (var i = 0; i < expected.length; i += 10) {
        await ui.updateCycleStartWeight(
          displayed[i].id,
          88,
          expectedWeight: null,
        );
      }
      expect(
        (await raw.getAllCalorieRecords())
            .where((r) => r['weight'] != null)
            .map((r) => r['id']),
        [for (var i = 0; i < expected.length; i += 10) expected[i]['id']],
      );
    },
  );

  test(
    'prospective weighted inserts require an unoccupied day at a cycle start',
    () async {
      await seed([for (var day = 1; day <= 10; day++) _row(day)]);
      await expectLater(
        ui.insertCycleStartWeight(
          _intake(10, id: 'another-day-10', weight: 78),
        ),
        throwsStateError,
      );
      expect(await raw.getAllCalorieRecords(), hasLength(10));
      await ui.insertCycleStartWeight(_intake(11, weight: 68));
      await expectLater(
        ui.insertCalorieRecord(_intake(11, id: 'stale-intake')),
        throwsStateError,
      );
      // A second tab still displaying prospective Day 1 cannot add Day 2 weight.
      await expectLater(
        ui.insertCalorieRecord(_intake(12, weight: 71)),
        throwsStateError,
      );
      expect(await raw.getAllCalorieRecords(), hasLength(11));
      final start = (await raw.getAllCalorieRecords()).last;
      expect(start['weight'], 68);
      expect(start['total'], 0);
    },
  );
}
