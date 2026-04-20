// lib/screens/scanner/scanner_screen.dart
// Premium QR scanner with torch, gallery import, and animated overlay.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../config/theme.dart';
import '../../providers/scanner_provider.dart';
import '../../providers/blocking_provider.dart';
import '../../providers/vault_provider.dart';

class ScannerScreen extends ConsumerStatefulWidget {
  final String? targetVaultId;

  const ScannerScreen({super.key, this.targetVaultId});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen>
    with SingleTickerProviderStateMixin {
  MobileScannerController? _controller;
  late AnimationController _borderAnimation;
  late Animation<Color?> _borderColorAnim;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      torchEnabled: false,
    );

    _borderAnimation = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);

    _borderColorAnim = ColorTween(
      begin: Colors.white.withAlpha(100),
      end: QRBrickTheme.darkAccent,
    ).animate(CurvedAnimation(
      parent: _borderAnimation,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _controller?.dispose();
    _borderAnimation.dispose();
    super.dispose();
  }

  Future<void> _onBarcodeDetected(BarcodeCapture capture) async {
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value == null) continue;
      await ref
          .read(scannerProvider(widget.targetVaultId).notifier)
          .processScannedPayload(value);
    }
  }

  Future<void> _processSuccess() async {
    final scanState =
        ref.read(scannerProvider(widget.targetVaultId));
    final vault = scanState.matchedVault;
    if (vault == null) return;

    final success =
        await ref.read(blockingProvider.notifier).unlockVault(vault);

    if (mounted) {
      Navigator.pop(context, success);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scanState = ref.watch(scannerProvider(widget.targetVaultId));

    // Process successful scan
    if (scanState.status == ScannerStatus.found) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _processSuccess());
    }

    final isTorchOn = scanState.isTorchOn;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ─── Camera ─────────────────────────────────────────────────
          MobileScanner(
            controller: _controller!,
            onDetect: _onBarcodeDetected,
          ),

          // ─── Overlay dark vignette ───────────────────────────────────
          _ScannerOverlay(
            borderAnimation: _borderColorAnim,
            status: scanState.status,
          ),

          // ─── Top Bar ─────────────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    _CircleButton(
                      icon: Icons.close_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    const Text(
                      'Scan QR Code',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    _CircleButton(
                      icon: isTorchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                      isActive: isTorchOn,
                      onTap: () {
                        ref
                            .read(scannerProvider(widget.targetVaultId).notifier)
                            .toggleTorch();
                        _controller?.toggleTorch();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ─── Hint Text ───────────────────────────────────────────────
          Positioned(
            bottom: 160,
            left: 40,
            right: 40,
            child: _StatusText(status: scanState.status, error: scanState.errorMessage),
          ),

          // ─── Bottom Controls ─────────────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        // Open image gallery to pick a QR code image
                        // mobile_scanner v5: use analyzeImage with file path from picker
                        // For now, show a tip that gallery import requires a file picker package
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Gallery import: use the share sheet to open an image in QRBrick.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.photo_library_rounded,
                          color: Colors.white),
                      label: const Text(
                        'Import from Gallery',
                        style: TextStyle(color: Colors.white),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                            color: Colors.white.withAlpha(120), width: 1),
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ─── Success Overlay ─────────────────────────────────────────
          if (scanState.status == ScannerStatus.found)
            _SuccessOverlay(vaultName: scanState.matchedVault?.name ?? ''),
        ],
      ),
    );
  }
}

// ─── Sub-widgets ─────────────────────────────────────────────────

class _ScannerOverlay extends StatelessWidget {
  final Animation<Color?> borderAnimation;
  final ScannerStatus status;

