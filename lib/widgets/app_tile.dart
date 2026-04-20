// lib/widgets/app_tile.dart
// Android app picker tile — displays app icon, name, and selection state.

import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/app_info.dart';

class AppTile extends StatelessWidget {
  final AppInfo app;
  final bool isSelected;
  final VoidCallback? onToggle;

  const AppTile({
    super.key,
    required this.app,
    required this.isSelected,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? QRBrickTheme.darkAccent : QRBrickTheme.lightAccent;

    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withAlpha(25)
              : (isDark ? QRBrickTheme.darkCard : QRBrickTheme.lightCard),
          borderRadius: BorderRadius.circular(QRBrickTheme.chipRadius),
          border: Border.all(
            color: isSelected
                ? accent.withAlpha(120)
                : (isDark ? Colors.white.withAlpha(15) : Colors.black.withAlpha(10)),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                _AppIcon(iconBytes: app.iconBytes, label: app.label),
                if (isSelected)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(Icons.check, size: 10, color: Colors.white),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              app.label,
              style: QRBrickTheme.labelSmall(
                isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
              ),
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _AppIcon extends StatelessWidget {
  final Uint8List? iconBytes;
  final String label;

  const _AppIcon({this.iconBytes, required this.label});

  @override
  Widget build(BuildContext context) {
    if (iconBytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(
          iconBytes!,
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _placeholder(),
        ),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.blue.withAlpha(30),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          label.isNotEmpty ? label[0].toUpperCase() : '?',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
