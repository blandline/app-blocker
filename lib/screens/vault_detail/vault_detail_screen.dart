// lib/screens/vault_detail/vault_detail_screen.dart
// Vault configuration, app selection, QR preview, and lock control.

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/vault.dart';
import '../../providers/vault_provider.dart';
import '../../providers/blocking_provider.dart';
import '../../services/vault_service.dart';
import '../../services/blocking_service.dart';
import '../../services/qr_service.dart';
import '../../utils/haptic_utils.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/glass_app_bar.dart';
import '../../widgets/lock_button.dart';

class VaultDetailScreen extends ConsumerStatefulWidget {
  final String vaultId;

  const VaultDetailScreen({super.key, required this.vaultId});

  @override
  ConsumerState<VaultDetailScreen> createState() => _VaultDetailScreenState();
}

class _VaultDetailScreenState extends ConsumerState<VaultDetailScreen> {
  String? _qrData;

  @override
  void initState() {
    super.initState();
    _loadQrData();
  }

  Future<void> _loadQrData() async {
    final vault = VaultService.getVault(widget.vaultId);
    if (vault != null) {
      final data = await QrService.generateQrData(vault);
      if (mounted) setState(() => _qrData = data);
    }
  }

  Future<void> _handleLock(Vault vault) async {
    if (!vault.hasSelection) {
      _showSnack('Please select apps to block first.');
      return;
    }

    // Check capability
    final capability = await BlockingService.checkCapability();
    if (capability == BlockingCapability.notSupported) {
      _showDialog(
        'Blocking Not Available',
        Platform.isIOS
            ? 'Screen Time blocking requires iOS 16 or later.'
            : 'App blocking is not supported on this device.',
      );
      return;
    }

    if (capability == BlockingCapability.needsPermission) {
      _showDialog(
        'Permission Required',
        Platform.isIOS
            ? 'QRBrick needs Screen Time permission. Tap to enable.'
            : 'Usage Stats and Overlay permissions are required.',
        action: 'Enable',
        onAction: () async {
          Navigator.pop(context);
          await BlockingService.requestPermissions();
        },
      );
      return;
    }

    // Confirm lock
    final confirmed = await _confirmLock(vault);
    if (!confirmed) return;

    HapticUtils.medium();
    final success = await ref.read(blockingProvider.notifier).lockVault(vault);

    if (success) {
      HapticUtils.lockConfirm();
      _showSnack('${vault.name} is locked 🔒');
    } else {
      final error = ref.read(blockingProvider).errorMessage;
      _showSnack(error ?? 'Failed to lock vault.');
    }
  }

  Future<void> _handleUnlock(Vault vault) async {
    if (vault.isLockedOut) {
      _showDialog(
        'Too Many Attempts',
        'You\'ve exceeded the maximum unlock attempts for this vault. '
        'Use Emergency Unlock in Settings if needed.',
      );
      return;
    }

    // Navigate to scanner
    Navigator.of(context).pushNamed(
      AppRoutes.scanner,
      arguments: {'targetVaultId': vault.id},
    ).then((_) {
      // Refresh after scanner returns
      ref.read(vaultNotifierProvider).refresh();
    });
  }

  Future<void> _openAppPicker(Vault vault) async {
    if (Platform.isIOS) {
      await BlockingService.openIOSAppPicker(vault.id);
      ref.read(vaultNotifierProvider).refresh();
    } else {
      Navigator.of(context).pushNamed(
        AppRoutes.appPicker,
        arguments: {
          'vaultId': vault.id,
          'selectedAppIds': vault.blockedAppIds,
        },
      ).then((_) => ref.read(vaultNotifierProvider).refresh());
    }
  }

