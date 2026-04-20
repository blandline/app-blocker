// lib/platform/blocking_channel.dart
// MethodChannel definitions for cross-platform blocking.
// iOS: FamilyControls/ManagedSettings
// Android: UsageStats + overlay service

import 'dart:io';
import 'package:flutter/services.dart';
import '../config/constants.dart';

class BlockingChannel {
  BlockingChannel._();

  static const MethodChannel _channel =
      MethodChannel(AppConstants.blockingChannelName);

  // ─── iOS-Specific ─────────────────────────────────────────────────

  /// Request Screen Time authorization (.individual — no Apple approval needed).
  /// Returns: 'authorized' | 'denied' | 'not_available'
  static Future<String> requestScreenTimeAuth() async {
    if (!Platform.isIOS) return 'not_available';
    try {
      final result = await _channel.invokeMethod<String>('requestScreenTimeAuth');
      return result ?? 'denied';
    } on PlatformException {
      return 'denied';
    }
  }

  /// Check current Screen Time authorization status.
  static Future<bool> isScreenTimeAuthorized() async {
    if (!Platform.isIOS) return false;
    try {
      final result = await _channel.invokeMethod<bool>('isScreenTimeAuthorized');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Present native FamilyActivityPicker modal.
  /// Selection is stored on the native side keyed by vaultId.
  /// Returns: { 'appCount': int, 'categoryCount': int, 'labels': List<String> }
  static Future<Map<String, dynamic>> openAppPicker(String vaultId) async {
    if (!Platform.isIOS) return {};
    try {
      final result = await _channel.invokeMethod<Map>('openAppPicker', {
        'vaultId': vaultId,
      });
      if (result == null) return {};
      return result.map((k, v) => MapEntry(k.toString(), v));
    } on PlatformException {
      return {};
    }
  }

  /// Get stored selection info for a vault (iOS only).
  static Future<Map<String, dynamic>?> getSelectionInfo(String vaultId) async {
    if (!Platform.isIOS) return null;
    try {
      final result = await _channel.invokeMethod<Map>('getSelectionInfo', {
        'vaultId': vaultId,
      });
      if (result == null) return null;
      return result.map((k, v) => MapEntry(k.toString(), v));
    } on PlatformException {
      return null;
    }
  }

  // ─── Android-Specific ─────────────────────────────────────────────

  /// Open system settings for Usage Access permission (Android).
  static Future<void> requestUsageStatsPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('requestUsageStatsPermission');
    } on PlatformException catch (e) {
      throw BlockingChannelException('Failed to open usage stats settings: $e');
    }
  }

  /// Open system settings for overlay permission (Android).
  static Future<void> requestOverlayPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('requestOverlayPermission');
    } on PlatformException catch (e) {
      throw BlockingChannelException('Failed to open overlay settings: $e');
    }
  }

  /// Get list of installed apps (Android only).
  /// Each entry: { 'packageName': String, 'label': String, 'iconBase64': String, 'isSystemApp': bool }
  static Future<List<Map<String, dynamic>>> getInstalledApps({
    bool includeSystem = false,
  }) async {
    if (!Platform.isAndroid) return [];
    try {
      final result = await _channel.invokeMethod<List>('getInstalledApps', {
        'includeSystem': includeSystem,
      });
      if (result == null) return [];
      return result
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } on PlatformException catch (e) {
      throw BlockingChannelException('Failed to get installed apps: $e');
    }
  }

  /// Check if usage stats permission is granted (Android).
  static Future<bool> hasUsageStatsPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      final result =
          await _channel.invokeMethod<bool>('hasUsageStatsPermission');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Check if overlay permission is granted (Android).
  static Future<bool> hasOverlayPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      final result = await _channel.invokeMethod<bool>('hasOverlayPermission');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  // ─── Cross-Platform ────────────────────────────────────────────────

  /// Apply blocking for a vault.
  /// iOS: applies ManagedSettings shields (reads stored FamilyActivitySelection).
  /// Android: starts/updates the BlockingService foreground service.
  static Future<bool> applyBlocking(
    String vaultId, {
    List<String>? packageNames,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>('applyBlocking', {
        'vaultId': vaultId,
        if (packageNames != null) 'packageNames': packageNames,
      });
      return result ?? false;
    } on PlatformException catch (e) {
      throw BlockingChannelException('Failed to apply blocking: $e');
    }
  }

  /// Remove blocking for a vault.
  static Future<bool> removeBlocking(String vaultId) async {
    try {
      final result = await _channel.invokeMethod<bool>('removeBlocking', {
        'vaultId': vaultId,
      });
      return result ?? false;
    } on PlatformException catch (e) {
      throw BlockingChannelException('Failed to remove blocking: $e');
    }
  }

  /// Remove blocking for ALL vaults (emergency unlock).
  static Future<bool> removeAllBlocking() async {
    try {
      final result = await _channel.invokeMethod<bool>('removeAllBlocking');
      return result ?? false;
    } on PlatformException catch (e) {
      throw BlockingChannelException('Failed to remove all blocking: $e');
    }
  }

  /// Check if blocking service is active.
  static Future<bool> isBlockingActive() async {
    try {
      final result = await _channel.invokeMethod<bool>('isBlockingActive');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Get platform capabilities.
  /// Returns: { 'hasScreenTime': bool, 'iosVersion': int?, 'hasUsageStats': bool, 'hasOverlay': bool }
  static Future<Map<String, dynamic>> getPlatformCapabilities() async {
    try {
      final result =
          await _channel.invokeMethod<Map>('getPlatformCapabilities');
      if (result == null) return {};
      return result.map((k, v) => MapEntry(k.toString(), v));
    } on PlatformException {
      return {};
    }
  }
}

class BlockingChannelException implements Exception {
  final String message;
  BlockingChannelException(this.message);

  @override
  String toString() => 'BlockingChannelException: $message';
}
