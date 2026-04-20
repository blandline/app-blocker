// lib/screens/home/home_screen.dart
// Main home screen with vault list and FAB.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../providers/vault_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/vault_card.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/glass_app_bar.dart';
import '../vault_detail/vault_detail_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vaults = ref.watch(vaultsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: QRBrickTheme.backgroundGradient(dark: isDark),
        ),
        child: CustomScrollView(
          slivers: [
            SliverGlassAppBar(
              title: 'QRBrick',
              actions: [
                IconButton(
                  icon: Icon(
                    isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                    color: isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                  ),
                  onPressed: () => ref.read(themeProvider.notifier).toggle(),
                ),
                IconButton(
                  icon: Icon(
                    Icons.bar_chart_rounded,
                    color: isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                  ),
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.stats),
                ),
                IconButton(
                  icon: Icon(
                    Icons.settings_rounded,
                    color: isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                  ),
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.settings),
                ),
              ],
            ),

            if (vaults.isEmpty)
              SliverFillRemaining(
                child: _EmptyState(onCreateTap: () => _showCreateVaultSheet(context, ref)),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.only(top: 12, bottom: 120),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) {
                      final vault = vaults[i];
                      return VaultCard(
                        vault: vault,
                        onTap: () => Navigator.of(context).pushNamed(
                          AppRoutes.vaultDetail,
                          arguments: vault.id,
                        ),
                        onDelete: () => ref
                            .read(vaultNotifierProvider)
                            .deleteVault(vault.id),
                      );
                    },
                    childCount: vaults.length,
                  ),
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateVaultSheet(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Vault'),
      ),
    );
  }

  void _showCreateVaultSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CreateVaultSheet(ref: ref),
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final VoidCallback onCreateTap;

  const _EmptyState({required this.onCreateTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: QRBrickTheme.darkAccent.withAlpha(20),
                shape: BoxShape.circle,
                border: Border.all(
                  color: QRBrickTheme.darkAccent.withAlpha(50),
                  width: 2,
                ),
              ),
              child: const Icon(
                Icons.lock_open_rounded,
                size: 44,
                color: QRBrickTheme.darkAccent,
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'No vaults yet',
              style: QRBrickTheme.titleLarge(
                isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Create a vault, pick the apps you want to block, and print your QR key.',
              textAlign: TextAlign.center,
              style: QRBrickTheme.bodyMedium(
                isDark
                    ? QRBrickTheme.darkTextSecondary
                    : QRBrickTheme.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: onCreateTap,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create First Vault'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Create Vault Bottom Sheet ────────────────────────────────────

class _CreateVaultSheet extends StatefulWidget {
  final WidgetRef ref;

  const _CreateVaultSheet({required this.ref});

  @override
  State<_CreateVaultSheet> createState() => _CreateVaultSheetState();
}

class _CreateVaultSheetState extends State<_CreateVaultSheet> {
  final _nameController = TextEditingController();
  int _selectedIconIndex = 0;
  int _selectedColorIndex = 0;
  bool _isCreating = false;

  static const _icons = [
    Icons.smartphone_rounded,
    Icons.videocam_rounded,
    Icons.sports_esports_rounded,
    Icons.shopping_bag_rounded,
    Icons.newspaper_rounded,
    Icons.chat_bubble_rounded,
    Icons.music_note_rounded,
    Icons.school_rounded,
  ];

  static const _colors = [
    Color(0xFF00D4FF),
    Color(0xFF7B5EA7),
    Color(0xFF2ED573),
    Color(0xFFFF4757),
    Color(0xFFFFB142),
    Color(0xFF1E90FF),
    Color(0xFFFF6B9D),
    Color(0xFF00D2D3),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_nameController.text.trim().isEmpty) return;
    setState(() => _isCreating = true);

    final vault = await widget.ref.read(vaultNotifierProvider).createVault(
          name: _nameController.text.trim(),
          iconCodePoint: _icons[_selectedIconIndex].codePoint,
          colorValue: _colors[_selectedColorIndex].value,
        );

    if (mounted) {
      Navigator.pop(context);
      Navigator.of(context).pushNamed(
        AppRoutes.vaultDetail,
        arguments: vault.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24, 20, 24,
        MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: (isDark ? Colors.white : Colors.black).withAlpha(40),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 24),

          Text('New Vault', style: QRBrickTheme.titleLarge(
            isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
          )),
          const SizedBox(height: 20),

          TextField(
            controller: _nameController,
            autofocus: true,
            maxLength: 30,
            decoration: const InputDecoration(
              hintText: 'Vault name (e.g. "Social Media")',
              counterText: '',
            ),
          ),
          const SizedBox(height: 20),

          // Icon picker
          Text('Icon', style: QRBrickTheme.labelLarge(
            isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
          )),
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _icons.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final selected = i == _selectedIconIndex;
                final color = _colors[_selectedColorIndex];
                return GestureDetector(
                  onTap: () => setState(() => _selectedIconIndex = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: selected
                          ? color.withAlpha(40)
                          : (isDark ? Colors.white.withAlpha(15) : Colors.black.withAlpha(8)),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? color : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      _icons[i],
                      color: selected ? color : (isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary),
                      size: 22,
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // Color picker
          Text('Color', style: QRBrickTheme.labelLarge(
            isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
          )),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _colors.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final selected = i == _selectedColorIndex;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColorIndex = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _colors[i],
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? (isDark ? Colors.white : Colors.black)
                            : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: selected
                        ? const Icon(Icons.check, color: Colors.white, size: 16)
                        : null,
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 28),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isCreating ? null : _create,
              child: _isCreating
                  ? const SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Text('Create Vault'),
            ),
          ),
        ],
      ),
    );
  }
}
