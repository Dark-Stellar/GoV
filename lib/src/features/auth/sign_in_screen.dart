import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/auth_service.dart';

// Files that will call this widget:
// - lib/src/features/auth/auth_gate.dart (when user is not authenticated)

// No existing file serves the same purpose - this is the sign-in screen

// Data schemas it reads/writes:
// - Triggers AuthService.signInWithGoogle() / signInWithEmailAndPassword() / signUpWithEmailAndPassword()
//   which write to Supabase auth.users

class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.watch(authServiceProvider);
    final isLoading = ref.watch(signInLoadingProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 48),
              Icon(
                Icons.local_gas_station,
                size: 80,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                'GoV',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Track fuel, maintenance & expenses',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              // Email/Password sign-in / sign-up section
              const Text(
                'Or sign in with email',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                  hintText: 'you@example.com',
                ),
                keyboardType: TextInputType.emailAddress,
                onChanged: (value) => ref.read(emailControllerProvider.notifier).state = value,
              ),
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                  hintText: 'Enter your password',
                ),
                obscureText: true,
                onChanged: (value) => ref.read(passwordControllerProvider.notifier).state = value,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: isLoading ? null : () => _signInWithEmail(context, ref, authService),
                icon: const Icon(Icons.login),
                label: Text(isLoading ? 'Signing in...' : 'Sign in'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: isLoading ? null : () => context.go('/register'),
                icon: const Icon(Icons.person_add),
                label: const Text('Create account'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
              const SizedBox(height: 24),
              // Google button
              FilledButton.icon(
                onPressed: isLoading ? null : () => _signInWithGoogle(context, ref, authService),
                icon: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Image.asset(
                        'assets/images/google_logo.png',
                        height: 24,
                        width: 24,
                        errorBuilder: (_, __, ___) => const Icon(Icons.g_mobiledata, size: 24),
                      ),
                label: Text(isLoading ? 'Signing in...' : 'Continue with Google'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black87,
                  side: BorderSide(color: Colors.grey[300]!),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'By continuing, you agree to our Terms of Service and Privacy Policy',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Sign in with Google (existing flow).
  Future<void> _signInWithGoogle(BuildContext context, WidgetRef ref, AuthService authService) async {
    ref.read(signInLoadingProvider.notifier).state = true;
    try {
      await authService.signInWithGoogle();
    } catch (e) {
      if (context.mounted) {
        String message = 'Sign in failed: $e';
        if (e is AuthException && e.code == 'email_not_confirmed') {
          message = 'Please check your email to confirm your account before signing in.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } finally {
      ref.read(signInLoadingProvider.notifier).state = false;
    }
  }

  /// Sign in with email and password.
  Future<void> _signInWithEmail(BuildContext context, WidgetRef ref, AuthService authService) async {
    final email = ref.read(emailControllerProvider);
    final password = ref.read(passwordControllerProvider);
    if (email.isEmpty || password.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter both email and password')),
        );
      }
      return;
    }
    ref.read(signInLoadingProvider.notifier).state = true;
    try {
      final user = await authService.signInWithEmailAndPassword(email, password);
      if (user == null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign in failed: no user returned')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        String message = 'Sign in failed: $e';
        if (e is AuthException && e.code == 'email_not_confirmed') {
          message = 'Please check your email to confirm your account before signing in.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } finally {
      ref.read(signInLoadingProvider.notifier).state = false;
    }
  }
}

// Controllers for the email/password fields, kept as providers so they survive
// widget rebuilds without persisting state across sessions.
final emailControllerProvider = StateProvider<String>((ref) => '');
final passwordControllerProvider = StateProvider<String>((ref) => '');

final signInLoadingProvider = StateProvider<bool>((ref) => false);