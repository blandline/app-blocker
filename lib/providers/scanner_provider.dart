// lib/providers/scanner_provider.dart
// Riverpod provider for QR scanner state.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/vault.dart';
import '../services/vault_service.dart';
import '../utils/haptic_utils.dart';

// ─── State ────────────────────────────────────────────────────────

enum ScannerStatus {
  scanning,
  found,
  notMatched,
  error,
}

class ScannerState {
  final ScannerStatus status;
  final Vault? matchedVault;
  final String? errorMessage;
  final bool isTorchOn;
  final String? lastScannedPayload;

  const ScannerState({
    this.status = ScannerStatus.scanning,
    this.matchedVault,
    this.errorMessage,
    this.isTorchOn = false,
    this.lastScannedPayload,
  });

  ScannerState copyWith({
    ScannerStatus? status,
    Vault? matchedVault,
    String? errorMessage,
    bool? isTorchOn,
    String? lastScannedPayload,
  }) =>
      ScannerState(
        status: status ?? this.status,
        matchedVault: matchedVault ?? this.matchedVault,
        errorMessage: errorMessage ?? this.errorMessage,
        isTorchOn: isTorchOn ?? this.isTorchOn,
        lastScannedPayload: lastScannedPayload ?? this.lastScannedPayload,
      );
}

// ─── Notifier ─────────────────────────────────────────────────────

class ScannerNotifier extends StateNotifier<ScannerState> {
  final String? targetVaultId;
  DateTime? _lastScanTime;

  ScannerNotifier({this.targetVaultId}) : super(const ScannerState());

  Future<void> processScannedPayload(String payload) async {
    // Debounce: ignore rapid re-scans
    final now = DateTime.now();
    if (_lastScanTime != null &&
        now.difference(_lastScanTime!).inMilliseconds < 800) {
      return;
    }
    _lastScanTime = now;

    if (state.status == ScannerStatus.found) return;

    state = state.copyWith(lastScannedPayload: payload);

    // Look up matching vault
    final matched = await VaultService.findVaultForQrPayload(payload);

    if (matched == null) {
      await HapticUtils.error();
      state = state.copyWith(
        status: ScannerStatus.notMatched,
        errorMessage: 'QR code does not match any vault.',
      );
      // Reset after a short delay
      await Future<void>.delayed(const Duration(seconds: 2));
      if (mounted) {
        state = state.copyWith(status: ScannerStatus.scanning);
      }
      return;
    }

    // If targeting a specific vault, verify it matches
    if (targetVaultId != null && matched.id != targetVaultId) {
      await HapticUtils.error();
      state = state.copyWith(
        status: ScannerStatus.notMatched,
        errorMessage: 'QR code belongs to a different vault.',
      );
      await Future<void>.delayed(const Duration(seconds: 2));
      if (mounted) {
        state = state.copyWith(status: ScannerStatus.scanning);
      }
      return;
    }

    // Also handle vault-specific attempt tracking
    if (targetVaultId != null) {
      final vault = VaultService.getVault(targetVaultId!);
      if (vault != null && vault.isLockedOut) {
        await HapticUtils.error();
        state = state.copyWith(
          status: ScannerStatus.error,
          errorMessage:
              'Too many failed attempts. Vault locked for 24 hours.',
        );
        return;
      }
    }

    // Success!
    HapticUtils.success();
    state = state.copyWith(
      status: ScannerStatus.found,
      matchedVault: matched,
    );
  }

  void toggleTorch() {
    state = state.copyWith(isTorchOn: !state.isTorchOn);
  }

  void reset() {
    _lastScanTime = null;
    state = const ScannerState();
  }
}

// ─── Provider ─────────────────────────────────────────────────────

// Family provider so each scanner instance can target a specific vault
final scannerProvider = StateNotifierProvider.family<ScannerNotifier,
    ScannerState, String?>((ref, targetVaultId) {
  return ScannerNotifier(targetVaultId: targetVaultId);
});
