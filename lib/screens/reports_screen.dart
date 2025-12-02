
// lib/screens/reports_screen.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

import '../layout/app_scaffold.dart';
import '../core/routes.dart';
import '../widgets/app_card.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const AppScaffold(
        currentRoute: AppRoutes.reports,
        body: Center(child: Text('Silakan login untuk melihat laporan.')),
      );
    }

    final txColl = FirebaseFirestore.instance
        .collection('users').doc(user.uid).collection('transactions');

    final now = DateTime.now();

    return AppScaffold(
      currentRoute: AppRoutes.reports,
      body: ListView(
        children: [
          Text('Reports', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: txColl
              .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(DateTime(now.year, 1, 1)))
              .where('date', isLessThan: Timestamp.fromDate(DateTime(now.year + 1, 1, 1)))
              .snapshots(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final docs = snap.data?.docs ?? [];
              final income = List<double>.filled(12, 0);
              final expense = List<double>.filled(12, 0);

              for (final d in docs) {
                final m = d.data();
                final ts = (m['date'] as Timestamp).toDate();
                final idx = ts.month - 1;
                final amt = (m['amount'] as num).toDouble();
                if ((m['type'] ?? 'expense') == 'income') {
                  income[idx] += amt;
                } else {
                  expense[idx] += amt;
                }
              }

              return AppCard(
                child: SizedBox(
                  height: 300,
                  child: BarChart(
                    BarChartData(
                      titlesData: FlTitlesData(
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true, interval: 1,
                            getTitlesWidget: (v, meta) {
                              final i = v.toInt();
                              const lbl = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
                              if (i < 0 || i > 11) return const SizedBox.shrink();
                              return Transform.rotate(angle: -0.6, child: Text(lbl[i], style: const TextStyle(fontSize: 11)));
                            },
                            reservedSize: 34,
                          ),
                        ),
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: List.generate(12, (i) => BarChartGroupData(
                        x: i,
                        barsSpace: 4,
                        barRods: [
                          BarChartRodData(toY: expense[i] / 1000000.0, width: 10),
                          BarChartRodData(toY: income[i] / 1000000.0, width: 10),
                        ],
                      )),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
