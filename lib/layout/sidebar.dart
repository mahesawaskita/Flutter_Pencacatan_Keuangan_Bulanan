// lib/layout/sidebar.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/routes.dart';
import '../core/route_transition.dart';
import '../main.dart';

class Sidebar extends StatelessWidget {
  final String currentRoute;
  const Sidebar({super.key, required this.currentRoute});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget item(IconData icon, String label, String route) {
      final selected = currentRoute == route;
      return Container(
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withOpacity(.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: ListTile(
          leading: Icon(
            icon,
            color: selected ? scheme.primary : scheme.onSurface.withOpacity(.7),
          ),
          title: Text(
            label,
            style: TextStyle(
              color: selected
                  ? scheme.primary
                  : scheme.onSurface.withOpacity(.8),
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          horizontalTitleGap: 8,
          dense: true,
          onTap: () {
            if (route != currentRoute) {
              Navigator.of(
                context,
              ).pushReplacementNamed(route, result: true, arguments: true);
            }
          },
        ),
      );
    }

    return Container(
      width: 260,
      height: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withOpacity(.5),
        border: Border(
          right: BorderSide(color: scheme.outlineVariant.withOpacity(.5)),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 24,
                backgroundImage: AssetImage('assets/icon.png'),
                backgroundColor: Colors.transparent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      FirebaseAuth.instance.currentUser?.displayName ?? 'User',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      FirebaseAuth.instance.currentUser?.email ?? '',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurface.withOpacity(.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          item(Icons.dashboard_outlined, 'Dashboard', AppRoutes.dashboard),
          const SizedBox(height: 8),
          item(
            Icons.receipt_long_outlined,
            'Transactions',
            AppRoutes.transactions,
          ),
          const SizedBox(height: 8),
          item(
            Icons.account_balance_wallet_outlined,
            'Budgets',
            AppRoutes.budgets,
          ),
          const SizedBox(height: 8),
          item(Icons.pie_chart_outline_rounded, 'Reports', AppRoutes.reports),
          const SizedBox(height: 8),
          item(Icons.settings_outlined, 'Settings', AppRoutes.settings),
          const Spacer(),
          InkWell(
            onTap: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  RouteTransition(const AuthGate()),
                  (route) => false,
                );
              }
            },
            child: Container(
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                leading: Icon(
                  Icons.logout,
                  color: scheme.onSurface.withOpacity(.7),
                ),
                title: Text(
                  'Logout',
                  style: TextStyle(
                    color: scheme.onSurface.withOpacity(.8),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                horizontalTitleGap: 8,
                dense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
