import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/auth_service.dart';
import '../../core/providers/database_provider.dart';
import '../onboarding/onboarding_screen.dart';
import '../dashboard/dashboard_screen.dart';
import 'sign_in_screen.dart';

// Files that will call this widget:
// - lib/main.dart (as the initial route/home)

// No existing file serves the same purpose - this is the auth gate routing logic

// Data schemas it reads/writes:
// - Auth state from authStateProvider (User?)
// - Settings table: onboarding_complete key

// User's verbatim instruction: "@C:\Users\kfaha\Downloads\gov_development_phase_prd.md based on this build the app"

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (user) {
        if (user != null) {
          return const _AuthenticatedChild();
        }
        return const SignInScreen();
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stack) => Scaffold(
        body: Center(child: Text('Auth error: $error')),
      ),
    );
  }
}

class _AuthenticatedChild extends ConsumerWidget {
  const _AuthenticatedChild();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboardingComplete = ref.watch(settingsProvider('onboarding_complete'));

    return onboardingComplete.when(
      data: (value) {
        if (value == 'true') {
          return const DashboardScreen();
        }
        return const OnboardingScreen();
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => const OnboardingScreen(),
    );
  }
}