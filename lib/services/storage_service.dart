// lib/services/storage_service.dart
// Hive initialization and box management.

import 'package:hive_flutter/hive_flutter.dart';
import '../models/vault.dart';
import '../models/schedule.dart';
import '../models/stats_entry.dart';
import '../config/constants.dart';

class StorageService {
  StorageService._();

  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;

    await Hive.initFlutter();

    // Register adapters
    if (!Hive.isAdapterRegistered(AppConstants.vaultTypeId)) {
      Hive.registerAdapter(VaultAdapter());
    }
    if (!Hive.isAdapterRegistered(AppConstants.scheduleTypeId)) {
      Hive.registerAdapter(VaultScheduleAdapter());
    }
    if (!Hive.isAdapterRegistered(AppConstants.statsEntryTypeId)) {
      Hive.registerAdapter(StatsEntryAdapter());
    }

    // Open boxes
    await Future.wait([
      Hive.openBox<Vault>(AppConstants.vaultsBox),
      Hive.openBox<VaultSchedule>(AppConstants.schedulesBox),
      Hive.openBox<StatsEntry>(AppConstants.statsBox),
      Hive.openBox<dynamic>(AppConstants.settingsBox),
    ]);

    _initialized = true;
  }

  static Box<Vault> get vaultsBox => Hive.box<Vault>(AppConstants.vaultsBox);

  static Box<VaultSchedule> get schedulesBox =>
      Hive.box<VaultSchedule>(AppConstants.schedulesBox);

  static Box<StatsEntry> get statsBox =>
      Hive.box<StatsEntry>(AppConstants.statsBox);

  static Box<dynamic> get settingsBox =>
      Hive.box<dynamic>(AppConstants.settingsBox);

  // ─── Settings Helpers ──────────────────────────────────────────────

  static bool get hasOnboarded =>
      settingsBox.get(AppConstants.keyHasOnboarded, defaultValue: false) as bool;

  static Future<void> setHasOnboarded(bool value) =>
      settingsBox.put(AppConstants.keyHasOnboarded, value);

  static String? get storedDeviceId =>
      settingsBox.get(AppConstants.keyDeviceId) as String?;

  static Future<void> setDeviceId(String id) =>
      settingsBox.put(AppConstants.keyDeviceId, id);

  static int get themeMode =>
      settingsBox.get(AppConstants.keyThemeMode, defaultValue: 0) as int;

  static Future<void> setThemeMode(int mode) =>
      settingsBox.put(AppConstants.keyThemeMode, mode);

  static DateTime? get emergencyUnlockAt {
    final ms = settingsBox.get(AppConstants.keyEmergencyUnlockAt) as int?;
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  static Future<void> setEmergencyUnlockAt(DateTime? dt) => settingsBox.put(
        AppConstants.keyEmergencyUnlockAt,
        dt?.millisecondsSinceEpoch,
      );

  // ─── Maintenance ──────────────────────────────────────────────────

  static Future<void> compactIfNeeded() async {
    // Compact boxes if they're large to reclaim disk space
    for (final box in [vaultsBox, schedulesBox, statsBox, settingsBox]) {
      if (box.isOpen && box.keys.length > 100) {
        await box.compact();
      }
    }
  }

  static Future<void> clearAll() async {
    await vaultsBox.clear();
    await schedulesBox.clear();
    await statsBox.clear();
    await settingsBox.clear();
  }
}
