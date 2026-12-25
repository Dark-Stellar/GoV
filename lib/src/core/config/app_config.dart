/// App configuration for Supabase and other services.
///
/// How to get your Supabase API Keys:
/// 1. Go to https://supabase.com/ and sign in to your dashboard.
/// 2. Create a new project (or open an existing one).
/// 3. Go to Project Settings -> API.
/// 4. Copy your "Project URL" and paste it into [supabaseUrl].
/// 5. Copy your "anon" / "public" key and paste it into [supabaseAnonKey].
///
/// Note on other services:
/// - Maps (flutter_map): Uses OpenStreetMap (Free, no API key needed).
/// - Weather: Uses Open-Meteo API (Free, no API key needed).
/// - AI Receipt OCR: Uses Google ML Kit (Runs 100% on-device offline, no API key needed).
class AppConfig {
  // Supabase credentials (provided by user)
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://fwasjxpamqgjtoiqhith.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZ3YXNqeHBhbXFnanRvaXFoaXRoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTgwMzEwMjEsImV4cCI6MjExMzYwNzAyMX0.DV0-thNbPPA9lCndJ4ItVlgjsLBQfSY8ihx9yy6IA7c',
  );

  static bool get isConfigured =>
      supabaseUrl != 'YOUR_SUPABASE_URL_HERE' &&
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey != 'YOUR_SUPABASE_ANON_KEY_HERE' &&
      supabaseAnonKey.isNotEmpty;
}
