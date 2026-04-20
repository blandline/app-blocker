// lib/services/stats_service.dart
// Records and retrieves usage statistics.

import '../models/stats_entry.dart';
import 'storage_service.dart';

class StatsService {
  StatsService._();

  static DateTime _todayMidnight() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static String _entryKey(String vaultId, DateTime date) {
    final d = date;
    final dateStr =
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return '${dateStr}_$vaultId';
  }

  static StatsEntry _getOrCreate(String vaultId, DateTime date) {
    final key = _entryKey(vaultId, date);
    return StorageService.statsBox.get(key) ??
        StatsEntry(date: date, vaultId: vaultId);
  }

  static Future<void> _save(StatsEntry entry) async {
    await StorageService.statsBox.put(entry.key, entry);
  }

  // ─── Record Events ────────────────────────────────────────────────

  static Future<void> recordLock(String vaultId) async {
    final entry = _getOrCreate(vaultId, _todayMidnight());
    entry.lockCount += 1;
    await _save(entry);
  }

  static Future<void> recordUnlock(String vaultId, Duration lockedDuration) async {
    final entry = _getOrCreate(vaultId, _todayMidnight());
    entry
      ..unlockCount += 1
      ..lockedMinutes += lockedDuration.inMinutes;
    await _save(entry);
  }

  static Future<void> recordFailedAttempt(String vaultId) async {
    final entry = _getOrCreate(vaultId, _todayMidnight());
    entry.failedAttempts += 1;
    await _save(entry);
  }

  // ─── Query ────────────────────────────────────────────────────────

  /// All entries for a specific vault.
  static List<StatsEntry> getEntriesForVault(String vaultId) {
    return StorageService.statsBox.values
        .where((e) => e.vaultId == vaultId)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// All entries for the last N days (all vaults).
  static List<StatsEntry> getRecentEntries({int days = 7}) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return StorageService.statsBox.values
        .where((e) => e.date.isAfter(cutoff))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Total locked minutes per vault (for pie chart).
  static Map<String, int> totalLockedMinutesPerVault() {
    final result = <String, int>{};
    for (final entry in StorageService.statsBox.values) {
      result[entry.vaultId] =
          (result[entry.vaultId] ?? 0) + entry.lockedMinutes;
    }
    return result;
  }

  /// Total locked minutes per day for the last N days (for bar chart).
  static Map<DateTime, int> dailyLockedMinutes({int days = 7}) {
    final result = <DateTime, int>{};
    final now = DateTime.now();
    for (var i = 0; i < days; i++) {
      final date = DateTime(now.year, now.month, now.day - i);
      result[date] = 0;
    }

    for (final entry in StorageService.statsBox.values) {
      final day = DateTime(entry.date.year, entry.date.month, entry.date.day);
      if (result.containsKey(day)) {
        result[day] = result[day]! + entry.lockedMinutes;
      }
    }

    return result;
  }

  /// Current streak: consecutive days with at least one vault locked.
  static int currentStreak() {
    final now = DateTime.now();
    var streak = 0;
    var day = DateTime(now.year, now.month, now.day);

    while (true) {
      final hasActivity = StorageService.statsBox.values.any(
        (e) =>
            e.date.year == day.year &&
            e.date.month == day.month &&
            e.date.day == day.day &&
            e.lockCount > 0,
      );

      if (!hasActivity) break;
      streak++;
      day = day.subtract(const Duration(days: 1));
    }

    return streak;
  }

  /// Total lifetime locked minutes (all vaults, all time).
  static int totalLifetimeMinutes() {
    return StorageService.statsBox.values
        .fold(0, (sum, e) => sum + e.lockedMinutes);
  }
}
