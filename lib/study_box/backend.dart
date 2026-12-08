import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Initializes the Study-box backend without affecting the existing Zulip
/// messaging client. The publishable key is intentionally public; all
/// privileged operations must remain in Edge Functions.
abstract final class StudyBoxBackend {
  static const _url = String.fromEnvironment(
    'STUDY_BOX_SUPABASE_URL',
    defaultValue: 'https://laeslalwipuoxftspcir.supabase.co',
  );

  static const _publishableKey = String.fromEnvironment(
    'STUDY_BOX_SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_WyXrCKsbzonVFEBipNTzTw_dCLOSOtA',
  );

  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  static SupabaseClient get client {
    if (!_initialized) {
      throw StateError('Study-box backend has not been initialized.');
    }
    return Supabase.instance.client;
  }

  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Supabase.initialize(
        url: _url,
        publishableKey: _publishableKey,
      );
      _initialized = true;
    } catch (error, stackTrace) {
      // Keep the existing messaging app usable if the backend is temporarily
      // unavailable. Backend-dependent features should check isInitialized.
      debugPrint('Study-box backend initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
