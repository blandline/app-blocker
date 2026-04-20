// lib/services/permission_service.dart
// Orchestrates all permission requests across platforms.

import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import '../platform/blocking_channel.dart';

enum PermissionState {
  granted,
  denied,
  permanentlyDenied,
  notApplicable,
}

class PermissionResult {
  final bool camera;
  final bool blockingFeature;
  final String? blockingUnavailableReason;

  const PermissionResult({
    required this.camera,
    required this.blockingFeature,
    this.blockingUnavailableReason,
  });

  bool get allGranted => camera && blockingFeature;
}

class PermissionService {
  PermissionService._();

  // ─── Camera ───────────────────────────────────────────────────────

  static Future<PermissionState> checkCamera() async {
    final status = await Permission.camera.status;
    if (status.isGranted) return PermissionState.granted;
    if (status.isPermanentlyDenied) return PermissionState.permanentlyDenied;
    return PermissionState.denied;
  }

  static Future<PermissionState> requestCamera() async {
    final status = await Permission.camera.request();
    if (status.isGranted) return PermissionState.granted;
    if (status.isPermanentlyDenied) return PermissionState.permanentlyDenied;
    return PermissionState.denied;
  }

  // ─── Platform Blocking ────────────────────────────────────────────

  static Future<PermissionState> checkBlockingPermission() async {
    if (Platform.isIOS) {
      final authorized = await BlockingChannel.isScreenTimeAuthorized();
      return authorized ? PermissionState.granted : PermissionState.denied;
    }

    if (Platform.isAndroid) {
      final usageStats = await BlockingChannel.hasUsageStatsPermission();
      final overlay = await BlockingChannel.hasOverlayPermission();
      if (usageStats && overlay) return PermissionState.granted;
      return PermissionState.denied;
    }

    return PermissionState.notApplicable;
  }

  static Future<PermissionState> requestBlockingPermission() async {
    if (Platform.isIOS) {
      final result = await BlockingChannel.requestScreenTimeAuth();
      switch (result) {
        case 'authorized':
          return PermissionState.granted;
        case 'not_available':
          return PermissionState.notApplicable;
        default:
          return PermissionState.denied;
      }
    }

    if (Platform.isAndroid) {
      if (!await BlockingChannel.hasUsageStatsPermission()) {
        await BlockingChannel.requestUsageStatsPermission();
      }
      if (!await BlockingChannel.hasOverlayPermission()) {
        await BlockingChannel.requestOverlayPermission();
      }
      return checkBlockingPermission();
    }

    return PermissionState.notApplicable;
  }

  // ─── Full Check ───────────────────────────────────────────────────

  static Future<PermissionResult> checkAll() async {
    final camera = await checkCamera();
    final blocking = await checkBlockingPermission();

    String? reason;
    if (Platform.isIOS && blocking == PermissionState.notApplicable) {
      reason = 'Screen Time requires iOS 16 or later.';
    }

    return PermissionResult(
      camera: camera == PermissionState.granted,
      blockingFeature: blocking == PermissionState.granted ||
          blocking == PermissionState.notApplicable,
      blockingUnavailableReason: reason,
    );
  }

  /// Open app settings (for when permissions are permanently denied).
  static Future<void> openSettings() async {
    await openAppSettings();
  }
}
