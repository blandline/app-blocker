// lib/services/vault_service.dart
// CRUD operations for vaults, coordinated with blocking service.

import 'package:uuid/uuid.dart';
import '../models/vault.dart';
import '../config/constants.dart';
import '../utils/hash_utils.dart';
import 'storage_service.dart';
import 'device_service.dart';
import 'stats_service.dart';

class VaultService {
  VaultService._();

  static const _uuid = Uuid();

  // ─── Create ───────────────────────────────────────────────────────

  static Future<Vault> createVault({
    required String name,
    required int iconCodePoint,
    required int colorValue,
  }) async {
    final id = _uuid.v4();
    final salt = _uuid.v4(); // Random per-vault salt
    final deviceId = await DeviceService.getDeviceId();
    final qrHash = HashUtils.generateVaultHash(
      deviceId: deviceId,
      vaultId: id,
      salt: salt,
    );

    final vault = Vault(
      id: id,
      name: name,
      iconCodePoint: iconCodePoint,
      colorValue: colorValue,
      qrHash: qrHash,
      salt: salt,
      createdAt: DateTime.now(),
    );

    await StorageService.vaultsBox.put(id, vault);
    return vault;
  }

  // ─── Read ─────────────────────────────────────────────────────────

  static List<Vault> getAllVaults() {
    return StorageService.vaultsBox.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  static Vault? getVault(String id) {
    return StorageService.vaultsBox.get(id);
  }

  static List<Vault> getLockedVaults() {
    return StorageService.vaultsBox.values
        .where((v) => v.isLocked)
        .toList();
  }

  // ─── Update ───────────────────────────────────────────────────────

  static Future<void> updateVault(Vault vault) async {
    await vault.save();
  }

  static Future<void> updateVaultMeta({
    required String vaultId,
    String? name,
    int? iconCodePoint,
    int? colorValue,
    List<String>? blockedAppIds,
    List<String>? blockedAppLabels,
    int? iosSelectionAppCount,
    int? iosSelectionCategoryCount,
  }) async {
    final vault = getVault(vaultId);
    if (vault == null) return;

    if (name != null) vault.name = name;
    if (iconCodePoint != null) vault.iconCodePoint = iconCodePoint;
    if (colorValue != null) vault.colorValue = colorValue;
    if (blockedAppIds != null) vault.blockedAppIds = blockedAppIds;
    if (blockedAppLabels != null) vault.blockedAppLabels = blockedAppLabels;
    if (iosSelectionAppCount != null) {
      vault.iosSelectionAppCount = iosSelectionAppCount;
    }
    if (iosSelectionCategoryCount != null) {
      vault.iosSelectionCategoryCount = iosSelectionCategoryCount;
    }

    await vault.save();
  }

  // ─── Lock / Unlock ────────────────────────────────────────────────

  static Future<void> markLocked(String vaultId) async {
    final vault = getVault(vaultId);
    if (vault == null) return;

    vault
      ..isLocked = true
      ..lastLockedAt = DateTime.now()
      ..unlockAttempts = 0;

    await vault.save();
    await StatsService.recordLock(vaultId);
  }

  static Future<void> markUnlocked(String vaultId) async {
    final vault = getVault(vaultId);
    if (vault == null) return;

    // Record locked duration before clearing
    if (vault.lastLockedAt != null) {
      final duration = DateTime.now().difference(vault.lastLockedAt!);
      await StatsService.recordUnlock(vaultId, duration);
    }

    vault
      ..isLocked = false
      ..lastUnlockedAt = DateTime.now()
      ..unlockAttempts = 0;

    await vault.save();
  }

  static Future<void> incrementUnlockAttempts(String vaultId) async {
    final vault = getVault(vaultId);
    if (vault == null) return;

    vault.unlockAttempts += 1;
    await vault.save();
    await StatsService.recordFailedAttempt(vaultId);
  }

  // ─── Strict Mode ─────────────────────────────────────────────────

  static Future<bool> enableStrictMode(
    String vaultId,
    String pin,
  ) async {
    final vault = getVault(vaultId);
    if (vault == null) return false;

    vault
      ..strictMode = true
      ..strictModePinHash = HashUtils.hashPin(pin);
    await vault.save();
    return true;
  }

  static Future<bool> disableStrictMode(
    String vaultId,
    String pin,
  ) async {
    final vault = getVault(vaultId);
    if (vault == null) return false;

    if (!HashUtils.verifyPin(pin, vault.strictModePinHash ?? '')) {
      return false;
    }

    vault
      ..strictMode = false
      ..strictModePinHash = null;
    await vault.save();
    return true;
  }

  // ─── Delete ───────────────────────────────────────────────────────

  static Future<void> deleteVault(String vaultId) async {
    // Vaults must be unlocked before deletion (caller handles blocking removal)
    await StorageService.vaultsBox.delete(vaultId);
  }

  // ─── QR Verification ─────────────────────────────────────────────

  static Future<Vault?> findVaultForQrPayload(String qrPayload) async {
    final deviceId = await DeviceService.getDeviceId();
    for (final vault in getAllVaults()) {
      if (HashUtils.verifyQrPayload(
        scannedPayload: qrPayload,
        expectedHash: vault.qrHash,
      )) {
        return vault;
      }
    }
    return null;
  }

  static Future<bool> verifyQrForVault(
    String vaultId,
    String qrPayload,
  ) async {
    final vault = getVault(vaultId);
    if (vault == null) return false;
    return HashUtils.verifyQrPayload(
      scannedPayload: qrPayload,
      expectedHash: vault.qrHash,
    );
  }
}
