// test/unit/qr_service_test.dart
// Tests for QR payload format validation.

import 'package:flutter_test/flutter_test.dart';
import 'package:qrbrick/services/qr_service.dart';
import 'package:qrbrick/config/constants.dart';

void main() {
  group('QrService', () {
    test('isQrBrickPayload returns true for valid payload', () {
      // 64-char hex hash
      const validHash = 'a1b2c3d4e5f6' * 5 + 'a1b2c3d4'; // 64 chars
      final payload = '${AppConstants.qrPrefix}$validHash';
      expect(QrService.isQrBrickPayload(payload), isTrue);
    });

    test('isQrBrickPayload returns false for too-short hash', () {
      final payload = '${AppConstants.qrPrefix}abc123';
      expect(QrService.isQrBrickPayload(payload), isFalse);
    });

    test('isQrBrickPayload returns false for non-QRBrick URL', () {
      expect(
        QrService.isQrBrickPayload('https://example.com'),
        isFalse,
      );
    });

    test('isQrBrickPayload returns false for empty string', () {
      expect(QrService.isQrBrickPayload(''), isFalse);
    });

    test('qrDataFromHash produces correct format', () {
      const hash = 'abc123' * 10 + 'abcd'; // 64 chars
      final data = QrService.qrDataFromHash(hash);
      expect(data, equals('${AppConstants.qrPrefix}$hash'));
    });
  });
}