  const _ScannerOverlay({
    required this.borderAnimation,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final scanAreaSize = size.width * 0.7;
    final top = (size.height - scanAreaSize) / 2 - 40;

    final borderColor = status == ScannerStatus.notMatched
        ? QRBrickTheme.colorLocked
        : status == ScannerStatus.found
            ? QRBrickTheme.colorUnlocked
            : null;

    return Stack(
      children: [
        // Dark sides
        Positioned.fill(
          child: CustomPaint(
            painter: _OverlayPainter(
              scanAreaTop: top,
              scanAreaSize: scanAreaSize,
              borderColor: borderColor,
            ),
          ),
        ),
        // Animated scan zone border
        Positioned(
          top: top,
          left: (size.width - scanAreaSize) / 2,
          child: AnimatedBuilder(
            animation: borderAnimation,
            builder: (_, __) => Container(
              width: scanAreaSize,
              height: scanAreaSize,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: borderColor ?? borderAnimation.value ?? Colors.white,
                  width: 2.5,
                ),
              ),
              child: Stack(
                children: [
                  // Corner accents
                  ..._buildCorners(borderColor ?? (borderAnimation.value ?? Colors.white)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildCorners(Color color) {
    const size = 24.0;
    const thick = 3.0;
    final corner = (double t, double l, double r, double b) => Positioned(
          top: t < 0 ? null : t,
          left: l < 0 ? null : l,
          right: r < 0 ? null : r,
          bottom: b < 0 ? null : b,
          child: CustomPaint(
            size: const Size(size, size),
            painter: _CornerPainter(
              top: t >= 0,
              left: l >= 0,
              color: color,
              size: size,
              thickness: thick,
            ),
          ),
        );
    return [
      corner(0, 0, -1, -1),
      corner(0, -1, 0, -1),
      corner(-1, 0, -1, 0),
      corner(-1, -1, 0, 0),
    ];
  }
}

class _OverlayPainter extends CustomPainter {
  final double scanAreaTop;
  final double scanAreaSize;
  final Color? borderColor;

  _OverlayPainter({
    required this.scanAreaTop,
    required this.scanAreaSize,
    this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withAlpha(140);
    final scanLeft = (size.width - scanAreaSize) / 2;

    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(scanLeft, scanAreaTop, scanAreaSize, scanAreaSize),
        const Radius.circular(20),
      ))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CornerPainter extends CustomPainter {
  final bool top;
  final bool left;
  final Color color;
  final double size;
  final double thickness;

  const _CornerPainter({
    required this.top,
    required this.left,
    required this.color,
    required this.size,
    required this.thickness,
  });

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    if (top && left) {
      path
        ..moveTo(size, 0)
        ..lineTo(0, 0)
        ..lineTo(0, size);
    } else if (top && !left) {
      path
        ..moveTo(0, 0)
        ..lineTo(size, 0)
        ..lineTo(size, size);
    } else if (!top && left) {
      path
        ..moveTo(0, 0)
        ..lineTo(0, size)
        ..lineTo(size, size);
    } else {
      // Bottom-right corner
      path
        ..moveTo(0, 0)
        ..lineTo(size, 0)
        ..lineTo(size, size);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isActive;

  const _CircleButton({
    required this.icon,
    required this.onTap,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isActive
              ? QRBrickTheme.darkAccent.withAlpha(50)
              : Colors.black.withAlpha(100),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withAlpha(isActive ? 120 : 50),
            width: 1,
          ),
        ),
        child: Icon(
          icon,
          color: isActive ? QRBrickTheme.darkAccent : Colors.white,
          size: 22,
        ),
      ),
    );
  }
}

class _StatusText extends StatelessWidget {
  final ScannerStatus status;
  final String? error;

  const _StatusText({required this.status, this.error});

  @override
  Widget build(BuildContext context) {
    final (text, color) = switch (status) {
      ScannerStatus.scanning => ('Point camera at your QR code', Colors.white),
      ScannerStatus.found => ('✓ QR Code matched!', QRBrickTheme.colorUnlocked),
      ScannerStatus.notMatched => (
          error ?? 'QR code doesn\'t match any vault.',
          QRBrickTheme.colorLocked,
        ),
      ScannerStatus.error => (
          error ?? 'An error occurred.',
          QRBrickTheme.colorLocked,
        ),
    };

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Text(
        text,
        key: ValueKey(status),
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontSize: 16,
          fontWeight: FontWeight.w500,
          shadows: [
            Shadow(
              color: Colors.black.withAlpha(180),
              blurRadius: 8,
            ),
          ],
        ),
      ),
    );
  }
}

class _SuccessOverlay extends StatefulWidget {
  final String vaultName;

  const _SuccessOverlay({required this.vaultName});

  @override
  State<_SuccessOverlay> createState() => _SuccessOverlayState();
}

class _SuccessOverlayState extends State<_SuccessOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    )..forward();

    _scaleAnim = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: Container(
        color: Colors.black.withAlpha(200),
        child: Center(
          child: ScaleTransition(
            scale: _scaleAnim,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: QRBrickTheme.colorUnlocked.withAlpha(25),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: QRBrickTheme.colorUnlocked,
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: QRBrickTheme.colorUnlocked,
                    size: 44,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Unlocked!',
                  style: TextStyle(
                    color: QRBrickTheme.colorUnlocked,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.vaultName,
                  style: TextStyle(
                    color: Colors.white.withAlpha(180),
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
