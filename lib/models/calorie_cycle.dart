import 'dart:math' as math;

import 'calorie_record.dart';

/// A read-only view of consecutive entries in the journal's existing order.
class CalorieCycle {
  static const length = 10;

  final int number;
  final List<CalorieRecord> records;
  final CalorieRecord? _nextFirstRecord;

  CalorieCycle._(this.number, this.records, this._nextFirstRecord);

  CalorieRecord get firstRecord => records.first;
  bool get isComplete => records.length == length;
  double? get startWeight => firstRecord.weight;
  double? get endWeight => _nextFirstRecord?.weight;

  double? get weightChange {
    final start = startWeight;
    final end = endWeight;
    return start == null || end == null ? null : end - start;
  }

  static List<CalorieCycle> fromOrderedRecords(List<CalorieRecord> ordered) {
    final cycles = <CalorieCycle>[];
    for (var start = 0; start < ordered.length; start += length) {
      final next = start + length;
      cycles.add(
        CalorieCycle._(
          cycles.length + 1,
          List.unmodifiable(
            ordered.getRange(start, math.min(next, ordered.length)),
          ),
          next < ordered.length ? ordered[next] : null,
        ),
      );
    }
    return cycles;
  }
}
