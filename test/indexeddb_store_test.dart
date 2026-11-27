@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:flutter_test/flutter_test.dart';
import 'package:logit/models/transaction.dart';
import 'package:logit/storage/indexeddb_store.dart';
import 'package:logit/storage/web_logit_store.dart';
import 'package:logit/web_import/v1_import.dart';
import 'package:web/web.dart' as web;

void main() {
  final data = V1ImportData.parse('''
    {"format":"logit-pwa-import","formatVersion":1,"sourceDatabaseVersion":3,
     "tables":{"transactions":[{"id":"0001","title":"Test","category":"LEGACY",
     "amount":12.3456789012345,"date":"2024-10-03T12:30:11.123456+08:00"}],
     "calorie_records":[{"id":"0001","date":"2024-10-03","breakfast":10,
     "lunch":20,"dinner":30,"snack":0,"total":77.5,"weight":null}]}}
  ''');
  late String name;
  late IndexedDbStore store;
  var sequence = 0;
  setUp(() {
    name = 'logit-test-${DateTime.now().microsecondsSinceEpoch}-${sequence++}';
    store = IndexedDbStore.forDatabase(name);
  });
  tearDown(() async {
    final removed = Completer<void>();
    final request = web.window.indexedDB.deleteDatabase(name);
    request.onsuccess = ((web.Event _) => removed.complete()).toJS;
    request.onerror = ((web.Event _) => removed.completeError(
      StateError('Test DB cleanup failed'),
    )).toJS;
    await removed.future;
  });

  test(
    'overlapping imports commit once and preserve all fields after reopening',
    () async {
      final other = IndexedDbStore.forDatabase(name);
      final results = await Future.wait([
        store.importV1(data),
        other.importV1(data),
      ]);
      expect(
        results,
        unorderedEquals([
          (inserted: 2, unchanged: 0),
          (inserted: 0, unchanged: 2),
        ]),
      );
      expect(await other.getAllTransactions(), data.transactions);
      expect(await other.getAllCalorieRecords(), data.calorieRecords);

      final extraFinance = {...data.transactions.single, 'id': '0002'};
      final extra = V1ImportData(
        transactions: [data.transactions.single, extraFinance],
        calorieRecords: data.calorieRecords,
      );
      expect(await other.importV1(extra), (inserted: 1, unchanged: 2));
    },
  );

  test(
    'a calorie conflict aborts both tables, leaving existing records intact',
    () async {
      await store.insertCalorieRecord(data.calorieRecords.single);
      final conflicting = V1ImportData(
        transactions: data.transactions,
        calorieRecords: [
          {...data.calorieRecords.single, 'id': 'new'},
          {...data.calorieRecords.single, 'weight': 50},
        ],
      );
      await expectLater(
        store.importV1(conflicting),
        throwsA(isA<ImportConflictException>()),
      );
      expect(await store.getAllTransactions(), isEmpty);
      expect(await store.getAllCalorieRecords(), data.calorieRecords);
    },
  );

  test('signed zero differences are detected', () async {
    final negative = {...data.transactions.single, 'amount': -0.0};
    await store.insertTransaction(negative);
    final stored = (await store.getAllTransactions()).single['amount'] as num;
    expect(stored.isNegative, isTrue);
    final positive = V1ImportData(
      transactions: [
        {...negative, 'amount': 0.0},
      ],
      calorieRecords: [],
    );
    await expectLater(
      store.importV1(positive),
      throwsA(isA<ImportConflictException>()),
    );
  });

  test(
    'a normal same-day edit preserves raw dates and legacy categories',
    () async {
      await store.importV1(data);
      final ui = WebLogitStore.forStore(store);
      final old = (await ui.getAllTransactions()).single;
      expect(old.category, ExpenseCategory.OTHERS);
      await ui.updateTransaction(
        Transaction(
          id: old.id,
          title: 'Changed title',
          category: old.category,
          amount: old.amount,
          date: DateTime(old.date.year, old.date.month, old.date.day),
        ),
      );
      expect((await store.getAllTransactions()).single, {
        ...data.transactions.single,
        'title': 'Changed title',
      });
      final calorie = (await ui.getAllCalorieRecords()).single;
      expect(calorie.total, 77.5);
      expect(calorie.weight, isNull);
      await ui.updateCalorieRecord(calorie);
      expect(await store.getAllCalorieRecords(), data.calorieRecords);
    },
  );

  test(
    'normal edits, duplicate inserts, missing updates and deletes',
    () async {
      final finance = data.transactions.single;
      final calories = data.calorieRecords.single;
      await store.insertTransaction(finance);
      await store.insertCalorieRecord(calories);
      await expectLater(store.insertTransaction(finance), throwsStateError);
      final edited = {...finance, 'title': 'Edited'};
      final weighed = {...calories, 'weight': 65.75};
      await store.updateTransaction(edited);
      await store.updateCalorieRecord(weighed);
      expect(await store.getAllTransactions(), [edited]);
      expect(await store.getAllCalorieRecords(), [weighed]);
      await store.deleteTransaction(finance['id']! as String);
      await store.deleteCalorieRecord(calories['id']! as String);
      await expectLater(store.updateTransaction(finance), throwsStateError);
      expect(await store.getAllTransactions(), isEmpty);
      expect(await store.getAllCalorieRecords(), isEmpty);
    },
  );
}
