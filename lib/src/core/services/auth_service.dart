import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';

// Files that will call this provider:
// - lib/src/features/auth/auth_gate.dart (to determine initial route)
// - lib/src/features/auth/sign_in_screen.dart (for Google sign-in)
// - lib/src/features/settings/settings_screen.dart (for sign out)
// - lib/main.dart (to initialize Supabase)

// No existing file serves the same purpose - this is the first auth service

// Data schemas it reads/writes:
// - Supabase auth.users table (via Supabase client)
// - Google OAuth tokens (via google_sign_in)
// - User session state (via authStateChanges stream)
// - public.profiles table (id uuid PK, user_id uuid, email text, role text)
//   -- users can sign in with email+password or Google; the "role" column
//   -- marks 'admin' accounts

// User's verbatim instruction: "also add normal email id and password log in and provide a admin profile with mail and password"

class AuthService {
  SupabaseClient get _supabase => Supabase.instance.client;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  User? get currentUser => _supabase.auth.currentUser;

  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      final AuthResponse response = await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: googleAuth.idToken!,
        accessToken: googleAuth.accessToken,
      );

      return response.user;
    } catch (e) {
      rethrow;
    }
  }

  /// Sign in with email and password (existing Supabase method).
  Future<User?> signInWithEmailAndPassword(String email, String password) async {
    final AuthResponse response = await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
    return response.user;
  }

  /// Sign up a new user with email and password. Sends the user to confirm
  /// their email via Supabase's built-in flow (or auto-confirms if the project
  // config allows it).
  Future<User?> signUpWithEmailAndPassword(String email, String password) async {
    final AuthResponse response = await _supabase.auth.signUp(
      email: email,
      password: password,
    );
    return response.user;
  }

  /// Get the user's profile from the public.profiles table. Returns null if no
  /// profile exists (e.g. a newly signed-in user who hasn't completed onboarding).
  Future<Map<String, dynamic>?> getUserProfile() async {
    final user = currentUser;
    if (user == null) return null;

    // The profiles table has: id (uuid PK), user_id (uuid FK to auth.users),
    // email (text), role (text, e.g. 'admin').
    // We query by the auth user's ID.
    final profiles = await _supabase.from('profiles').select().eq('user_id', user.id).maybeSingle();
    if (profiles == null) return null;
    return {'email': profiles['email'], 'role': profiles['role']};
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _supabase.auth.signOut();
  }

  Future<void> initializeSupabase() async {
    if (!AppConfig.isConfigured) {
      throw StateError(
        'Supabase not configured. Please update lib/src/core/config/app_config.dart '
        'with your Supabase URL and Anon Key, or pass them via --dart-define.',
      );
    }
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
  }
}

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authStateProvider = StreamProvider<User?>((ref) {
  final authService = ref.watch(authServiceProvider);
  return authService.authStateChanges.map((state) => state.session?.user);
});