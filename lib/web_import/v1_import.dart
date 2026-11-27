import 'dart:convert';

/// A validated Stage 2 export. Rows retain the original SQLite field names.
class V1ImportData {
  final List<Map<String, Object?>> transactions;
  final List<Map<String, Object?>> calorieRecords;

  const V1ImportData({
    required this.transactions,
    required this.calorieRecords,
  });

  static const maxBytes = 16 * 1024 * 1024;

  factory V1ImportData.parse(String text) {
    if (text.length > maxBytes) {
      throw const FormatException('Choose a Logit JSON file under 16 MiB.');
    }
    _checkObjectKeys(text);
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      throw const FormatException('The file contains invalid JSON.');
    }
    final doc = _object(decoded, {
      'format',
      'formatVersion',
      'sourceDatabaseVersion',
      'tables',
    }, 'file');
    if (doc['format'] != 'logit-pwa-import' ||
        doc['formatVersion'] != 1 ||
        doc['sourceDatabaseVersion'] != 3) {
      throw const FormatException(
        'Choose a Logit v1 import from database version 3.',
      );
    }
    final tables = _object(doc['tables'], {
      'transactions',
      'calorie_records',
    }, 'tables');
    return V1ImportData(
      transactions: _rows(
        tables['transactions'],
        'Finance',
        textFields: {'id', 'title', 'category', 'date'},
        numbers: {'amount'},
      ),
      calorieRecords: _rows(
        tables['calorie_records'],
        'Calories',
        textFields: {'id', 'date'},
        numbers: {'breakfast', 'lunch', 'dinner', 'snack', 'total', 'weight'},
      ),
    );
  }
}

Map<String, Object?> _object(Object? value, Set<String> keys, String where) {
  if (value is! Map<String, dynamic> ||
      value.length != keys.length ||
      !keys.every(value.containsKey)) {
    throw FormatException('Unexpected or missing fields in $where.');
  }
  return value;
}

List<Map<String, Object?>> _rows(
  Object? value,
  String name, {
  required Set<String> textFields,
  required Set<String> numbers,
}) {
  if (value is! List) throw FormatException('$name must be a list of records.');
  final keys = {...textFields, ...numbers};
  final ids = <String>{};
  final rows = <Map<String, Object?>>[];
  for (var i = 0; i < value.length; i++) {
    final where = '$name record ${i + 1}';
    final row = _object(value[i], keys, where);
    for (final key in textFields) {
      if (row[key] is! String) {
        throw FormatException('$where has invalid $key.');
      }
    }
    final id = row['id'] as String;
    if (id.isEmpty || !ids.add(id)) {
      throw FormatException('$where has an empty or repeated ID.');
    }
    if (!_validDate(row['date'] as String)) {
      throw FormatException('$where has an invalid date.');
    }
    for (final key in numbers) {
      final n = row[key];
      if (key == 'weight' && n == null) continue;
      if (n is! num || !n.isFinite) {
        throw FormatException('$where has invalid $key.');
      }
    }
    rows.add(Map.unmodifiable(row));
  }
  return List.unmodifiable(rows);
}

// DateTime.parse accepts calendar overflows. Reject those before the calendar
// UI normalizes them to another day. Keep the original text in the stored row.
final _isoDate = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::(\d{2})(?:\.\d+)?)?(?:[Zz]|[+-](\d{2}):?(\d{2}))?)?$',
);
bool _validDate(String value) {
  final m = _isoDate.firstMatch(value);
  if (m == null || DateTime.tryParse(value) == null) return false;
  int part(int i) => int.parse(m[i] ?? '0');
  final date = DateTime.utc(part(1), part(2), part(3));
  return date.month == part(2) &&
      date.day == part(3) &&
      part(4) < 24 &&
      part(5) < 60 &&
      part(6) < 60 &&
      part(7) < 24 &&
      part(8) < 60;
}

// jsonDecode discards earlier values for repeated object keys. Scan the
// member names first, decoding escaped spellings such as "i\u0064" as "id".
void _checkObjectKeys(String text) {
  final containers = <Set<String>?>[];
  const malformed = FormatException('The file contains invalid JSON.');
  var i = 0;
  while (i < text.length) {
    final start = i;
    final char = text.codeUnitAt(i++);
    if (char == 123 || char == 91) {
      // The deepest valid object is a row inside a table array.
      if (containers.length == 4) throw malformed;
      containers.add(char == 123 ? <String>{} : null);
    } else if (char == 125 || char == 93) {
      if (containers.isEmpty ||
          (containers.removeLast() == null) != (char == 93)) {
        throw malformed;
      }
    } else if (char == 34) {
      while (i < text.length && text.codeUnitAt(i) != 34) {
        if (text.codeUnitAt(i) == 92) i++;
        i++;
      }
      if (i >= text.length) throw malformed;
      final end = ++i;
      while (i < text.length && text.codeUnitAt(i) <= 32) {
        i++;
      }
      if (i < text.length && text.codeUnitAt(i) == 58) {
        if (containers.isEmpty || containers.last == null) throw malformed;
        final String key;
        try {
          key = jsonDecode(text.substring(start, end)) as String;
        } on FormatException {
          throw malformed;
        }
        if (!containers.last!.add(key)) {
          throw const FormatException(
            'The file contains a repeated JSON field.',
          );
        }
      }
    }
  }
  if (containers.isNotEmpty) throw malformed;
}
