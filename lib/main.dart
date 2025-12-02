import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'services/theme_service.dart';

import 'core/route_transition.dart';
import 'screens/dashboard_screen.dart';
import 'screens/transactions_screen.dart';
import 'screens/budgets_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'core/routes.dart';
import 'theme/theme.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final themeService = ThemeService();
  await themeService.init();

  runApp(
    ChangeNotifierProvider.value(value: themeService, child: const MyApp()),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeService>(
      builder: (context, themeService, child) {
        return MaterialApp(
          title: 'Aplikasi Keuangan',
          theme: buildTheme(isDark: themeService.isDarkMode),
          // Use an AuthGate as the home so unauthenticated users see Login first.
          home: const AuthGate(),
          onGenerateRoute: (settings) {
            Widget page;
            switch (settings.name) {
              case AppRoutes.dashboard:
                page = const DashboardScreen();
                break;
              case AppRoutes.register:
                page = const RegisterScreen();
                break;
              case AppRoutes.transactions:
                page = const TransactionsScreen();
                break;
              case AppRoutes.budgets:
                page = const BudgetsScreen();
                break;
              case AppRoutes.reports:
                page = const ReportsScreen();
                break;
              case AppRoutes.settings:
                page = const SettingsScreen();
                break;
              default:
                page = const DashboardScreen();
            }
            return RouteTransition(page);
          },
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          // Not signed in -> show Login
          return const LoginScreen();
        }

        // Signed in -> show Dashboard
        return const DashboardScreen();
      },
    );
  }
}
