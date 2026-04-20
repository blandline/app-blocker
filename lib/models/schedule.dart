// lib/models/schedule.dart
// Vault schedule model — time-based auto lock/unlock.

import 'package:hive/hive.dart';

part 'schedule.g.dart';

@HiveType(typeId: 1)
class VaultSchedule extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String vaultId;

  /// Days of week: 1=Monday … 7=Sunday (ISO 8601).
  @HiveField(2)
  late List<int> daysOfWeek;

  @HiveField(3)
  late int lockHour;

  @HiveField(4)
  late int lockMinute;

  @HiveField(5)
  late int unlockHour;

  @HiveField(6)
  late int unlockMinute;

  @HiveField(7)
  late bool isEnabled;

  VaultSchedule({
    required this.id,
    required this.vaultId,
    required this.daysOfWeek,
    required this.lockHour,
    required this.lockMinute,
    required this.unlockHour,
    required this.unlockMinute,
    this.isEnabled = true,
  });

  /// Human-readable lock time string.
  String get lockTimeLabel {
    final h = lockHour.toString().padLeft(2, '0');
    final m = lockMinute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Human-readable unlock time string.
  String get unlockTimeLabel {
    final h = unlockHour.toString().padLeft(2, '0');
    final m = unlockMinute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static const _dayNames = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  String get daysLabel {
    if (daysOfWeek.length == 7) return 'Every day';
    if (daysOfWeek.toSet().containsAll({1, 2, 3, 4, 5}) &&
        daysOfWeek.length == 5) return 'Weekdays';
    if (daysOfWeek.toSet().containsAll({6, 7}) && daysOfWeek.length == 2) {
      return 'Weekends';
    }
    return daysOfWeek.map((d) => _dayNames[d]).join(', ');
  }
}
