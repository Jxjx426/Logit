import 'package:flutter_test/flutter_test.dart';
import 'package:logit/models/calorie_cycle.dart';
import 'package:logit/models/calorie_record.dart';

List<CalorieRecord> journal(int count, Map<int, double> weights) =>
    List.generate(
      count,
      (i) => CalorieRecord(
        id: 'entry-${100 - i}',
        // Duplicate days and calendar gaps still count as separate records.
        date: DateTime.utc(2025, 1, 1 + (i ~/ 2) * 3),
        breakfast: 1.25,
        lunch: 0,
        dinner: 0,
        snack: 0,
        total: 2.75,
        weight: weights[i + 1],
      ),
    );

void main() {
  test(
    'empty, incomplete, tenth and eleventh records use the existing groups',
    () {
      expect(CalorieCycle.fromOrderedRecords([]), isEmpty);
      for (final count in [1, 9, 10, 11, 19, 20, 21]) {
        final rows = journal(count, {});
        final cycles = CalorieCycle.fromOrderedRecords(rows);
        expect(
          cycles.map((c) => c.number),
          List.generate((count + 9) ~/ 10, (i) => i + 1),
        );
        expect(cycles.expand((c) => c.records), orderedEquals(rows));
        expect(cycles.last.isComplete, count % 10 == 0);
        expect(cycles.last.endWeight, isNull);
        expect(cycles.last.weightChange, isNull);
      }
    },
  );

  test('only consecutive Day 1 measurements determine signed change', () {
    final rows = journal(31, {
      1: 72.25,
      10: 90,
      11: 70.125,
      20: 80,
      21: 71.5,
      31: 71.5,
    });
    final cycles = CalorieCycle.fromOrderedRecords(rows);
    expect(cycles.map((c) => c.startWeight), [72.25, 70.125, 71.5, 71.5]);
    expect(cycles.map((c) => c.endWeight), [70.125, 71.5, 71.5, null]);
    expect(cycles.map((c) => c.weightChange), [-2.125, 1.375, 0, null]);
    expect(rows[9].weight, 90);
    expect(rows[19].weight, 80);
  });

  test(
    'a missing Day 1 blocks its adjacent changes even with other weigh-ins',
    () {
      final cycles = CalorieCycle.fromOrderedRecords(
        journal(21, {1: 80, 10: 75, 12: 72, 20: 71, 21: 70}),
      );
      expect(cycles.map((c) => c.startWeight), [80, null, 70]);
      expect(cycles.map((c) => c.endWeight), [null, 70, null]);
      expect(cycles.map((c) => c.weightChange), [null, null, null]);
    },
  );

  test('correcting a Day 1 recalculates both adjacent summaries', () {
    final weights = {1: 80.0, 10: 75.0, 11: 76.0, 21: 71.0};
    final before = CalorieCycle.fromOrderedRecords(journal(21, weights));
    final after = CalorieCycle.fromOrderedRecords(
      journal(21, {...weights, 11: 74.25}),
    );
    expect(before.map((c) => c.weightChange), [-4, -5, null]);
    expect(after.map((c) => c.weightChange), [-5.75, -3.25, null]);
    expect(after.first.endWeight, after[1].startWeight);
    expect(after.first.records.last.weight, 75);
  });
}
