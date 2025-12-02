
// lib/widgets/transaction_card.dart
import 'package:flutter/material.dart';
import '../models/transaction_model.dart';

class TransactionTile extends StatelessWidget {
  final TransactionModel tx;
  const TransactionTile({super.key, required this.tx});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isIncome = tx.type == TxType.income;
    return ListTile(
      dense: true,
      leading: CircleAvatar(
        backgroundColor: isIncome ? Colors.green.withOpacity(.15) : Colors.red.withOpacity(.15),
        child: Icon(isIncome ? Icons.south_west : Icons.north_east, color: isIncome ? Colors.green : Colors.red, size: 18),
      ),
      title: Text(tx.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text('${tx.category} • ${_dateLabel(tx.date)}'),
      trailing: Text(
        (isIncome ? '+ ' : '- ') + _format(tx.amount),
        style: TextStyle(
          color: isIncome ? Colors.green : Colors.red,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  String _format(double v) {
    // Simple formatter; you can replace with intl NumberFormat.currency(locale: 'id')
    return 'Rp ${v.toStringAsFixed(0)}';
  }

  String _dateLabel(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }
}
