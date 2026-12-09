import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'licenses.dart';
import 'study_box/backend.dart';
import 'study_box/hub.dart';
import 'log.dart';

Future<void> main() async {
  mainInit();
  // Start backend initialization without blocking Flutter's first frame.
  final backendInitialization = StudyBoxBackend.initialize();
  runApp(StudyBoxHubPage(backendInitialization: backendInitialization));
}

/// Initializes only services used by the Box application.
///
/// The previous Zulip account store, notification receiver, and share
/// integration are deliberately not started here. Box uses Supabase
/// authentication and its own messaging experience.
void mainInit() {
  assert(() {
    debugLogEnabled = true;
    return true;
  }());
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(additionalLicenses);
}
