import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'src/core/services/auth_service.dart';
import 'src/features/auth/auth_gate.dart';
import 'src/features/auth/register_screen.dart';
import 'src/features/auth/sign_in_screen.dart';
import 'src/features/onboarding/onboarding_screen.dart';
import 'src/features/dashboard/dashboard_screen.dart';
import 'src/features/expense/add_expense_screen.dart' show AddExpenseScreen;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Object? initError;
  try {
    await AuthService().initializeSupabase();
  } catch (e) {
    initError = e;
  }

  runApp(ProviderScope(child: MyApp(initError: initError)));
}

final _router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const AuthGate(),
    ),
    GoRoute(
      path: '/signin',
      builder: (context, state) => const SignInScreen(),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const DashboardScreen(),
    ),
    GoRoute(
      path: '/expense/add',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        return AddExpenseScreen(
          selectedVehicle: extra?['vehicle'],
        );
      },
    ),
  ],
);

class MyApp extends StatelessWidget {
  final Object? initError;
  const MyApp({super.key, this.initError});

  @override
  Widget build(BuildContext context) {
    if (initError != null) {
      return MaterialApp(
        title: 'GoV - Configuration Required',
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.warning_amber_rounded, size: 64, color: Colors.orange),
                    const SizedBox(height: 16),
                    const Text(
                      'Configuration Required',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      initError.toString(),
                      style: const TextStyle(fontSize: 14, color: Colors.redAccent),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'How to get and set your Supabase API Keys:\n\n'
                      '1. Go to https://supabase.com and create a free project.\n'
                      '2. Open Project Settings -> API.\n'
                      '3. Copy your Project URL and anon/public Key.\n'
                      '4. Open lib/src/core/config/app_config.dart and paste them into:\n'
                      '   - supabaseUrl\n'
                      '   - supabaseAnonKey\n\n'
                      'Note: Maps (OpenStreetMap), Weather (Open-Meteo), and AI OCR (Google ML Kit) require NO API keys.',
                      style: TextStyle(fontSize: 14, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return MaterialApp.router(
      title: 'GoV',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      routerConfig: _router,
    );
  }
}