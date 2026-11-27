class CalorieRecord {
  final String id;
  final DateTime date;
  /// Original journal sort key, which may include an explicit UTC offset.
  final String? storedDate;
  final double breakfast;
  final double lunch;
  final double dinner;
  final double snack;
  final double total;
  final double? weight;

  CalorieRecord({
    required this.id,
    required this.date,
    this.storedDate,
    required this.breakfast,
    required this.lunch,
    required this.dinner,
    required this.snack,
    required this.total,
    this.weight,
  });
}
