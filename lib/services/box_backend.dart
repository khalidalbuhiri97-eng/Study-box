import 'package:supabase_flutter/supabase_flutter.dart';

abstract final class BoxBackend {
  static const String _url = String.fromEnvironment(
    'STUDY_BOX_SUPABASE_URL',
    defaultValue: 'https://laeslalwipuoxftspcir.supabase.co',
  );
  static const String _publishableKey = String.fromEnvironment(
    'STUDY_BOX_SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_WyXrCKsbzonVFEBipNTzTw_dCLOSOtA',
  );
  static bool _initialized = false;

  static SupabaseClient get client {
    if (!_initialized) throw StateError('Supabase has not been initialized.');
    return Supabase.instance.client;
  }

  static Future<void> initialize({bool force = false}) async {
    if (_initialized && !force) return;
    await Supabase.initialize(url: _url, publishableKey: _publishableKey);
    _initialized = true;
  }
}