  Future<bool> _confirmLock(Vault vault) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Lock vault?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${vault.blockedCount} items will be blocked.',
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'You\'ll need your printed QR code to unlock.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                if (vault.strictMode) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: QRBrickTheme.colorWarning.withAlpha(25),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.shield, size: 14, color: QRBrickTheme.colorWarning),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Strict Mode: ${3 - vault.unlockAttempts} attempts remaining.',
                            style: QRBrickTheme.bodySmall(QRBrickTheme.colorWarning),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: QRBrickTheme.colorLocked,
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                ),
                child: const Text('Lock'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showDialog(String title, String message, {String? action, VoidCallback? onAction}) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(action == null ? 'OK' : 'Cancel'),
          ),
          if (action != null)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                onAction?.call();
              },
              child: Text(action),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vault = ref.watch(vaultProvider(widget.vaultId));
    final blockingState = ref.watch(blockingProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (vault == null) {
      return const Scaffold(body: Center(child: Text('Vault not found')));
    }

    final color = Color(vault.colorValue);
    final icon = IconData(vault.iconCodePoint, fontFamily: 'MaterialIcons');

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: QRBrickTheme.backgroundGradient(dark: isDark),
        ),
        child: CustomScrollView(
          slivers: [
            SliverGlassAppBar(title: vault.name),

            SliverPadding(
              padding: const EdgeInsets.all(20),
              sliver: SliverList(
                delegate: SliverChildListDelegate([

                  // ─── Header ────────────────────────────────────────
                  _VaultHeader(vault: vault, color: color, icon: icon),
                  const SizedBox(height: 24),

                  // ─── Lock Button ───────────────────────────────────
                  LockButton(
                    isLocked: vault.isLocked,
                    isLoading: blockingState.isLoading,
                    onLock: () => _handleLock(vault),
                    onUnlock: () => _handleUnlock(vault),
                    disabled: !vault.hasSelection && !vault.isLocked,
                  ),
                  const SizedBox(height: 24),

                  // ─── Blocked Apps Section ──────────────────────────
                  _SectionHeader(
                    title: 'Blocked Apps',
                    action: vault.isLocked ? null : 'Edit',
                    onAction: vault.isLocked ? null : () => _openAppPicker(vault),
                  ),
                  const SizedBox(height: 10),
                  _BlockedAppsCard(vault: vault, isDark: isDark),
                  const SizedBox(height: 24),

                  // ─── QR Code Section ──────────────────────────────
                  _SectionHeader(
                    title: 'QR Key',
                    action: 'View & Print',
                    onAction: _qrData == null
                        ? null
                        : () => Navigator.of(context).pushNamed(
                              AppRoutes.qrGenerator,
                              arguments: vault.id,
                            ),
                  ),
                  const SizedBox(height: 10),
                  _QrPreviewCard(qrData: _qrData, vault: vault, isDark: isDark),
                  const SizedBox(height: 24),

                  // ─── Stats Card ───────────────────────────────────
                  _StatsCard(vault: vault, isDark: isDark),
                  const SizedBox(height: 24),

                  // ─── Strict Mode ──────────────────────────────────
                  _StrictModeSection(vault: vault, isDark: isDark),
                  const SizedBox(height: 60),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Sub-sections ─────────────────────────────────────────────────

class _VaultHeader extends StatelessWidget {
  final Vault vault;
  final Color color;
  final IconData icon;

  const _VaultHeader({required this.vault, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: color.withAlpha(30),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withAlpha(80), width: 1.5),
          ),
          child: Icon(icon, color: color, size: 32),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                vault.name,
                style: QRBrickTheme.titleLarge(
                  isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (vault.isLocked ? QRBrickTheme.colorLocked : QRBrickTheme.colorUnlocked)
                          .withAlpha(25),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          vault.isLocked ? Icons.lock : Icons.lock_open,
                          size: 11,
                          color: vault.isLocked
                              ? QRBrickTheme.colorLocked
                              : QRBrickTheme.colorUnlocked,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          vault.isLocked ? 'Locked' : 'Unlocked',
                          style: QRBrickTheme.labelSmall(
                            vault.isLocked
                                ? QRBrickTheme.colorLocked
                                : QRBrickTheme.colorUnlocked,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const _SectionHeader({required this.title, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: QRBrickTheme.titleSmall(
            isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Text(action!),
          ),
      ],
    );
  }
}

class _BlockedAppsCard extends StatelessWidget {
  final Vault vault;
  final bool isDark;

  const _BlockedAppsCard({required this.vault, required this.isDark});

  @override
  Widget build(BuildContext context) {
    if (!vault.hasSelection) {
      return GlassCard(
        child: Center(
          child: Text(
            'No apps selected. Tap "Edit" to choose.',
            style: QRBrickTheme.bodyMedium(
              isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final labels = vault.blockedAppLabels.isNotEmpty
        ? vault.blockedAppLabels
        : ['${vault.blockedCount} items selected'];

    return GlassCard(
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: labels.take(8).map((label) => Chip(label: Text(label))).toList()
          ..addAll(
            vault.blockedCount > 8
                ? [Chip(label: Text('+${vault.blockedCount - 8} more'))]
                : [],
          ),
      ),
    );
  }
}

class _QrPreviewCard extends StatelessWidget {
  final String? qrData;
  final Vault vault;
  final bool isDark;

  const _QrPreviewCard({this.qrData, required this.vault, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Row(
        children: [
          // QR thumbnail
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: qrData == null
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                : ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network('', errorBuilder: (_, __, ___) {
                      return Center(
                        child: Icon(
                          Icons.qr_code_rounded,
                          color: Colors.black,
                          size: 48,
                        ),
                      );
                    }),
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your QR Key',
                  style: QRBrickTheme.titleSmall(
                    isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Print this and store it somewhere inconvenient.',
                  style: QRBrickTheme.bodySmall(
                    isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  final Vault vault;
  final bool isDark;

  const _StatsCard({required this.vault, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final lastLocked = vault.lastLockedAt;
    final lastUnlocked = vault.lastUnlockedAt;

    return GlassCard(
      child: Row(
        children: [
          _StatItem(
            icon: Icons.lock_clock_rounded,
            label: 'Last locked',
            value: lastLocked == null
                ? 'Never'
                : _timeAgo(lastLocked),
            isDark: isDark,
          ),
          Container(width: 1, height: 40, color: (isDark ? Colors.white : Colors.black).withAlpha(20)),
          _StatItem(
            icon: Icons.lock_open_rounded,
            label: 'Last unlock',
            value: lastUnlocked == null
                ? 'Never'
                : _timeAgo(lastUnlocked),
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 20, color: isDark ? QRBrickTheme.darkAccent : QRBrickTheme.lightAccent),
          const SizedBox(height: 6),
          Text(
            value,
            style: QRBrickTheme.titleSmall(
              isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
            ),
          ),
          Text(
            label,
            style: QRBrickTheme.bodySmall(
              isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StrictModeSection extends StatelessWidget {
  final Vault vault;
  final bool isDark;

  const _StrictModeSection({required this.vault, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderColor: vault.strictMode
          ? QRBrickTheme.colorWarning.withAlpha(80)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.shield_rounded,
                color: vault.strictMode ? QRBrickTheme.colorWarning : (isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Strict Mode',
                      style: QRBrickTheme.titleSmall(
                        isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                      ),
                    ),
                    Text(
                      vault.strictMode
                          ? 'Max 3 unlock attempts. PIN-protected.'
                          : 'Limit unlock attempts to 3. PIN-protected settings.',
                      style: QRBrickTheme.bodySmall(
                        isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: vault.strictMode,
                onChanged: vault.isLocked
                    ? null
                    : (val) {
                        if (val) {
                          _showEnableStrictModeDialog(context, vault);
                        } else {
                          _showDisableStrictModeDialog(context, vault);
                        }
                      },
                activeColor: QRBrickTheme.colorWarning,
              ),
            ],
          ),
          if (vault.strictMode && vault.unlockAttempts > 0) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: vault.unlockAttempts / 3,
              backgroundColor: QRBrickTheme.colorWarning.withAlpha(25),
              color: QRBrickTheme.colorWarning,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 4),
            Text(
              '${vault.unlockAttempts}/3 attempts used',
              style: QRBrickTheme.bodySmall(QRBrickTheme.colorWarning),
            ),
          ],
        ],
      ),
    );
  }

  void _showEnableStrictModeDialog(BuildContext context, Vault vault) {
    final pinController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enable Strict Mode'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Set a PIN to protect strict mode settings. This PIN is separate from your QR unlock.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              decoration: const InputDecoration(hintText: '4-6 digit PIN'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (pinController.text.length < 4) return;
              await VaultService.enableStrictMode(vault.id, pinController.text);
              Navigator.pop(ctx);
            },
            child: const Text('Enable'),
          ),
        ],
      ),
    );
  }

  void _showDisableStrictModeDialog(BuildContext context, Vault vault) {
    final pinController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Disable Strict Mode'),
        content: TextField(
          controller: pinController,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          decoration: const InputDecoration(hintText: 'Enter your PIN'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final success = await VaultService.disableStrictMode(vault.id, pinController.text);
              Navigator.pop(ctx);
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Incorrect PIN.')),
                );
              }
            },
            child: const Text('Disable'),
          ),
        ],
      ),
    );
  }
}
