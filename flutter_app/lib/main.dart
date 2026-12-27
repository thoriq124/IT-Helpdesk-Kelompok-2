import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/app_theme.dart';
import 'providers/app_provider.dart';
import 'screens/admin_shell.dart';
import 'screens/karyawan_shell.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/teknisi_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ItHelpdeskApp());
}

class ItHelpdeskApp extends StatelessWidget {
  const ItHelpdeskApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppProvider()..initialize(),
      child: MaterialApp(
        title: 'IT Helpdesk',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const _RootRouter(),
      ),
    );
  }
}

class _RootRouter extends StatefulWidget {
  const _RootRouter();

  @override
  State<_RootRouter> createState() => _RootRouterState();
}

class _RootRouterState extends State<_RootRouter> {
  bool _splashFinished = false;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();

    if (!_splashFinished || !app.initialized) {
      return SplashScreen(
        onFinished: () {
          if (mounted) setState(() => _splashFinished = true);
        },
      );
    }

    if (!app.hasSeenOnboarding) {
      return OnboardingScreen(
        onComplete: () => app.completeOnboarding(),
      );
    }

    final user = app.currentUser;
    if (user == null) {
      return const LoginScreen();
    }

    switch (user.role) {
      case 'teknisi':
        return const TeknisiShell();
      case 'admin':
        return const AdminShell();
      default:
        return const KaryawanShell();
    }
  }
}
