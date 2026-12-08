/// Push notifications are temporarily disabled for the initial Box release.
///
/// Keep this small compatibility shim so sign-out and test call sites can
/// continue to compile without initializing Firebase Messaging.
abstract final class StudyBoxPushRegistration {
  static Future<void> start() async {}

  static Future<void> revokeCurrentDevice() async {}

  static Future<void> debugReset() async {}
}
