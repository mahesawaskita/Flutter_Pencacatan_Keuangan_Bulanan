
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../layout/app_scaffold.dart';
import '../core/routes.dart';
import '../widgets/app_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const AppScaffold(
        currentRoute: AppRoutes.dashboard,
        body: Center(child: Text('Silakan login untuk melihat dashboard.')),
      );
    }

    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final nextMonth = DateTime(now.year, now.month + 1, 1);
    final txColl = FirebaseFirestore.instance
        .collection('users').doc(user.uid).collection('transactions');
    final budgetsColl = FirebaseFirestore.instance
        .collection('users').doc(user.uid).collection('budgets');

    // Stream transaksi bulan berjalan
    final monthStream = txColl
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
        .where('date', isLessThan: Timestamp.fromDate(nextMonth))
        .snapshots();

    // Stream 6 bulan terakhir
    final sixMonthsAgo = DateTime(now.year, now.month - 5, 1);
    final nextMonthAfterNow = DateTime(now.year, now.month + 1, 1);
    final sixMonthsStream = txColl
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(sixMonthsAgo))
        .where('date', isLessThan: Timestamp.fromDate(nextMonthAfterNow))
        .snapshots();

    // Stream budgets
    final budgetsStream = budgetsColl.snapshots();

    return AppScaffold(
      currentRoute: AppRoutes.dashboard,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Welcome!', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),

            // Overview: join month tx + budgets
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: monthStream,
              builder: (context, txSnap) {
                final txDocs = txSnap.data?.docs ?? [];
                double totalIncome = 0;
                double totalExpense = 0;
                final spentByCat = <String, double>{};

                for (final d in txDocs) {
                  final m = d.data();
                  final amt = (m['amount'] as num?)?.toDouble() ?? 0;
                  final type = (m['type'] ?? 'expense') as String;
                  if (type == 'income') {
                    totalIncome += amt;
                  } else {
                    totalExpense += amt;
                    final cat = (m['category'] ?? 'General') as String;
                    spentByCat[cat] = (spentByCat[cat] ?? 0) + amt;
                  }
                }
                final savings = totalIncome - totalExpense;

                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: budgetsStream,
                  builder: (context, budSnap) {
                    final budDocs = budSnap.data?.docs ?? [];
                    int overBudget = 0;
                    for (final b in budDocs) {
                      final m = b.data();
                      final cat = (m['category'] ?? 'General') as String;
                      final limit = ((m['limit'] ?? 0) as num).toDouble();
                      final spent = spentByCat[cat] ?? 0;
                      if (limit > 0 && spent > limit) overBudget++;
                    }

                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _StatCard(icon: Icons.attach_money_rounded, label: 'Total Income (bulan ini)', value: _idr(totalIncome), color: const Color(0xFFD7E3FC)),
                        _StatCard(icon: Icons.money_off_csred_rounded, label: 'Total Expense (bulan ini)', value: _idr(totalExpense), color: const Color(0xFFF7DCC8)),
                        _StatCard(icon: Icons.savings_outlined, label: 'Savings', value: _idr(savings), color: const Color(0xFFCDE7BE)),
                        _StatCard(icon: Icons.warning_amber_rounded, label: 'Over Budget', value: '$overBudget kategori', color: const Color(0xFFFFE3E0)),
                      ],
                    );
                  },
                );
              },
            ),

            const SizedBox(height: 16),

            // Spending Breakdown + Top Categories (bulan ini)
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: monthStream,
              builder: (context, snap) {
                final docs = snap.data?.docs ?? [];
                final byCat = <String, double>{};
                for (final d in docs) {
                  final m = d.data();
                  if ((m['type'] ?? 'expense') == 'expense') {
                    final cat = (m['category'] ?? 'General') as String;
                    final amt = (m['amount'] as num?)?.toDouble() ?? 0;
                    byCat[cat] = (byCat[cat] ?? 0) + amt;
                  }
                }
                return _Grid(
                  areas: [
                    _Area.span2(
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Spending Breakdown (This Month)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 12),
                            _SpendingPie(byCategory: byCat),
                          ],
                        ),
                      ),
                    ),
                    _Area(
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Top Categories by Spend', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 12),
                            _TopCategories(byCategory: byCat),
                          ],
                        ),
                      ),
                    ),
                  ],
                  columns: 3,
                );
              },
            ),

            const SizedBox(height: 16),

            // Income vs Expense (6 bulan)
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: sixMonthsStream,
              builder: (context, snap) {
                final docs = snap.data?.docs ?? [];
                final now = DateTime.now();
                final months = List.generate(6, (i) {
                  final dt = DateTime(now.year, now.month - 5 + i, 1);
                  return DateTime(dt.year, dt.month, 1);
                });
                final income = List<double>.filled(6, 0);
                final expense = List<double>.filled(6, 0);

                for (final d in docs) {
                  final m = d.data();
                  final amt = (m['amount'] as num?)?.toDouble() ?? 0;
                  final ts = (m['date'] as Timestamp?)?.toDate();
                  if (ts == null) continue;
                  final monthKey = DateTime(ts.year, ts.month, 1);
                  final idx = months.indexOf(monthKey);
                  if (idx == -1) continue;
                  if ((m['type'] ?? 'expense') == 'income') {
                    income[idx] += amt;
                  } else {
                    expense[idx] += amt;
                  }
                }

                return AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text('Income vs Expense', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                          Text('Last 6 months', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurface.withOpacity(.7))),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 220,
                        child: LineChart(
                          LineChartData(
                            gridData: FlGridData(show: true, horizontalInterval: 1),
                            titlesData: FlTitlesData(
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  interval: 1,
                                  getTitlesWidget: (v, meta) {
                                    final i = v.toInt();
                                    if (i < 0 || i >= months.length) return const SizedBox.shrink();
                                    const lbl = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
                                    final m = months[i];
                                    return Padding(padding: const EdgeInsets.only(top: 6), child: Text(lbl[m.month - 1]));
                                  },
                                ),
                              ),
                              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            ),
                            borderData: FlBorderData(show: false),
                            lineBarsData: [
                              LineChartBarData(
                                isCurved: true,
                                spots: List.generate(6, (i) => FlSpot(i.toDouble(), expense[i] / 1000000.0)),
                                barWidth: 3,
                                dotData: const FlDotData(show: false),
                              ),
                              LineChartBarData(
                                isCurved: true,
                                spots: List.generate(6, (i) => FlSpot(i.toDouble(), income[i] / 1000000.0)),
                                barWidth: 3,
                                dotData: const FlDotData(show: false),
                                color: Theme.of(context).colorScheme.tertiary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _legend(Theme.of(context).colorScheme.primary, 'Expense (Rp,)'),
                          const SizedBox(width: 16),
                          _legend(Theme.of(context).colorScheme.tertiary, 'Income (Rp)'),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  static String _idr(double v) {
    final s = v.toStringAsFixed(0);
    final chars = s.split('').reversed.toList();
    final out = <String>[];
    for (int i = 0; i < chars.length; i++) {
      out.add(chars[i]);
      if ((i + 1) % 3 == 0 && i + 1 < chars.length) out.add('.');
    }
    return 'Rp ${out.reversed.join()}';
  }

  Widget _legend(Color color, String label) {
    return Row(children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 6),
      Text(label),
    ]);
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _StatCard({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      child: SizedBox(
        width: 260,
        child: Row(
          children: [
            Container(width: 44, height: 44, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)), child: Icon(icon)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurface.withOpacity(.7))),
                const SizedBox(height: 4),
                Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  final List<_Area> areas;
  final int columns;
  const _Grid({required this.areas, required this.columns});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      final colWidth = (w - (columns - 1) * 12) / columns;
      final tiles = <Widget>[];
      var idx = 0;
      while (idx < areas.length) {
        final area = areas[idx];
        final span = area.span;
        tiles.add(SizedBox(width: colWidth * span + 12.0 * (span - 1), child: area.child));
        idx++;
      }
      return Wrap(spacing: 12, runSpacing: 12, children: tiles);
    });
  }
}

