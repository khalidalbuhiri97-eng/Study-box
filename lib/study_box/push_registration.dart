import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../notifications/receive.dart';
import 'backend.dart';

/// Associates this installation's FCM token with the active Box account.
abstract final class StudyBoxPushRegistration {
  static StreamSubscription<AuthState>? _authSubscription;
  static String? _registeredUserId;
  static String? _registeredToken;
  static bool _started = false;

  static void start() {
    if (_started || !StudyBoxBackend.isInitialized) return;
    _started = true;
    NotificationService.instance.token.addListener(_sync);
    _authSubscription = StudyBoxBackend.client.auth.onAuthStateChange.listen((_) {
      _sync();
    });
    _sync();
  }

  static Future<void> _sync() async {
    if (!StudyBoxBackend.isInitialized) return;
    final user = StudyBoxBackend.client.auth.currentUser;
    final token = NotificationService.instance.token.value;
    if (user == null || token == null || token.isEmpty) return;

    try {
      await StudyBoxBackend.client.from('device_tokens').upsert({
        'user_id': user.id,
        'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        'token': token,
        'last_seen_at': DateTime.now().toUtc().toIso8601String(),
        'revoked_at': null,
      }, onConflict: 'user_id,token');
      _registeredUserId = user.id;
      _registeredToken = token;
    } catch (error) {
      debugPrint('Box push token registration failed: $error');
    }
  }

  static Future<void> revokeCurrentDevice() async {
    if (!StudyBoxBackend.isInitialized) return;
    final userId = StudyBoxBackend.client.auth.currentUser?.id ?? _registeredUserId;
    final token = NotificationService.instance.token.value ?? _registeredToken;
    if (userId == null || token == null || token.isEmpty) return;
    try {
      await StudyBoxBackend.client.from('device_tokens').update({
        'revoked_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', userId).eq('token', token);
    } catch (error) {
      debugPrint('Box push token revocation failed: $error');
    }
    _registeredUserId = null;
    _registeredToken = null;
  }

  @visibleForTesting
  static Future<void> debugReset() async {
    await _authSubscription?.cancel();
    _authSubscription = null;
    if (_started) NotificationService.instance.token.removeListener(_sync);
    _registeredUserId = null;
    _registeredToken = null;
    _started = false;
  }
}
