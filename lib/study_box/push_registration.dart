import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'backend.dart';

/// Independent Firebase app for Box push delivery. The existing Zulip
/// notification Firebase project remains untouched.
abstract final class StudyBoxPushRegistration {
  static const _apiKey = String.fromEnvironment('BOX_FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('BOX_FIREBASE_APP_ID');
  static const _senderId = String.fromEnvironment('BOX_FIREBASE_SENDER_ID');
  static const _projectId = String.fromEnvironment('BOX_FIREBASE_PROJECT_ID');

  static const _appName = 'box-push';
  static FirebaseMessaging? _messaging;
  static StreamSubscription<String>? _tokenSubscription;
  static StreamSubscription<AuthState>? _authSubscription;
  static String? _currentToken;
  static String? _registeredUserId;
  static bool _started = false;

  static bool get _configured =>
      _apiKey.isNotEmpty && _appId.isNotEmpty &&
      _senderId.isNotEmpty && _projectId.isNotEmpty;

  static Future<void> start() async {
    if (_started || !StudyBoxBackend.isInitialized ||
        defaultTargetPlatform != TargetPlatform.android || !_configured) {
      return;
    }
    _started = true;
    try {
      FirebaseApp app;
      try {
        app = Firebase.app(_appName);
      } on FirebaseException {
        app = await Firebase.initializeApp(
          name: _appName,
          options: const FirebaseOptions(
            apiKey: _apiKey,
            appId: _appId,
            messagingSenderId: _senderId,
            projectId: _projectId,
          ),
        );
      }
      _messaging = FirebaseMessaging.instanceFor(app: app);
      await _messaging!.requestPermission();
      _currentToken = await _messaging!.getToken();
      _tokenSubscription = _messaging!.onTokenRefresh.listen((token) {
        _currentToken = token;
        _sync();
      });
      _authSubscription =
          StudyBoxBackend.client.auth.onAuthStateChange.listen((_) => _sync());
      await _sync();
    } catch (error) {
      debugPrint('Box Firebase initialization failed: $error');
      _started = false;
    }
  }

  static Future<void> _sync() async {
    final token = _currentToken;
    final user = StudyBoxBackend.client.auth.currentUser;
    if (token == null || token.isEmpty || user == null) return;
    try {
      await StudyBoxBackend.client.from('device_tokens').upsert({
        'user_id': user.id,
        'platform': 'android',
        'token': token,
        'last_seen_at': DateTime.now().toUtc().toIso8601String(),
        'revoked_at': null,
      }, onConflict: 'user_id,token');
      _registeredUserId = user.id;
    } catch (error) {
      debugPrint('Box push token registration failed: $error');
    }
  }

  static Future<void> revokeCurrentDevice() async {
    if (!StudyBoxBackend.isInitialized) return;
    final userId = StudyBoxBackend.client.auth.currentUser?.id ?? _registeredUserId;
    final token = _currentToken;
    if (userId == null || token == null || token.isEmpty) return;
    try {
      await StudyBoxBackend.client.from('device_tokens').update({
        'revoked_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', userId).eq('token', token);
    } catch (error) {
      debugPrint('Box push token revocation failed: $error');
    }
    _registeredUserId = null;
  }

  @visibleForTesting
  static Future<void> debugReset() async {
    await _tokenSubscription?.cancel();
    await _authSubscription?.cancel();
    _tokenSubscription = null;
    _authSubscription = null;
    _messaging = null;
    _currentToken = null;
    _registeredUserId = null;
    _started = false;
  }
}
