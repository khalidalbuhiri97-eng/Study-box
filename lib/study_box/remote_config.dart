import 'package:supabase_flutter/supabase_flutter.dart';

import 'backend.dart';

/// Reads declarative system settings from Supabase and receives live updates.
/// This can change supported app behavior without replacing the Flutter binary.
abstract final class BoxRemoteConfigService {
  static Stream<List<Map<String, dynamic>>> watchAppConfig() {
    return StudyBoxBackend.client
        .from('box_system_config')
        .stream(primaryKey: ['config_key'])
        .eq('config_key', 'app');
  }

  static Map<String, dynamic> decodeAppConfig(
    List<Map<String, dynamic>> rows,
  ) {
    if (rows.isEmpty) return const {};
    final value = rows.first['config_value'];
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }

  static bool isModuleEnabled(Map<String, dynamic> config, String module) {
    final enabled = config['enabled_modules'];
    if (enabled is! List) return true;
    return enabled.contains(module);
  }

  static String moduleLabel(
    Map<String, dynamic> config,
    String module,
    String fallback,
  ) {
    final labels = config['module_labels'];
    if (labels is Map && labels[module] is String) {
      return labels[module] as String;
    }
    return fallback;
  }
}
