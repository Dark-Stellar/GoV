# Technical Knowledge: GoV App

This document supersedes existing informal notes and complements the PRD. It was created as part of the full-stack documentation request.

## Overview
GoV is a cross-platform (Android/iOS) Flutter application designed for vehicle owners to manage expenses, track maintenance, and view vehicle-related data.

## Architecture
- **Framework**: Flutter (Dart)
- **State Management**: Riverpod (Providers)
- **Routing**: GoRouter
- **Backend/Auth**: Supabase (Auth, `public.profiles` table)
- **Local Database**: Drift (offline-first)
- **External Services**: OpenStreetMap (maps), Open-Meteo (weather), Google ML Kit (on-device receipt OCR)

## Data Layer
- **Drift Database (`AppDatabase`)**:
  - Tables: `Vehicles`, `Expenses`, `Settings`, `SyncQueue`
  - All database interactions are asynchronous and managed via Riverpod `FutureProvider`s in `database_provider.dart`.
- **Supabase Profiles**:
  - `public.profiles` table: `id` (uuid PK), `user_id` (uuid FK), `email` (text), `role` (text: 'admin', etc.).
  - Accessed via `AuthService.getUserProfile()`.

## Authentication Flow
- **Providers**: Email/Password and Google OAuth (configured via Supabase).
- **Service (`AuthService`)**:
  - Handles `signInWithEmailAndPassword`, `signUpWithEmailAndPassword`, `signInWithGoogle`, `signOut`.
  - Exposes `authStateChanges` stream via `authStateProvider`.
- **Gate (`AuthGate`)**:
  - Determines initial route: `SignInScreen` (if unauthenticated) or `DashboardScreen`/`OnboardingScreen` (if authenticated).

## Key Features
- **Vehicle Management**: Track multiple vehicles, fuel types, odometers.
- **Expense Tracking**: Categorized expenses, manual entry, OCR-based entry.
- **Syncing**: Local database updates are queued in `SyncQueue` for eventual synchronization with Supabase.

## Security Considerations
- **Supabase Keys**: ONLY the anon/public key is included in the client code (`AppConfig.supabaseAnonKey`). The `service_role` secret must NEVER be embedded or committed.

## Development & Build
- **Configuration**: `AppConfig` manages API keys via `String.fromEnvironment` or hardcoded defaults.
- **Building**: APKs should be built locally using `flutter build apk --release`.
- **Google OAuth**: Requires external setup in Google Cloud Console and Supabase Dashboard (SHA-1, redirect URLs, consent screen).