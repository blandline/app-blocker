// lib/config/constants.dart
// App-wide constants for QRBrick.

class AppConstants {
  AppConstants._();

  // ─── Platform Channel ───────────────────────────────────────────────
  static const String blockingChannelName = 'com.qrbrick/blocking';

  // ─── Hive Box Names ─────────────────────────────────────────────────
  static const String vaultsBox = 'vaults';
  static const String schedulesBox = 'schedules';
  static const String statsBox = 'stats';
  static const String settingsBox = 'settings';

  // ─── Hive Settings Keys ──────────────────────────────────────────────
  static const String keyHasOnboarded = 'has_onboarded';
  static const String keyDeviceId = 'device_id';
  static const String keyThemeMode = 'theme_mode';
  static const String keyEmergencyUnlockAt = 'emergency_unlock_at';

  // ─── QR ─────────────────────────────────────────────────────────────
  static const String qrPrefix = 'qrbrick:v1:';
  static const double qrSize = 300.0;

  // ─── Strict Mode ─────────────────────────────────────────────────────
  static const int maxUnlockAttempts = 3;
  static const int emergencyUnlockHours = 48;

  // ─── App Groups (iOS) ────────────────────────────────────────────────
  static const String appGroupId = 'group.com.qrbrick.shared';

  // ─── Android Notification Channel ───────────────────────────────────
  static const String notificationChannelId = 'qrbrick_blocking';
  static const String notificationChannelName = 'App Blocking';

  // ─── Animation Durations ─────────────────────────────────────────────
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 350);
  static const Duration longAnimation = Duration(milliseconds: 600);

  // ─── Scanner ─────────────────────────────────────────────────────────
  static const Duration scanDebounce = Duration(milliseconds: 800);

  // ─── Hive Type IDs ───────────────────────────────────────────────────
  static const int vaultTypeId = 0;
  static const int scheduleTypeId = 1;
  static const int statsEntryTypeId = 2;
}
