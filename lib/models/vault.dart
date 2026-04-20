// lib/models/vault.dart
// Core vault data model persisted in Hive.

import 'package:hive/hive.dart';

part 'vault.g.dart';

@HiveType(typeId: 0)
class Vault extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String name;

  @HiveField(2)
  late int iconCodePoint;

  @HiveField(3)
  late int colorValue;

  /// Android: package names (e.g. "com.instagram.android").
  /// iOS: empty — real selection stored natively in App Groups.
  @HiveField(4)
  late List<String> blockedAppIds;

  @HiveField(5)
  late bool isLocked;

  /// The SHA-256 hash that the QR code encodes (hex string).
  @HiveField(6)
  late String qrHash;

  /// Per-vault random salt (UUID v4).
  @HiveField(7)
  late String salt;

  @HiveField(8)
  late DateTime createdAt;

  @HiveField(9)
  DateTime? lastLockedAt;

  @HiveField(10)
  DateTime? lastUnlockedAt;

  /// Tracks failed unlock attempts (for strict mode).
  @HiveField(11)
  late int unlockAttempts;

  /// When true: limited attempts, no manual bypass, PIN-protected settings.
  @HiveField(12)
  late bool strictMode;

  /// SHA-256 of strict mode PIN.
  @HiveField(13)
  String? strictModePinHash;

  /// Mirror of iOS FamilyActivitySelection app count (display only).
  @HiveField(14)
  late int iosSelectionAppCount;

  /// Mirror of iOS FamilyActivitySelection category count (display only).
  @HiveField(15)
  late int iosSelectionCategoryCount;

  /// Human-readable labels for blocked items (both platforms).
  @HiveField(16)
  late List<String> blockedAppLabels;

  /// Schedules enabled for this vault.
  @HiveField(17)
  late bool schedulesEnabled;

  // ─── Computed Helpers ──────────────────────────────────────────────

  /// Total number of blocked items (platform-agnostic display count).
  int get blockedCount => blockedAppIds.isNotEmpty
      ? blockedAppIds.length
      : iosSelectionAppCount + iosSelectionCategoryCount;

  /// Whether any apps/categories are selected.
  bool get hasSelection =>
      blockedAppIds.isNotEmpty ||
      iosSelectionAppCount > 0 ||
      iosSelectionCategoryCount > 0;

  /// Lock duration if currently locked.
  Duration? get currentLockDuration {
    if (!isLocked || lastLockedAt == null) return null;
    return DateTime.now().difference(lastLockedAt!);
  }

  /// Whether strict mode attempts are exhausted.
  bool get isLockedOut =>
      strictMode && unlockAttempts >= 3;

  Vault({
    required this.id,
    required this.name,
    required this.iconCodePoint,
    required this.colorValue,
    List<String>? blockedAppIds,
    this.isLocked = false,
    required this.qrHash,
    required this.salt,
    required this.createdAt,
    this.lastLockedAt,
    this.lastUnlockedAt,
    this.unlockAttempts = 0,
    this.strictMode = false,
    this.strictModePinHash,
    this.iosSelectionAppCount = 0,
    this.iosSelectionCategoryCount = 0,
    List<String>? blockedAppLabels,
    this.schedulesEnabled = false,
  })  : blockedAppIds = blockedAppIds ?? [],
        blockedAppLabels = blockedAppLabels ?? [];
}
