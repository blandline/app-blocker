// lib/providers/vault_provider.dart
// Riverpod providers for vault state management.

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../models/vault.dart';
import '../services/vault_service.dart';
import '../services/storage_service.dart';

// ─── Vault List Provider ───────────────────────────────────────────

class VaultNotifier extends ChangeNotifier {
  List<Vault> _vaults = [];

  List<Vault> get vaults => _vaults;

  VaultNotifier() {
    _load();
    // Listen to Hive box changes for reactive updates
    StorageService.vaultsBox.listenable().addListener(_load);
  }

  void _load() {
    _vaults = VaultService.getAllVaults();
    notifyListeners();
  }

  Future<Vault> createVault({
    required String name,
    required int iconCodePoint,
    required int colorValue,
  }) async {
    final vault = await VaultService.createVault(
      name: name,
      iconCodePoint: iconCodePoint,
      colorValue: colorValue,
    );
    _load();
    return vault;
  }

  Future<void> deleteVault(String vaultId) async {
    await VaultService.deleteVault(vaultId);
    _load();
  }

  Future<void> refresh() async {
    _load();
  }
}

final vaultNotifierProvider = ChangeNotifierProvider<VaultNotifier>((ref) {
  return VaultNotifier();
});

final vaultsProvider = Provider<List<Vault>>((ref) {
  return ref.watch(vaultNotifierProvider).vaults;
});

// ─── Single Vault Provider ─────────────────────────────────────────

final vaultProvider = Provider.family<Vault?, String>((ref, vaultId) {
  ref.watch(vaultNotifierProvider);
  return VaultService.getVault(vaultId);
});

// ─── Locked Vaults Provider ────────────────────────────────────────

final lockedVaultsProvider = Provider<List<Vault>>((ref) {
  final vaults = ref.watch(vaultsProvider);
  return vaults.where((v) => v.isLocked).toList();
});
