
// lib/layout/app_scaffold.dart
import 'package:flutter/material.dart';
import 'sidebar.dart';
import 'topbar.dart';

class AppScaffold extends StatelessWidget {
  final String currentRoute;
  final Widget body;

  const AppScaffold({super.key, required this.currentRoute, required this.body});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: Row(
        children: [
          Sidebar(currentRoute: currentRoute),
          Expanded(
            child: Column(
              children: [
                const TopBar(),
                Expanded(child: Padding(padding: const EdgeInsets.all(16), child: body)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
