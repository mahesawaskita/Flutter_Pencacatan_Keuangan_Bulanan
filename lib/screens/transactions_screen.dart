// lib/screens/transactions_screen.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../layout/app_scaffold.dart';
import '../core/routes.dart';
import '../widgets/app_card.dart';
import '../widgets/transaction_card.dart';
import '../models/transaction_model.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const AppScaffold(
        currentRoute: AppRoutes.transactions,
        body: Center(child: Text('Silakan login untuk mengelola transaksi.')),
      );
    }

    final coll = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('transactions');

    return AppScaffold(
      currentRoute: AppRoutes.transactions,
      body: ListView(
        children: [
          Text(
            'Transactions',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),

          AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search by title/category',
                          border: const OutlineInputBorder(),
                          isDense: true,
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: (_search.text.isEmpty)
                              ? null
                              : IconButton(
                                  tooltip: 'Clear',
                                  onPressed: () {
                                    _search.clear();
                                    setState(() {});
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: () async {
                        await showDialog(
                          context: context,
                          builder: (_) => _TxDialog(coll: coll),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Add Transaction'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: coll.orderBy('date', descending: true).snapshots(),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    final docs = snap.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Belum ada transaksi.'),
                      );
                    }

                    // --- FILTER BERDASARKAN PENCARIAN ---
                    final q = _search.text.trim().toLowerCase();
                    final filteredDocs = (q.isEmpty)
                        ? docs
                        : docs.where((d) {
                            final m = d.data();
                            final title = (m['title'] ?? '')
                                .toString()
                                .toLowerCase();
                            final category = (m['category'] ?? '')
                                .toString()
                                .toLowerCase();
                            return title.contains(q) || category.contains(q);
                          }).toList();
                    // ------------------------------------

                    if (filteredDocs.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Tidak ada hasil yang cocok.'),
                      );
                    }

                    return Column(
                      children: filteredDocs.map((d) {
                        final m = d.data();
                        final tx = TransactionModel(
                          id: d.id,
                          title: (m['title'] ?? '') as String,
                          category: (m['category'] ?? '') as String,
                          date: (m['date'] as Timestamp).toDate(),
                          amount: (m['amount'] as num).toDouble(),
                          type: (m['type'] == 'income')
                              ? TxType.income
                              : TxType.expense,
                        );
                        return Dismissible(
                          key: ValueKey(d.id),
                          background: Container(
                            color: Colors.red,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 16),
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                            ),
                          ),
                          secondaryBackground: Container(
                            color: Colors.red,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (_) => coll.doc(d.id).delete(),
                          child: ListTile(
                            title: TransactionTile(tx: tx),
                            onTap: () async {
                              await showDialog(
                                context: context,
                                builder: (_) => _TxDialog(
                                  coll: coll,
                                  docId: d.id,
                                  initial: m,
                                ),
                              );
                            },
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TxDialog extends StatefulWidget {
  final CollectionReference<Map<String, dynamic>> coll;
  final String? docId;
  final Map<String, dynamic>? initial;
  const _TxDialog({required this.coll, this.docId, this.initial});

  @override
  State<_TxDialog> createState() => _TxDialogState();
}

class _TxDialogState extends State<_TxDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _title, _category, _amount;
  TxType type = TxType.expense;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(
      text: (widget.initial?['title'] ?? '') as String,
    );
    _category = TextEditingController(
      text: (widget.initial?['category'] ?? 'General') as String,
    );
    _amount = TextEditingController(
      text: widget.initial?['amount']?.toString() ?? '',
    );
    if ((widget.initial?['type'] ?? 'expense') == 'income') {
      type = TxType.income;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _category.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.docId != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Transaction' : 'Add Transaction'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _category,
                decoration: const InputDecoration(labelText: 'Category'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount'),
                validator: (v) => (double.tryParse(v ?? '') == null)
                    ? 'Angka tidak valid'
                    : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<TxType>(
                decoration: const InputDecoration(labelText: 'Type'),
                initialValue: type,
                items: const [
                  DropdownMenuItem(
                    value: TxType.expense,
                    child: Text('Expense'),
                  ),
                  DropdownMenuItem(value: TxType.income, child: Text('Income')),
                ],
                onChanged: (v) => setState(() => type = v ?? TxType.expense),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final data = {
              'title': _title.text.trim(),
              'category': _category.text.trim().isEmpty
                  ? 'General'
                  : _category.text.trim(),
              'amount': double.parse(_amount.text.trim()),
              'type': type == TxType.income ? 'income' : 'expense',
              'date': widget.initial?['date'] ?? Timestamp.now(),
            };
            if (isEdit) {
              await widget.coll.doc(widget.docId!).update(data);
            } else {
              await widget.coll.add(data);
            }
            if (mounted) Navigator.pop(context);
          },
          child: Text(isEdit ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}
