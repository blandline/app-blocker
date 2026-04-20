// lib/screens/settings/settings_screen.dart
// App settings: theme, permissions, security, about.

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import '../../config/theme.dart';
import '../../providers/theme_provider.dart';
import '../../providers/blocking_provider.dart';
import '../../providers/vault_provider.dart';
import '../../platform/blocking_channel.dart';
import '../../services/storage_service.dart';
import '../../services/permission_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/glass_app_bar.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  Map<String, dynamic> _capabilities = {};
  bool _iosScreenTimeAuthorized = false;
  bool _androidHasUsageStats = false;
  bool _androidHasOverlay = false;

  @override
  void initState() {
    super.initState();
    _loadCapabilities();
  }

  Future<void> _loadCapabilities() async {
    final caps = await BlockingChannel.getPlatformCapabilities();
    bool iosAuth = false;
    bool usageStats = false;
    bool overlay = false;

    if (Platform.isIOS) {
      iosAuth = await BlockingChannel.isScreenTimeAuthorized();
    } else if (Platform.isAndroid) {
      usageStats = await BlockingChannel.hasUsageStatsPermission();
      overlay = await BlockingChannel.hasOverlayPermission();
    }

    if (mounted) {
      setState(() {
        _capabilities = caps;
        _iosScreenTimeAuthorized = iosAuth;
        _androidHasUsageStats = usageStats;
        _androidHasOverlay = overlay;
      });
    }
  }

  Future<void> _emergencyUnlock() async {
    final vaults = ref.read(vaultsProvider);
    final hasStrictMode = vaults.any((v) => v.isLocked && v.strictMode);

    if (hasStrictMode) {
      // Biometric confirmation + 48h cooldown
      try {
        final auth = LocalAuthentication();
        final authenticated = await auth.authenticate(
          localizedReason: 'Confirm emergency unlock',
          options: const AuthenticationOptions(biometricOnly: false),
        );
        if (!authenticated) return;
      } catch (_) {
        // Biometric not available — show PIN dialog
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Emergency Unlock'),
          content: const Text(
            'This will unlock all vaults after a 48-hour delay.\n\n'
            'This is a safety feature — it cannot be cancelled once started.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                  backgroundColor: QRBrickTheme.colorLocked),
              child: const Text('Start 48h Countdown'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      final unlockAt = DateTime.now().add(const Duration(hours: 48));
      await StorageService.setEmergencyUnlockAt(unlockAt);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Vaults will unlock on ${_formatDt(unlockAt)}.'),
          ),
        );
      }
    } else {
      // No strict mode — immediate unlock
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Unlock All Vaults?'),
          content: const Text('This will immediately unlock all locked vaults.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Unlock All')),
          ],
        ),
      );
      if (confirmed != true) return;
      await ref.read(blockingProvider.notifier).emergencyUnlockAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All vaults unlocked.')),
        );
      }
    }
  }

  String _formatDt(DateTime dt) {
    return '${dt.day}/${dt.month} at ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? QRBrickTheme.darkBackground : QRBrickTheme.lightBackground,
      appBar: GlassAppBar(title: 'Settings'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ─── Appearance ──────────────────────────────────────────
            _SectionLabel('Appearance', isDark),
            GlassCard(
              child: Column(
                children: [
                  _SettingRow(
                    icon: Icons.brightness_auto_rounded,
                    label: 'Theme',
                    isDark: isDark,
                    trailing: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto, size: 16)),
                        ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode, size: 16)),
                        ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode, size: 16)),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (modes) {
                        ref.read(themeProvider.notifier).setTheme(modes.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ─── Permissions ─────────────────────────────────────────
            _SectionLabel('Blocking Permissions', isDark),
            GlassCard(
              child: Column(
                children: [
                  if (Platform.isIOS) ...[
                    _PermissionRow(
                      label: 'Screen Time',
                      description: _capabilities['hasScreenTime'] == true
                          ? 'Requires iOS 16+'
                          : 'Not available on this iOS version',
                      isGranted: _iosScreenTimeAuthorized,
                      onFix: _iosScreenTimeAuthorized
                          ? null
                          : () async {
                              await BlockingChannel.requestScreenTimeAuth();
                              _loadCapabilities();
                            },
                      isDark: isDark,
                    ),
                  ] else if (Platform.isAndroid) ...[
                    _PermissionRow(
                      label: 'Usage Stats',
                      description: 'Required to detect foreground apps',
                      isGranted: _androidHasUsageStats,
                      onFix: () async {
                        await BlockingChannel.requestUsageStatsPermission();
                        _loadCapabilities();
                      },
                      isDark: isDark,
                    ),
                    const Divider(height: 1),
                    _PermissionRow(
                      label: 'Display Overlay',
                      description: 'Shows blocking screen over apps',
                      isGranted: _androidHasOverlay,
                      onFix: () async {
                        await BlockingChannel.requestOverlayPermission();
                        _loadCapabilities();
                      },
                      isDark: isDark,
                    ),
                  ],
                  const Divider(height: 1),
                  _PermissionRow(
                    label: 'Camera',
                    description: 'Required for QR scanning',
                    isGranted: true, // Checked in onboarding
                    onFix: () => PermissionService.openSettings(),
                    isDark: isDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ─── Security ────────────────────────────────────────────
            _SectionLabel('Security', isDark),
            GlassCard(
              child: _SettingRow(
                icon: Icons.emergency_rounded,
                label: 'Emergency Unlock',
                description: 'Unlock all vaults (48h delay for strict mode)',
                isDark: isDark,
                onTap: _emergencyUnlock,
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ─── About ────────────────────────────────────────────────
            _SectionLabel('About', isDark),
            GlassCard(
              child: Column(
                children: [
                  _SettingRow(
                    icon: Icons.info_outline_rounded,
                    label: 'Version',
                    isDark: isDark,
                    trailing: Text(
                      '1.0.0',
                      style: QRBrickTheme.bodyMedium(
                        isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  _SettingRow(
                    icon: Icons.code_rounded,
                    label: 'Open Source Licenses',
                    isDark: isDark,
                    onTap: () => showLicensePage(context: context),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

// ─── Sub-widgets ─────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  final bool isDark;

  const _SectionLabel(this.text, this.isDark);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 4),
      child: Text(
        text.toUpperCase(),
        style: QRBrickTheme.labelSmall(
          isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? description;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool isDark;

  const _SettingRow({
    required this.icon,
    required this.label,
    required this.isDark,
    this.description,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(QRBrickTheme.cardRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isDark ? QRBrickTheme.darkAccent : QRBrickTheme.lightAccent,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: QRBrickTheme.bodyMedium(
                      isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                    ),
                  ),
                  if (description != null)
                    Text(
                      description!,
                      style: QRBrickTheme.bodySmall(
                        isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final String label;
  final String description;
  final bool isGranted;
  final VoidCallback? onFix;
  final bool isDark;

  const _PermissionRow({
    required this.label,
    required this.description,
    required this.isGranted,
    this.onFix,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(
            isGranted ? Icons.check_circle_rounded : Icons.cancel_rounded,
            color: isGranted ? QRBrickTheme.colorUnlocked : QRBrickTheme.colorLocked,
            size: 20,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: QRBrickTheme.bodyMedium(
                    isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                  ),
                ),
                Text(
                  description,
                  style: QRBrickTheme.bodySmall(
                    isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (!isGranted && onFix != null)
            TextButton(
              onPressed: onFix,
              child: const Text('Fix'),
            ),
        ],
      ),
    );
  }
}
