// lib/services/qr_service.dart
// QR code generation and image rendering.

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../config/constants.dart';
import '../models/vault.dart';
import '../utils/hash_utils.dart';
import 'device_service.dart';

class QrService {
  QrService._();

  /// Generates the QR payload string for a vault.
  static Future<String> generateQrData(Vault vault) async {
    final deviceId = await DeviceService.getDeviceId();
    return HashUtils.generateQrPayload(
      deviceId: deviceId,
      vaultId: vault.id,
      salt: vault.salt,
    );
  }

  /// Returns the QR payload if already computed (fast path).
  static String qrDataFromHash(String qrHash) =>
      '${AppConstants.qrPrefix}$qrHash';

  /// Renders the QR code to raw PNG bytes for PDF/sharing.
  static Future<Uint8List> renderQrToPng({
    required String data,
    required double size,
    Color foregroundColor = const Color(0xFF000000),
    Color backgroundColor = const Color(0xFFFFFFFF),
  }) async {
    final painter = QrPainter(
      data: data,
      version: QrVersions.auto,
      gapless: true,
      color: foregroundColor,
      emptyColor: backgroundColor,
    );

    final image = await painter.toImage(size);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  /// Validates a scanned QR string has the expected QRBrick prefix.
  static bool isQrBrickPayload(String payload) {
    return payload.startsWith(AppConstants.qrPrefix) &&
        payload.length == AppConstants.qrPrefix.length + 64;
  }
}
