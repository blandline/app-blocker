// lib/services/device_service.dart
// Provides a stable, persistent device identifier.

import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'storage_service.dart';

class DeviceService {
  DeviceService._();

  static final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  /// Returns a stable device ID, caching it in Hive on first call.
  static Future<String> getDeviceId() async {
    // Check cache first
    final cached = StorageService.storedDeviceId;
    if (cached != null && cached.isNotEmpty) return cached;

    final id = await _fetchDeviceId();

    // Persist for stability across updates
    await StorageService.setDeviceId(id);
    return id;
  }

  static Future<String> _fetchDeviceId() async {
    try {
      if (Platform.isIOS) {
        final info = await _deviceInfo.iosInfo;
        // identifierForVendor is stable within a vendor across installs
        return info.identifierForVendor ?? _fallbackId();
      } else if (Platform.isAndroid) {
        final info = await _deviceInfo.androidInfo;
        // androidId is stable (may reset on factory reset)
        return info.id.isNotEmpty ? info.id : _fallbackId();
      }
    } catch (_) {
      // Fall through to fallback
    }
    return _fallbackId();
  }

  static String _fallbackId() {
    // Generate a UUID v4 as a last resort — persisted in Hive
    // so it's consistent across app restarts
    return 'fallback-${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Returns basic device info for display.
  static Future<Map<String, String>> getDeviceInfo() async {
    try {
      if (Platform.isIOS) {
        final info = await _deviceInfo.iosInfo;
        return {
          'model': info.model,
          'systemVersion': info.systemVersion,
          'name': info.name,
        };
      } else if (Platform.isAndroid) {
        final info = await _deviceInfo.androidInfo;
        return {
          'model': info.model,
          'systemVersion': 'Android ${info.version.release}',
          'manufacturer': info.manufacturer,
        };
      }
    } catch (_) {}
    return {'model': 'Unknown', 'systemVersion': 'Unknown'};
  }
}
