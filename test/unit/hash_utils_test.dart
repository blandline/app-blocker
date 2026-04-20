// test/unit/hash_utils_test.dart
// Tests for QR code hashing and verification.

import 'package:flutter_test/flutter_test.dart';
import 'package:qrbrick/utils/hash_utils.dart';

void main() {
  group('HashUtils', () {
    const deviceId = 'test-device-id-abc123';
    const vaultId = 'vault-uuid-def456';
    const salt = 'random-salt-ghi789';

    test('generateVaultHash returns 64-char hex string', () {
      final hash = HashUtils.generateVaultHash(
        deviceId: deviceId,
        vaultId: vaultId,
        salt: salt,
      );
      expect(hash.length, equals(64));
      expect(RegExp(r'^[0-9a-f]+$').hasMatch(hash), isTrue);
    });

    test('generateQrPayload starts with correct prefix', () {
      final payload = HashUtils.generateQrPayload(
        deviceId: deviceId,
        vaultId: vaultId,
        salt: salt,
      );
      expect(payload.startsWith('qrbrick:v1:'), isTrue);
      expect(payload.length, equals(75)); // prefix(11) + hash(64)
    });

    test('verifyQrPayload returns true for matching payload', () {
      final hash = HashUtils.generateVaultHash(
        deviceId: deviceId,
        vaultId: vaultId,
        salt: salt,
      );
      final payload = HashUtils.generateQrPayload(
        deviceId: deviceId,
        vaultId: vaultId,
        salt: salt,
      );
      expect(
        HashUtils.verifyQrPayload(scannedPayload: payload, expectedHash: hash),
        isTrue,
      );
    });

    test('verifyQrPayload returns false for wrong payload', () {
      final hash = HashUtils.generateVaultHash(
        deviceId: deviceId,
        vaultId: vaultId,
        salt: salt,
      );
      expect(
        HashUtils.verifyQrPayload(
          scannedPayload: 'qrbrick:v1:wronghash${'0' * 53}',
          expectedHash: hash,
        ),
        isFalse,
      );
    });

    test('verifyQrPayload rejects non-QRBrick payloads', () {
      const hash = 'a' * 64;
      expect(
        HashUtils.verifyQrPayload(
          scannedPayload: 'https://example.com/qr?code=abc',
          expectedHash: hash,
        ),
        isFalse,
      );
    });

    test('hash is deterministic (same input = same output)', () {
      final hash1 = HashUtils.generateVaultHash(
        deviceId: deviceId,
        vaultId: vaultId,
        salt: salt,
      );
      final hash2 = HashUtils.generateVaultHash(
        deviceId: deviceId,
        vaultId: vaultId,
        salt: salt,
      );
      expect(hash1, equals(hash2));
    });

    test('different inputs produce different hashes', () {
      final hash1 = HashUtils.generateVaultHash(
        deviceId: deviceId,
        vaultId: vaultId,
        salt: salt,
      );
      final hash2 = HashUtils.generateVaultHash(
        deviceId: 'different-device',
        vaultId: vaultId,
        salt: salt,
      );
      expect(hash1, isNot(equals(hash2)));
    });

    test('hashPin returns 64-char hex string', () {
      final hash = HashUtils.hashPin('1234');
      expect(hash.length, equals(64));
    });

    test('verifyPin returns true for correct pin', () {
      const pin = '9876';
      final hash = HashUtils.hashPin(pin);
      expect(HashUtils.verifyPin(pin, hash), isTrue);
    });

    test('verifyPin returns false for wrong pin', () {
      const pin = '1234';
      const wrongPin = '5678';
      final hash = HashUtils.hashPin(pin);
      expect(HashUtils.verifyPin(wrongPin, hash), isFalse);
    });
  });
}
