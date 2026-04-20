// lib/utils/hash_utils.dart
// Cryptographic utilities for QR code generation and verification.

import 'dart:convert';
import 'package:crypto/crypto.dart';

class HashUtils {
  HashUtils._();

  /// Generates the canonical QR payload for a vault.
  ///
  /// Format: `qrbrick:v1:<64-char-sha256-hex>`
  /// Hash input: SHA-256(deviceId + ":" + vaultId + ":" + salt)
  static String generateQrPayload({
    required String deviceId,
    required String vaultId,
    required String salt,
  }) {
    final hash = generateVaultHash(
      deviceId: deviceId,
      vaultId: vaultId,
      salt: salt,
    );
    return 'qrbrick:v1:$hash';
  }

  /// Generates the SHA-256 hash portion only.
  static String generateVaultHash({
    required String deviceId,
    required String vaultId,
    required String salt,
  }) {
    final input = '$deviceId:$vaultId:$salt';
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString(); // 64-char hex
  }

  /// Verifies a scanned QR payload against an expected hash.
  ///
  /// Uses constant-time comparison to prevent timing attacks.
  static bool verifyQrPayload({
    required String scannedPayload,
    required String expectedHash,
  }) {
    const prefix = 'qrbrick:v1:';
    if (!scannedPayload.startsWith(prefix)) return false;

    final scannedHash = scannedPayload.substring(prefix.length);
    return _constantTimeEquals(scannedHash, expectedHash);
  }

  /// Hashes a PIN for strict mode storage.
  static String hashPin(String pin) {
    final bytes = utf8.encode(pin);
    return sha256.convert(bytes).toString();
  }

  /// Verifies a PIN against a stored hash.
  static bool verifyPin(String pin, String storedHash) {
    return _constantTimeEquals(hashPin(pin), storedHash);
  }

  /// Constant-time string comparison to prevent timing attacks.
  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }
}
