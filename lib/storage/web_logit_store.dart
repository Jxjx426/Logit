import '../models/calorie_record.dart';
import '../models/transaction.dart';
import 'indexeddb_store.dart';

typedef LogitStore = WebLogitStore;

class WebLogitStore {
  WebLogitStore.forStore(this._store);
  static final instance = WebLogitStore.forStore(IndexedDbStore.instance);
  final IndexedDbStore _store;

  Future<List<Transaction>> getAllTransactions() async {
    final rows = await _store.getAllTransactions();
    rows.sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
    return rows
        .map(
          (row) => Transaction(
            id: row['id'] as String,
            title: row['title'] as String,
            category: _category(row['category'] as String),
            amount: (row['amount'] as num).toDouble(),
            date: DateTime.parse(row['date'] as String),
          ),
        )
        .toList();
  }

  static ExpenseCategory _category(String name) =>
      ExpenseCategory.values.firstWhere(
        (category) => category.name == name,
        orElse: () => ExpenseCategory.OTHERS,
      );

  static StoredRow _financeRow(Transaction transaction) => {
    'id': transaction.id,
    'title': transaction.title,
    'category': transaction.category.name,
    'amount': transaction.amount,
    'date': transaction.date.toIso8601String(),
  };

  Future<void> insertTransaction(Transaction transaction) =>
      _store.insertTransaction(_financeRow(transaction));

  Future<void> updateTransaction(Transaction transaction) =>
      _store.updateTransaction(
        _financeRow(transaction),
        onEdit: (previous, next) {
          _keepSameDay(previous, next);
          final rawCategory = previous['category'] as String;
          if (_category(rawCategory) == transaction.category) {
            next['category'] = rawCategory;
          }
        },
      );

  Future<void> deleteTransaction(String id) => _store.deleteTransaction(id);

  Future<List<CalorieRecord>> getAllCalorieRecords() async {
    final rows = await _store.getAllCalorieRecords();
    return rows
        .map(
          (row) => CalorieRecord(
            id: row['id'] as String,
            date: DateTime.parse(row['date'] as String),
            storedDate: row['date'] as String,
            breakfast: (row['breakfast'] as num).toDouble(),
            lunch: (row['lunch'] as num).toDouble(),
            dinner: (row['dinner'] as num).toDouble(),
            snack: (row['snack'] as num).toDouble(),
            total: (row['total'] as num).toDouble(),
            weight: (row['weight'] as num?)?.toDouble(),
          ),
        )
        .toList();
  }

  static StoredRow _calorieRow(CalorieRecord record) => {
    'id': record.id,
    'date': record.date.toIso8601String(),
    'breakfast': record.breakfast,
    'lunch': record.lunch,
    'dinner': record.dinner,
    'snack': record.snack,
    'total': record.total,
    'weight': record.weight,
  };

  Future<void> insertCalorieRecord(CalorieRecord record) =>
      _store.insertDailyCalorieRecord(_calorieRow(record));
  Future<void> updateCycleStartWeight(
    String recordId,
    double weight, {
    required double? expectedWeight,
  }) => _store.updateCycleStartWeight(
    recordId,
    weight,
    expectedWeight: expectedWeight,
  );
  Future<void> insertCycleStartWeight(CalorieRecord newRecord) async {
    if (newRecord.weight == null) {
      throw ArgumentError('A starting weight is required.');
    }
    await insertCalorieRecord(newRecord);
  }

  Future<void> updateCalorieIntake(CalorieRecord record) =>
      _store.updateCalorieIntake(_calorieRow(record));
  Future<void> updateCalorieRecord(CalorieRecord record) =>
      updateCalorieIntake(record);
  Future<void> deleteCalorieRecord(String id) => _store.deleteCalorieRecord(id);

  // The day editors send midnight or "now" on every save, even when the
  // displayed date was unchanged. Keep the imported timestamp in that case.
  static void _keepSameDay(StoredRow previous, StoredRow next) {
    final old = DateTime.parse(previous['date'] as String);
    final date = DateTime.parse(next['date'] as String);
    if (old.year == date.year &&
        old.month == date.month &&
        old.day == date.day) {
      next['date'] = previous['date'];
    }
  }
}
