// lib/models/stats_entry.dart
// Daily stats entry for usage tracking.

import 'package:hive/hive.dart';

part 'stats_entry.g.dart';

@HiveType(typeId: 2)
class StatsEntry extends HiveObject {
  /// Date of this entry (midnight UTC).
  @HiveField(0)
  late DateTime date;

  /// Vault ID this entry tracks.
  @HiveField(1)
  late String vaultId;

  /// Total minutes the vault was locked on this date.
  @HiveField(2)
  late int lockedMinutes;

  /// Number of lock events.
  @HiveField(3)
  late int lockCount;

  /// Number of successful unlocks.
  @HiveField(4)
  late int unlockCount;

  /// Number of failed unlock attempts.
  @HiveField(5)
  late int failedAttempts;

  StatsEntry({
    required this.date,
    required this.vaultId,
    this.lockedMinutes = 0,
    this.lockCount = 0,
    this.unlockCount = 0,
    this.failedAttempts = 0,
  });

  /// Unique key combining date + vaultId.
  String get key =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}_$vaultId';
}
