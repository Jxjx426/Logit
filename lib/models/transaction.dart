enum ExpenseCategory {
  FOOD,
  TRANSPORT,
  SHOPPING,
  OTHERS,
}

class Transaction {
  final String id;
  final String title;
  final ExpenseCategory category;
  final double amount;
  final DateTime date;

  Transaction({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.date,
  });
}