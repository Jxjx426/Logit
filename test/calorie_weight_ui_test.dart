@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logit/screens/calories_screen.dart';
import 'package:logit/storage/indexeddb_store.dart';
import 'package:logit/storage/logit_store.dart' show LogitStore;
import 'package:logit/storage/web_logit_store.dart' show WebLogitStore;
import 'package:logit/web_import/v1_import.dart';
import 'package:web/web.dart' as web;

List<StoredRow> _recordsEndingToday(int count, Map<int, double> weights) {
  final today = DateTime.now();
  return List.generate(count, (index) {
    final day = index + 1;
    final date = DateTime(today.year, today.month, today.day - count + day, 12);
    return {
      'id': 'synthetic-${day.toString().padLeft(2, '0')}',
      'date': date.toIso8601String(),
      'breakfast': 100.25,
      'lunch': 200.75,
      'dinner': 300,
      'snack': 4,
      // Historical totals can differ from the sum of the meals.
      'total': 610.5 + day,
      'weight': weights[day],
    };
  });
}

// IDB requests complete on the real browser event loop, outside fake frame time.
Future<void> _waitFor(WidgetTester tester, bool Function() condition) async {
  for (var attempt = 0; attempt < 150; attempt++) {
    await tester.pump(const Duration(milliseconds: 16));
    if (condition()) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
  }
  fail('The Calories screen did not reach the expected state.');
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  late String name;
  late IndexedDbStore database;
  var sequence = 0;

  setUp(() {
    name =
        'logit-weight-ui-test-${DateTime.now().microsecondsSinceEpoch}-${sequence++}';
    database = IndexedDbStore.forDatabase(name);
  });

  tearDown(() async {
    final done = Completer<void>();
    final request = web.window.indexedDB.deleteDatabase(name);
    request.onsuccess = ((web.Event _) => done.complete()).toJS;
    request.onerror = ((web.Event _) => done.completeError(
      StateError('Test database cleanup failed.'),
    )).toJS;
    await done.future;
  });

  Future<void> open(WidgetTester tester, List<StoredRow> records) async {
    await tester.runAsync(
      () => database.importV1(
        V1ImportData(transactions: [], calorieRecords: records),
      ),
    );
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    // The screen's store type is a platform alias. This suite exercises the web binding.
    final Object store = WebLogitStore.forStore(database);
    if (store is! LogitStore) fail('The web Calories store is required.');
    await tester.pumpWidget(
      MaterialApp(
        home: CaloriesScreen(store: store),
      ),
    );
    final mealButton = find.widgetWithText(
      ElevatedButton,
      records.isEmpty ? "Save today's intake" : "Update today's intake",
    );
    await _waitFor(
      tester,
      () =>
          mealButton.evaluate().isNotEmpty &&
          tester.widget<ElevatedButton>(mealButton).onPressed != null,
    );
  }

  Future<List<StoredRow>> stored(WidgetTester tester) async =>
      (await tester.runAsync(database.getAllCalorieRecords))!;

  testWidgets('the first Day 1 weight can be saved without entering meals', (
    tester,
  ) async {
    await open(tester, []);
    expect(find.text('Day 1 / 10'), findsOneWidget);
    final weight = find.byType(TextField).last;
    await tester.ensureVisible(weight);
    await tester.enterText(weight, '71.375');
    await _tap(tester, find.text('Save Weight'));
    await _waitFor(
      tester,
      () => find.text("Update today's intake").evaluate().isNotEmpty,
    );
    final row = (await stored(tester)).single;
    expect(row['weight'], 71.375);
    for (final meal in ['breakfast', 'lunch', 'dinner', 'snack', 'total']) {
      expect(row[meal], 0, reason: meal);
    }
  });

  testWidgets('Day 10 meal edits retain the exact imported weight', (
    tester,
  ) async {
    final records = _recordsEndingToday(10, {1: 72.5, 10: 101.12345});
    await open(tester, records);
    expect(find.text('Day 10 / 10'), findsOneWidget);
    expect(find.text('Save Weight'), findsNothing);
    expect(find.byType(TextField), findsNWidgets(4));
    final breakfast = find.byType(TextField).first;
    await tester.ensureVisible(breakfast);
    await tester.enterText(breakfast, '101.5');
    final update = find.widgetWithText(ElevatedButton, "Update today's intake");
    await _tap(tester, update);
    await _waitFor(
      tester,
      () => tester.widget<ElevatedButton>(update).onPressed != null,
    );
    expect(await stored(tester), [
      ...records.take(9),
      {...records.last, 'breakfast': 101.5, 'total': 606.25},
    ]);
  });

  testWidgets(
    'editing a missing historical Day 1 updates both neighboring summaries',
    (tester) async {
      final records = _recordsEndingToday(21, {
        1: 82.5,
        10: 99.9876,
        20: 98.7654,
        21: 79.5,
      });
      await open(tester, records);
      await _tap(tester, find.byTooltip('Cycle History'));
      await tester.pumpAndSettle();
      final first = find.byKey(const ValueKey('cycle-summary-synthetic-01'));
      final second = find.byKey(const ValueKey('cycle-summary-synthetic-11'));
      final edit = find.byKey(const ValueKey('cycle-weight-synthetic-11'));
      Finder inCard(Finder card, String text) =>
          find.descendant(of: card, matching: find.text(text));
      expect(inCard(first, 'Pending'), findsNWidgets(2)); // End and change.
      expect(inCard(first, '79.5 kg'), findsNothing); // No skipped boundary.
      expect(inCard(second, '--'), findsOneWidget);
      expect(inCard(second, '79.5 kg'), findsOneWidget);
      expect(inCard(second, 'Pending'), findsOneWidget);
      final dialog = find.byType(AlertDialog);
      Future<void> enterBoundary(String input, String displayed) async {
        await _tap(tester, edit);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(of: dialog, matching: find.byType(TextField)),
          input,
        );
        await _tap(
          tester,
          find.descendant(of: dialog, matching: find.text('Save')),
        );
        await _waitFor(
          tester,
          () =>
              dialog.evaluate().isEmpty &&
              inCard(first, displayed).evaluate().isNotEmpty,
        );
      }

      await enterBoundary('80.5', '80.5 kg');
      expect(inCard(first, '82.5 kg'), findsOneWidget);
      expect(inCard(first, '-2.0 kg'), findsOneWidget);
      expect(inCard(second, '80.5 kg'), findsOneWidget);
      expect(inCard(second, '79.5 kg'), findsOneWidget);
      expect(inCard(second, '-1.0 kg'), findsOneWidget);
      expect(inCard(second, 'Edit Day 1 weight'), findsOneWidget);
      await enterBoundary('81.125', '81.1 kg');
      expect(await stored(tester), [
        ...records.take(10),
        {...records[10], 'weight': 81.125},
        ...records.skip(11),
      ]);
    },
  );
}
