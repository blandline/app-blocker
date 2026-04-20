// lib/providers/blocking_provider.dart
// Riverpod provider for blocking/lock state.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/vault.dart';
import '../services/blocking_service.dart';
import '../services/vault_service.dart';
import 'vault_provider.dart';

// ─── State ────────────────────────────────────────────────────────

class BlockingState {
  final bool isLoading;
  final String? errorMessage;
  final String? lastLockedVaultId;
  final String? lastUnlockedVaultId;

  const BlockingState({
    this.isLoading = false,
    this.errorMessage,
    this.lastLockedVaultId,
    this.lastUnlockedVaultId,
  });

  BlockingState copyWith({
    bool? isLoading,
    String? errorMessage,
    String? lastLockedVaultId,
    String? lastUnlockedVaultId,
    bool clearError = false,
    bool clearLast = false,
  }) =>
      BlockingState(
        isLoading: isLoading ?? this.isLoading,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        lastLockedVaultId:
            clearLast ? null : (lastLockedVaultId ?? this.lastLockedVaultId),
        lastUnlockedVaultId:
            clearLast ? null : (lastUnlockedVaultId ?? this.lastUnlockedVaultId),
      );
}

// ─── Notifier ─────────────────────────────────────────────────────

class BlockingNotifier extends StateNotifier<BlockingState> {
  final Ref _ref;

  BlockingNotifier(this._ref) : super(const BlockingState());

  Future<bool> lockVault(Vault vault) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final success = await BlockingService.lockVault(vault);
      if (success) {
        state = state.copyWith(
          isLoading: false,
          lastLockedVaultId: vault.id,
        );
        _ref.read(vaultNotifierProvider).refresh();
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to lock vault. Check permissions.',
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  Future<bool> unlockVault(Vault vault) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final success = await BlockingService.unlockVault(vault);
      if (success) {
        state = state.copyWith(
          isLoading: false,
          lastUnlockedVaultId: vault.id,
        );
        _ref.read(vaultNotifierProvider).refresh();
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to unlock vault.',
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  Future<void> emergencyUnlockAll() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await BlockingService.emergencyUnlockAll();
      state = const BlockingState();
      _ref.read(vaultNotifierProvider).refresh();
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

// ─── Providers ────────────────────────────────────────────────────

final blockingProvider =
    StateNotifierProvider<BlockingNotifier, BlockingState>((ref) {
  return BlockingNotifier(ref);
});

// ─── Capability Provider ──────────────────────────────────────────

final blockingCapabilityProvider = FutureProvider<BlockingCapability>((ref) {
  return BlockingService.checkCapability();
});
