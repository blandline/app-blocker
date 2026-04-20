// lib/widgets/glass_card.dart
// Core glassmorphism card widget — used throughout the app.

import 'dart:ui';
import 'package:flutter/material.dart';
import '../config/theme.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double blur;
  final double? width;
  final double? height;
  final Color? borderColor;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final bool enableBorder;

  const GlassCard({
    super.key,
    required this.child,
    this.borderRadius = QRBrickTheme.cardRadius,
    this.padding = const EdgeInsets.all(20),
    this.blur = QRBrickTheme.glassBlur,
    this.width,
    this.height,
    this.borderColor,
    this.gradient,
    this.onTap,
    this.enableBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final glassColor = isDark
        ? Colors.white.withAlpha((QRBrickTheme.glassOpacityDark * 255).round())
        : Colors.white.withAlpha((QRBrickTheme.glassOpacityLight * 255).round());
    final border = borderColor ??
        (isDark
            ? Colors.white.withAlpha(30)
            : Colors.black.withAlpha(15));

    Widget card = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: gradient == null ? glassColor : null,
            gradient: gradient,
            borderRadius: BorderRadius.circular(borderRadius),
            border: enableBorder
                ? Border.all(color: border, width: 1)
                : null,
          ),
          padding: padding,
          child: child,
        ),
      ),
    );

    if (onTap != null) {
      card = GestureDetector(
        onTap: onTap,
        child: card,
      );
    }

    return card;
  }
}

// ─── Shimmer variant for loading states ─────────────────────────

class GlassCardShimmer extends StatefulWidget {
  final double borderRadius;
  final double? width;
  final double height;

  const GlassCardShimmer({
    super.key,
    this.borderRadius = QRBrickTheme.cardRadius,
    this.width,
    this.height = 100,
  });

  @override
  State<GlassCardShimmer> createState() => _GlassCardShimmerState();
}

class _GlassCardShimmerState extends State<GlassCardShimmer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.3, end: 0.6).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _animation,
      builder: (_, __) => ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: Container(
          width: widget.width ?? double.infinity,
          height: widget.height,
          decoration: BoxDecoration(
            color: (isDark ? Colors.white : Colors.black)
                .withAlpha((_animation.value * 255).round()),
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        ),
      ),
    );
  }
}
