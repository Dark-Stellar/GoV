// Files that will call this widget:
// - lib/src/features/auth/sign_in_screen.dart (navigation link)
// No existing file serves the same purpose - this is a dedicated registration screen
// Data schemas it reads/writes:
// - Supabase auth.users (via AuthService.signUpWithEmailAndPassword)
// User's verbatim instruction: "make the signin seperate from log in"

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/auth_service.dart';
import 'sign_in_screen.dart';

class RegisterScreen extends ConsumerWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.watch(authServiceProvider);
    final isLoading = ref.watch(signInLoadingProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextField(
                decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                keyboardType: TextInputType.emailAddress,
                onChanged: (value) => ref.read(emailControllerProvider.notifier).state = value,
              ),
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
                obscureText: true,
                onChanged: (value) => ref.read(passwordControllerProvider.notifier).state = value,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: isLoading ? null : () => _signUp(context, ref, authService),
                child: Text(isLoading ? 'Creating...' : 'Create account'),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => context.go('/signin'),
                child: const Text('Already have an account? Sign in'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _signUp(BuildContext context, WidgetRef ref, AuthService authService) async {
    final email = ref.read(emailControllerProvider);
    final password = ref.read(passwordControllerProvider);
    if (email.isEmpty || password.isEmpty) return;
    ref.read(signInLoadingProvider.notifier).state = true;
    try {
      await authService.signUpWithEmailAndPassword(email, password);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account created successfully! Please sign in.')),
        );
        context.go('/signin');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Sign up failed: $e')));
      }
    } finally {
      ref.read(signInLoadingProvider.notifier).state = false;
    }
  }
}
