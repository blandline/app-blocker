// lib/widgets/vault_card.dart
// Home screen vault card with glassmorphism and lock indicator.

import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/vault.dart';
import 'glass_card.dart';

class VaultCard extends StatelessWidget {
  final Vault vault;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const VaultCard({
    super.key,
    required this.vault,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final color = Color(vault.colorValue);
    final icon = IconData(vault.iconCodePoint, fontFamily: 'MaterialIcons');
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dismissible(
      key: Key(vault.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        if (vault.isLocked) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unlock the vault before deleting.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return false;
        }
        return await _confirmDelete(context) ?? false;
      },
      onDismissed: (_) => onDelete?.call(),
      background: _buildDeleteBackground(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        child: GlassCard(
          onTap: onTap,
          padding: const EdgeInsets.all(16),
          borderColor: vault.isLocked ? QRBrickTheme.colorLocked.withAlpha(80) : null,
          child: Row(
            children: [
              // ─── Icon ───────────────────────────────────
              _VaultIcon(icon: icon, color: color, isLocked: vault.isLocked),
              const SizedBox(width: 16),

              // ─── Info ───────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vault.name,
                      style: QRBrickTheme.titleSmall(
                        isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _buildAppCountBadge(context),
                        if (vault.strictMode) ...[
                          const SizedBox(width: 8),
                          _buildStrictBadge(context),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // ─── Lock Status ─────────────────────────────
              _LockIndicator(isLocked: vault.isLocked),

              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: isDark
                    ? QRBrickTheme.darkTextSecondary
                    : QRBrickTheme.lightTextSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppCountBadge(BuildContext context) {
    final count = vault.blockedCount;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = count == 0 ? 'No apps' : '$count app${count == 1 ? '' : 's'}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: (isDark ? Colors.white : Colors.black).withAlpha(20),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: QRBrickTheme.labelSmall(
          isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
        ),
      ),
    );
  }

  Widget _buildStrictBadge(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: QRBrickTheme.colorWarning.withAlpha(30),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.shield_outlined,
              size: 10, color: QRBrickTheme.colorWarning),
          const SizedBox(width: 3),
          Text(
            'Strict',
            style: QRBrickTheme.labelSmall(QRBrickTheme.colorWarning),
          ),
        ],
      ),
    );
  }

  Widget _buildDeleteBackground(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      decoration: BoxDecoration(
        color: QRBrickTheme.colorLocked.withAlpha(200),
        borderRadius: BorderRadius.circular(QRBrickTheme.cardRadius),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 26),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete vault?'),
        content: Text('Delete "${vault.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: QRBrickTheme.colorLocked,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ─── Sub-widgets ─────────────────────────────────────────────────

class _VaultIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool isLocked;

  const _VaultIcon({
    required this.icon,
    required this.color,
    required this.isLocked,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: color.withAlpha(30),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withAlpha(60), width: 1),
          ),
          child: Icon(icon, color: color, size: 26),
        ),
        if (isLocked)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: QRBrickTheme.colorLocked,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  width: 1.5,
                ),
              ),
              child: const Icon(Icons.lock, size: 10, color: Colors.white),
            ),
          ),
      ],
    );
  }
}

class _LockIndicator extends StatefulWidget {
  final bool isLocked;

  const _LockIndicator({required this.isLocked});

  @override
  State<_LockIndicator> createState() => _LockIndicatorState();
}

class _LockIndicatorState extends State<_LockIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    if (widget.isLocked) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _LockIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLocked && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.isLocked && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color =
        widget.isLocked ? QRBrickTheme.colorLocked : QRBrickTheme.colorUnlocked;

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (_, __) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withAlpha(
            widget.isLocked
                ? (_pulseAnimation.value * 255).round()
                : 200,
          ),
          boxShadow: widget.isLocked
              ? [
                  BoxShadow(
                    color: color.withAlpha(100),
                    blurRadius: 6 * _pulseAnimation.value,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
      ),
    );
  }
}
