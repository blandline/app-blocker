// lib/services/schedule_service.dart
// Vault schedule management and platform scheduling.

import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import '../models/schedule.dart';
import '../config/constants.dart';
import 'storage_service.dart';

class ScheduleService {
  ScheduleService._();

  static const _uuid = Uuid();
  static const _channel = MethodChannel(AppConstants.blockingChannelName);

  // ─── CRUD ─────────────────────────────────────────────────────────

  static Future<VaultSchedule> createSchedule({
    required String vaultId,
    required List<int> daysOfWeek,
    required int lockHour,
    required int lockMinute,
    required int unlockHour,
    required int unlockMinute,
  }) async {
    final schedule = VaultSchedule(
      id: _uuid.v4(),
      vaultId: vaultId,
      daysOfWeek: daysOfWeek,
      lockHour: lockHour,
      lockMinute: lockMinute,
      unlockHour: unlockHour,
      unlockMinute: unlockMinute,
    );

    await StorageService.schedulesBox.put(schedule.id, schedule);
    await _applyScheduleToNative(schedule);
    return schedule;
  }

  static List<VaultSchedule> getSchedulesForVault(String vaultId) {
    return StorageService.schedulesBox.values
        .where((s) => s.vaultId == vaultId)
        .toList();
  }

  static Future<void> updateSchedule(VaultSchedule schedule) async {
    await schedule.save();
    if (schedule.isEnabled) {
      await _applyScheduleToNative(schedule);
    } else {
      await _removeScheduleFromNative(schedule.id);
    }
  }

  static Future<void> deleteSchedule(String scheduleId) async {
    await _removeScheduleFromNative(scheduleId);
    await StorageService.schedulesBox.delete(scheduleId);
  }

  static Future<void> deleteSchedulesForVault(String vaultId) async {
    final schedules = getSchedulesForVault(vaultId);
    for (final s in schedules) {
      await deleteSchedule(s.id);
    }
  }

  // ─── Platform Scheduling ──────────────────────────────────────────

  static Future<void> _applyScheduleToNative(VaultSchedule schedule) async {
    if (!schedule.isEnabled) return;
    try {
      await _channel.invokeMethod<void>('applySchedule', {
        'scheduleId': schedule.id,
        'vaultId': schedule.vaultId,
        'daysOfWeek': schedule.daysOfWeek,
        'lockHour': schedule.lockHour,
        'lockMinute': schedule.lockMinute,
        'unlockHour': schedule.unlockHour,
        'unlockMinute': schedule.unlockMinute,
      });
    } on PlatformException {
      // Schedule application is best-effort
    }
  }

  static Future<void> _removeScheduleFromNative(String scheduleId) async {
    try {
      await _channel.invokeMethod<void>('removeSchedule', {
        'scheduleId': scheduleId,
      });
    } on PlatformException {
      // Ignore
    }
  }

  /// Sync all active schedules with native (e.g. after app restart).
  static Future<void> syncAllSchedules() async {
    final all = StorageService.schedulesBox.values.toList();
    for (final schedule in all) {
      if (schedule.isEnabled) {
        await _applyScheduleToNative(schedule);
      }
    }
  }
}
