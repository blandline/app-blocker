// lib/widgets/lock_button.dart
// Animated lock/unlock primary action button.

import 'package:flutter/material.dart';
import '../config/theme.dart';

class LockButton extends StatefulWidget {
  final bool isLocked;
  final bool isLoading;
  final VoidCallback? onLock;
  final VoidCallback? onUnlock;
  final bool disabled;

  const LockButton({
    super.key,
    required this.isLocked,
    this.isLoading = false,
    this.onLock,
    this.onUnlock,
    this.disabled = false,
  });

  @override
  State<LockButton> createState() => _LockButtonState();
}

class _LockButtonState extends State<LockButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotationAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _rotationAnimation = Tween<double>(begin: 0.0, end: 0.05).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void didUpdateWidget(covariant LockButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLocked != widget.isLocked) {
      _controller.forward().then((_) => _controller.reverse());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final buttonColor = widget.isLocked
        ? QRBrickTheme.colorLocked
        : (isDark ? QRBrickTheme.darkAccent : QRBrickTheme.lightAccent);

    final label = widget.isLocked ? 'Scan to Unlock' : 'Lock Vault';
    final icon = widget.isLocked ? Icons.qr_code_scanner_rounded : Icons.lock_rounded;

    return AnimatedBuilder(
      animation: _controller,
      builder: (_, child) => Transform.scale(
        scale: _scaleAnimation.value,
        child: Transform.rotate(
          angle: _rotationAnimation.value,
          child: child,
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 60,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.isLocked
                  ? [QRBrickTheme.colorLocked, const Color(0xFFFF6B81)]
                  : [buttonColor, buttonColor.withAlpha(200)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(QRBrickTheme.buttonRadius),
            boxShadow: widget.disabled
                ? []
                : [
                    BoxShadow(
                      color: buttonColor.withAlpha(80),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(QRBrickTheme.buttonRadius),
              onTap: widget.disabled || widget.isLoading
                  ? null
                  : () {
                      if (widget.isLocked) {
                        widget.onUnlock?.call();
                      } else {
                        widget.onLock?.call();
                      }
                    },
              child: Center(
                child: widget.isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, color: Colors.white, size: 22),
                          const SizedBox(width: 10),
                          Text(
                            label,
                            style: QRBrickTheme.labelLarge(Colors.white),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
