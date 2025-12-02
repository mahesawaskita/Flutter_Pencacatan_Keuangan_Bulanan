
// lib/screens/budgets_screen.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../layout/app_scaffold.dart';
import '../core/routes.dart';
import '../widgets/app_card.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const AppScaffold(
        currentRoute: AppRoutes.budgets,
        body: Center(child: Text('Silakan login untuk mengelola budgets.')),
      );
    }

    final coll = FirebaseFirestore.instance
        .collection('users').doc(user.uid).collection('budgets');

    return AppScaffold(
      currentRoute: AppRoutes.budgets,
      body: ListView(
        children: [
          Text('Budgets', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),

          Row(
            children: [
              FilledButton.icon(
                onPressed: () async => await showDialog(context: context, builder: (_) => _BudgetDialog(coll: coll)),
                icon: const Icon(Icons.add),
                label: const Text('Add Budget'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: coll.orderBy('category').snapshots(),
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
                  child: Text('Belum ada budget.'),
                );
              }

              return Wrap(
                spacing: 12, runSpacing: 12,
                children: docs.map((d) {
                  final m = d.data();
                  final category = (m['category'] ?? 'General') as String;
                  final limit = ((m['limit'] ?? 0) as num).toDouble();

                  return SizedBox(
                    width: 320,
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(category, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                              IconButton(icon: const Icon(Icons.edit), onPressed: () async {
                                await showDialog(context: context, builder: (_) => _BudgetDialog(coll: coll, docId: d.id, initial: m));
                              }),
                              IconButton(icon: const Icon(Icons.delete), onPressed: () async {
                                await coll.doc(d.id).delete();
                              }),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text('Limit: Rp ${limit.toStringAsFixed(0)}'),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BudgetDialog extends StatefulWidget {
  final CollectionReference<Map<String, dynamic>> coll;
  final String? docId;
  final Map<String, dynamic>? initial;
  const _BudgetDialog({required this.coll, this.docId, this.initial});

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _category;
  late TextEditingController _limit;

  @override
  void initState() {
    super.initState();
    _category = TextEditingController(text: (widget.initial?['category'] ?? 'General') as String);
    _limit = TextEditingController(text: widget.initial?['limit']?.toString() ?? '');
  }

  @override
  void dispose() {
    _category.dispose(); _limit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.docId != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Budget' : 'Add Budget'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(controller: _category, decoration: const InputDecoration(labelText: 'Category'), validator: (v)=> (v==null || v.trim().isEmpty)?'Wajib diisi':null),
              const SizedBox(height: 8),
              TextFormField(controller: _limit, decoration: const InputDecoration(labelText: 'Limit (Rp)'), keyboardType: TextInputType.number, validator: (v)=> (double.tryParse(v ?? '')==null)?'Angka tidak valid':null),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: ()=> Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final data = {
              'category': _category.text.trim(),
              'limit': double.parse(_limit.text.trim()),
              'updatedAt': FieldValue.serverTimestamp(),
            };
            if (isEdit) {
              await widget.coll.doc(widget.docId!).set(data);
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
