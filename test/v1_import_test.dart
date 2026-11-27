import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:logit/web_import/v1_import.dart';

Map<String, Object?> finance() => {
  'id': '001',
  'title': 'Synthetic café 🍋',
  'category': 'LEGACY',
  'amount': 0.12345678901234568,
  'date': '2024-02-29T22:12:13.123456+08:00',
};
Map<String, Object?> calories() => {
  'id': '001',
  'date': '2024-02-29T00:00:00.000',
  'breakfast': 12.5,
  'lunch': 20.0,
  'dinner': 30.0,
  'snack': 4.0,
  'total': 67.125,
  'weight': null,
};
String envelope(List<Object?> tx, List<Object?> cal) => jsonEncode({
  'format': 'logit-pwa-import',
  'formatVersion': 1,
  'sourceDatabaseVersion': 3,
  'tables': {'transactions': tx, 'calorie_records': cal},
});

void main() {
  test(
    'preserves exact strings, stored totals, precision, nulls and shared dates',
    () {
      final a = finance(), b = calories();
      final second = {...b, 'id': '002'};
      final data = V1ImportData.parse(envelope([a], [b, second]));
      expect(data.transactions, [a]);
      expect(data.calorieRecords, [b, second]);
      expect(V1ImportData.parse(envelope([], [])).transactions, isEmpty);
    },
  );

  test('rejects any unsupported field, type, version or duplicate ID', () {
    final a = finance(), b = calories();
    final good = envelope([a], [b]);
    final missing = {...b}..remove('weight');
    for (final bad in [
      good.replaceFirst('logit-pwa-import', 'other'),
      good.replaceFirst('"formatVersion":1', '"formatVersion":2'),
      good.replaceFirst(
        '"sourceDatabaseVersion":3',
        '"sourceDatabaseVersion":4',
      ),
      good.replaceFirst('"transactions":', '"run_logs":[],"transactions":'),
      envelope([a, a], []),
      envelope([], [b, b]),
      envelope([
        {...a, 'id': 1},
      ], []),
      envelope([
        {...a, 'id': ''},
      ], []),
      envelope([
        {...a, 'date': '2024-02-30T00:00:00'},
      ], []),
      envelope([
        {...a, 'amount': '12.55'},
      ], []),
      envelope([], [missing]),
      envelope([], [
        {...b, 'weight': true},
      ]),
      envelope([], [
        {...b, 'extra': true},
      ]),
      good.replaceFirst('0.12345678901234568', '1e9999'),
      good.substring(1),
    ]) {
      expect(() => V1ImportData.parse(bad), throwsFormatException);
    }
  });

  test('rejects duplicate JSON members including equivalent escaped names', () {
    final good = envelope([finance()], [calories()]);
    for (final invalid in [
      good.replaceFirst(
        '"formatVersion":',
        '"formatVersion":3,"formatVersion":',
      ),
      good.replaceFirst('"id":', r'"i\u0064":"second","id":'),
      good.replaceFirst(
        '"calorie_records":',
        '"calorie_records":[],"calorie_records":',
      ),
    ]) {
      expect(() => V1ImportData.parse(invalid), throwsFormatException);
    }
    final tricky = {
      ...finance(),
      'title': 'Quote " and brackets [{:}] with a slash \\',
    };
    expect(
      V1ImportData.parse(envelope([tricky], [])).transactions.single,
      tricky,
    );
  });
}
