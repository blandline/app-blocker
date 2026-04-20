// lib/services/blocking_service.dart
// Platform-agnostic blocking abstraction.
// Dispatches to iOS (FamilyControls) or Android (foreground service).

import 'dart:io';
import '../models/vault.dart';
import '../platform/blocking_channel.dart';
import 'vault_service.dart';

enum BlockingCapability {
  /// Blocking is available and permissions granted.
  available,

  /// Platform supported but permissions need granting.
  needsPermission,

  /// Platform/OS version doesn't support blocking.
  notSupported,
}

class BlockingService {
  BlockingService._();

  // ─── Capability Check ─────────────────────────────────────────────

  static Future<BlockingCapability> checkCapability() async {
    final caps = await BlockingChannel.getPlatformCapabilities();

    if (Platform.isIOS) {
      final hasScreenTime = caps['hasScreenTime'] as bool? ?? false;
      if (!hasScreenTime) return BlockingCapability.notSupported;

      final isAuthorized = await BlockingChannel.isScreenTimeAuthorized();
      return isAuthorized
          ? BlockingCapability.available
          : BlockingCapability.needsPermission;
    }

    if (Platform.isAndroid) {
      final hasUsageStats = await BlockingChannel.hasUsageStatsPermission();
      final hasOverlay = await BlockingChannel.hasOverlayPermission();
      if (!hasUsageStats || !hasOverlay) return BlockingCapability.needsPermission;
      return BlockingCapability.available;
    }

    return BlockingCapability.notSupported;
  }

  // ─── Permission Request ───────────────────────────────────────────

  static Future<BlockingCapability> requestPermissions() async {
    if (Platform.isIOS) {
      final result = await BlockingChannel.requestScreenTimeAuth();
      if (result == 'authorized') return BlockingCapability.available;
      if (result == 'not_available') return BlockingCapability.notSupported;
      return BlockingCapability.needsPermission;
    }

    if (Platform.isAndroid) {
      if (!await BlockingChannel.hasUsageStatsPermission()) {
        await BlockingChannel.requestUsageStatsPermission();
      }
      if (!await BlockingChannel.hasOverlayPermission()) {
        await BlockingChannel.requestOverlayPermission();
      }
      return await checkCapability();
    }

    return BlockingCapability.notSupported;
  }

  // ─── Lock ─────────────────────────────────────────────────────────

  static Future<bool> lockVault(Vault vault) async {
    if (!vault.hasSelection) return false;

    try {
      bool success;

      if (Platform.isIOS) {
        // iOS: native side reads stored FamilyActivitySelection
        success = await BlockingChannel.applyBlocking(vault.id);
      } else if (Platform.isAndroid) {
        // Android: send package names to foreground service
        success = await BlockingChannel.applyBlocking(
          vault.id,
          packageNames: vault.blockedAppIds,
        );
      } else {
        return false;
      }

      if (success) {
        await VaultService.markLocked(vault.id);
      }

      return success;
    } on BlockingChannelException {
      return false;
    }
  }

  // ─── Unlock ───────────────────────────────────────────────────────

  /// Called AFTER QR verification succeeds.
  static Future<bool> unlockVault(Vault vault) async {
    try {
      final success = await BlockingChannel.removeBlocking(vault.id);

      if (success) {
        await VaultService.markUnlocked(vault.id);
      }

      return success;
    } on BlockingChannelException {
      return false;
    }
  }

  // ─── Emergency Unlock ─────────────────────────────────────────────

  /// Removes all active blocking without QR verification.
  /// Used in emergency unlock flow (48h cooldown).
  static Future<void> emergencyUnlockAll() async {
    await BlockingChannel.removeAllBlocking();

    final vaults = VaultService.getLockedVaults();
    for (final vault in vaults) {
      await VaultService.markUnlocked(vault.id);
    }
  }

  // ─── iOS App Picker ──────────────────────────────────────────────

  /// Opens native FamilyActivityPicker and updates vault with results (iOS).
  static Future<bool> openIOSAppPicker(String vaultId) async {
    if (!Platform.isIOS) return false;

    final result = await BlockingChannel.openAppPicker(vaultId);
    if (result.isEmpty) return false;

    await VaultService.updateVaultMeta(
      vaultId: vaultId,
      iosSelectionAppCount: result['appCount'] as int? ?? 0,
      iosSelectionCategoryCount: result['categoryCount'] as int? ?? 0,
      blockedAppLabels: List<String>.from(result['labels'] as List? ?? []),
    );

    return true;
  }
}
