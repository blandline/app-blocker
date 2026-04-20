// lib/widgets/glass_app_bar.dart
// Translucent glassmorphism app bar for all screens.

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/theme.dart';

class GlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final double elevation;

  const GlassAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.elevation = 0,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: AppBar(
          title: Text(
            title,
            style: QRBrickTheme.titleMedium(
              isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
            ),
          ),
          backgroundColor: (isDark ? QRBrickTheme.darkBackground : QRBrickTheme.lightBackground)
              .withAlpha(180),
          elevation: elevation,
          scrolledUnderElevation: 0,
          systemOverlayStyle: isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          automaticallyImplyLeading: automaticallyImplyLeading,
          leading: leading,
          actions: actions,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: (isDark ? Colors.white : Colors.black).withAlpha(20),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Sliver glass app bar ─────────────────────────────────────────

class SliverGlassAppBar extends StatelessWidget {
  final String title;
  final List<Widget>? actions;
  final bool floating;
  final bool pinned;
  final double expandedHeight;

  const SliverGlassAppBar({
    super.key,
    required this.title,
    this.actions,
    this.floating = true,
    this.pinned = false,
    this.expandedHeight = kToolbarHeight,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SliverAppBar(
      title: Text(
        title,
        style: QRBrickTheme.titleMedium(
          isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
        ),
      ),
      backgroundColor: (isDark ? QRBrickTheme.darkBackground : QRBrickTheme.lightBackground)
          .withAlpha(200),
      floating: floating,
      pinned: pinned,
      expandedHeight: expandedHeight,
      elevation: 0,
      scrolledUnderElevation: 0,
      actions: actions,
      systemOverlayStyle: isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    );
  }
}
