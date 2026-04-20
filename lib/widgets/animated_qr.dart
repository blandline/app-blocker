// lib/widgets/animated_qr.dart
// QR code with animated entrance and pulsing glow effect.

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../config/theme.dart';

class AnimatedQr extends StatefulWidget {
  final String data;
  final double size;
  final Color foregroundColor;
  final bool showGlow;

  static const double defaultSize = 300.0;

  const AnimatedQr({
    super.key,
    required this.data,
    this.size = defaultSize,
    this.foregroundColor = Colors.black,
    this.showGlow = true,
  });
}

class _AnimatedQrState extends State<AnimatedQr>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutBack),
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 1.0, curve: Curves.easeIn),
      ),
    );

    _controller.forward();

    // Idle glow pulse after entrance
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && widget.showGlow) {
        _startIdlePulse();
      }
    });
  }

  void _startIdlePulse() {
    if (!mounted) return;
    _idlePulse();
  }

  AnimationController? _idleController;

  void _idlePulse() {
    if (!mounted) return;
    _idleController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    _idleController!.repeat(reverse: true);
    setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    _idleController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final glowColor = isDark ? QRBrickTheme.darkAccent : QRBrickTheme.lightAccent;
    final bgColor = isDark ? Colors.white : Colors.white;
    final fgColor = widget.foregroundColor;

    return AnimatedBuilder(
      animation: Listenable.merge([_controller, _idleController]),
      builder: (_, __) {
        final idleValue = _idleController?.value ?? 0.0;
        final glowOpacity =
            (_glowAnimation.value * 0.3) + (idleValue * 0.2);

        return FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Container(
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius:
                    BorderRadius.circular(QRBrickTheme.cardRadius),
                boxShadow: widget.showGlow
                    ? [
                        BoxShadow(
                          color: glowColor.withAlpha(
                              (glowOpacity * 255).round()),
                          blurRadius: 30 + (idleValue * 15),
                          spreadRadius: 2 + (idleValue * 3),
                        ),
                      ]
                    : null,
              ),
              padding: const EdgeInsets.all(16),
              child: QrImageView(
                data: widget.data,
                version: QrVersions.auto,
                size: widget.size,
                gapless: true,
                foregroundColor: fgColor,
                backgroundColor: bgColor,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
              ),
            ),
          ),
        );
      },
    );
  }
}