class _Area {
  final int span;
  final Widget child;
  const _Area(this.child, {this.span = 1});
  static _Area span2(Widget child) => _Area(child, span: 2);
}

class _SpendingPie extends StatelessWidget {
  final Map<String, double> byCategory;
  const _SpendingPie({required this.byCategory});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = byCategory.values.fold<double>(0, (p, c) => p + c);
    final sections = <PieChartSectionData>[];
    int idx = 0;
    byCategory.forEach((k, v) {
      final pct = total == 0 ? 0 : (v / total * 100);
      sections.add(PieChartSectionData(
        value: v,
        title: '${pct.toStringAsFixed(0)}%',
        radius: 50,
        color: idx == 0 ? null : scheme.primaryContainer,
      ));
      idx++;
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 180,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 40,
              sections: sections.isEmpty
                  ? [PieChartSectionData(value: 1, title: 'No data')]
                  : sections,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          children: byCategory.keys.map((k) => Padding(
            padding: const EdgeInsets.only(right: 12, top: 6),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: null, borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 6),
              Text(k),
            ]),
          )).toList(),
        ),
      ],
    );
  }
}

class _TopCategories extends StatelessWidget {
  final Map<String, double> byCategory;
  const _TopCategories({required this.byCategory});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final max = items.isEmpty ? 1 : items.first.value;

    return Column(
      children: items.take(10).map((e) {
        final ratio = e.value / max;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Stack(children: [
                  Container(height: 12, decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(8))),
                  FractionallySizedBox(widthFactor: ratio, child: Container(height: 12, decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(8)))),
                ]),
              ),
              const SizedBox(width: 12),
              SizedBox(width: 120, child: Text(e.key, overflow: TextOverflow.ellipsis)),
              SizedBox(width: 90, child: Text('Rp ${e.value.toStringAsFixed(0)}', textAlign: TextAlign.right)),
            ],
          ),
        );
      }).toList(),
    );
  }
}
