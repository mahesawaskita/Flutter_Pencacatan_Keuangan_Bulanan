
// lib/models/transaction_model.dart

enum TxType { income, expense }

class TransactionModel {
  final String id;
  final String title;
  final String category;
  final DateTime date;
  final double amount;
  final TxType type;

  const TransactionModel({
    required this.id,
    required this.title,
    required this.category,
    required this.date,
    required this.amount,
    required this.type,
  });
}

/// Dummy seed to demonstrate UI
List<TransactionModel> seedTransactions() {
  final now = DateTime.now();
  return [
    TransactionModel(id: 't1', title: 'Gaji', category: 'Income', date: now.subtract(const Duration(days: 2)), amount: 7500000, type: TxType.income),
    TransactionModel(id: 't2', title: 'Belanja Bulanan', category: 'Groceries', date: now.subtract(const Duration(days: 1)), amount: 1200000, type: TxType.expense),
    TransactionModel(id: 't3', title: 'Ngopi', category: 'Food & Drinks', date: now.subtract(const Duration(days: 1)), amount: 38000, type: TxType.expense),
    TransactionModel(id: 't4', title: 'Transport', category: 'Transport', date: now.subtract(const Duration(days: 3)), amount: 60000, type: TxType.expense),
    TransactionModel(id: 't5', title: 'Freelance', category: 'Income', date: now.subtract(const Duration(days: 5)), amount: 1500000, type: TxType.income),
  ];
}
