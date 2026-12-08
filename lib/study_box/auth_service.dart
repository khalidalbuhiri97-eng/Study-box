import 'package:supabase_flutter/supabase_flutter.dart';

import 'backend.dart';
import 'push_registration.dart';

/// Supabase authentication helpers for Study-box accounts.
///
/// Self-registration is available to all users. Administrator-created
/// accounts and role changes are handled by the protected Edge Function.
abstract final class StudyBoxAuthService {
  static SupabaseClient get _client => StudyBoxBackend.client;

  static User? get currentUser => _client.auth.currentUser;

  static Stream<AuthState> get authChanges => _client.auth.onAuthStateChange;

  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    String? displayName,
    required String username,
  }) {
    return _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'username': username.trim().toLowerCase().startsWith('@')
            ? username.trim().toLowerCase()
            : '@${username.trim().toLowerCase()}',
        if (displayName != null && displayName.trim().isNotEmpty)
          'name': displayName.trim(),
      },
    );
  }

  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<void> signOut() async {
    await StudyBoxPushRegistration.revokeCurrentDevice();
    await _client.auth.signOut();
  }

  static Future<void> provisionAccount({
    required String email,
    required String password,
    String? displayName,
    required String username,
    String role = 'user',
  }) async {
    await _client.functions.invoke(
      'admin-provision-user',
      body: {
        'email': email.trim(),
        'password': password,
        'display_name': displayName,
        'username': username.trim().toLowerCase().startsWith('@')
            ? username.trim().toLowerCase()
            : '@${username.trim().toLowerCase()}',
        'role': role,
      },
    );
  }
}
