// lib/screens/qr_generator/qr_generator_screen.dart
// Full QR preview with print, save, and share actions.

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:ui' as ui;
import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../models/vault.dart';
import '../../providers/vault_provider.dart';
import '../../services/qr_service.dart';
import '../../widgets/animated_qr.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/glass_app_bar.dart';

class QrGeneratorScreen extends ConsumerStatefulWidget {
  final String vaultId;

  const QrGeneratorScreen({super.key, required this.vaultId});

  @override
  ConsumerState<QrGeneratorScreen> createState() => _QrGeneratorScreenState();
}

class _QrGeneratorScreenState extends ConsumerState<QrGeneratorScreen> {
  String? _qrData;
  final _qrKey = GlobalKey();
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _loadQrData();
  }

  Future<void> _loadQrData() async {
    final vault = ref.read(vaultProvider(widget.vaultId));
    if (vault != null) {
      final data = await QrService.generateQrData(vault);
      if (mounted) setState(() => _qrData = data);
    }
  }

  Future<Uint8List?> _captureQrImage() async {
    try {
      final boundary =
          _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _print(Vault vault) async {
    if (_qrData == null) return;
    setState(() => _isProcessing = true);

    try {
      final qrBytes = await QrService.renderQrToPng(
        data: _qrData!,
        size: 400.0,
        foregroundColor: Colors.black,
        backgroundColor: Colors.white,
      );

      final pdf = pw.Document();
      final qrImage = pw.MemoryImage(qrBytes);

      pdf.addPage(
        pw.Page(
          build: (ctx) => pw.Center(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  'QRBrick — ${vault.name}',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 32),
                pw.Container(
                  width: 280,
                  height: 280,
                  child: pw.Image(qrImage),
                ),
                pw.SizedBox(height: 32),
                pw.Text(
                  'Scan this QR code to unlock your apps.',
                  style: const pw.TextStyle(fontSize: 14),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Keep this somewhere inconvenient.',
                  style: pw.TextStyle(
                    fontSize: 12,
                    color: const pw.PdfColor.fromInt(0xFF888888),
                  ),
                ),
                pw.SizedBox(height: 24),
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(
                      color: const pw.PdfColor.fromInt(0xFFCCCCCC),
                    ),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                  ),
                  child: pw.Text(
                    '⚠️ This QR code is device-specific.\nDo not share it.',
                    style: const pw.TextStyle(fontSize: 11),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      await Printing.layoutPdf(
        onLayout: (_) async => pdf.save(),
        name: 'QRBrick_${vault.name}',
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _saveToFiles() async {
    if (_qrData == null) return;
    setState(() => _isProcessing = true);

    try {
      final bytes = await QrService.renderQrToPng(
        data: _qrData!,
        size: 800.0,
      );
      final file = File('${dir.path}/qrbrick_qr_${widget.vaultId}.png');
      await file.writeAsBytes(bytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved to ${file.path}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _share(Vault vault) async {
    if (_qrData == null) return;
    setState(() => _isProcessing = true);

    try {
      final bytes = await QrService.renderQrToPng(
        data: _qrData!,
        size: 800.0,
      );
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/qrbrick_${vault.name}.png');
      await file.writeAsBytes(bytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'QRBrick key for ${vault.name}',
        subject: 'QRBrick — ${vault.name}',
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vault = ref.watch(vaultProvider(widget.vaultId));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (vault == null) {
      return const Scaffold(body: Center(child: Text('Vault not found')));
    }

    final color = Color(vault.colorValue);

    return Scaffold(
      backgroundColor: isDark ? QRBrickTheme.darkBackground : QRBrickTheme.lightBackground,
      appBar: GlassAppBar(title: 'Your QR Key'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // ─── QR Code ──────────────────────────────────────────────
            Center(
              child: RepaintBoundary(
                key: _qrKey,
                child: _qrData == null
                    ? const SizedBox(
                        width: 280,
                        height: 280,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : AnimatedQr(
                        data: _qrData!,
                        size: 260,
                        foregroundColor: color,
                      ),
              ),
            ),
            const SizedBox(height: 20),

            // Vault name
            Text(
              vault.name,
              style: QRBrickTheme.titleMedium(
                isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Unique to this device',
              style: QRBrickTheme.bodySmall(
                isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 32),

            // ─── Warning Card ─────────────────────────────────────────
            GlassCard(
              borderColor: QRBrickTheme.colorWarning.withAlpha(80),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: QRBrickTheme.colorWarning, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Store this somewhere inconvenient — in your car, at work, or with a friend. '
                      'You\'ll need to physically go get it to unlock your apps.',
                      style: QRBrickTheme.bodySmall(
                        isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ─── Actions ──────────────────────────────────────────────
            _ActionButton(
              icon: Icons.print_rounded,
              label: 'Print QR Code',
              description: 'Best option — creates a PDF for printing',
              color: color,
              onTap: _qrData == null || _isProcessing
                  ? null
                  : () => _print(vault),
              isLoading: _isProcessing,
            ),
            const SizedBox(height: 12),
            _ActionButton(
              icon: Icons.share_rounded,
              label: 'Share as Image',
              description: 'Send to printer app or save to photos',
              color: color,
              onTap: _qrData == null || _isProcessing
                  ? null
                  : () => _share(vault),
            ),
            const SizedBox(height: 12),
            _ActionButton(
              icon: Icons.save_alt_rounded,
              label: 'Save to Files',
              description: 'Save PNG to app documents folder',
              color: color,
              onTap: _qrData == null || _isProcessing
                  ? null
                  : _saveToFiles,
            ),

            const SizedBox(height: 32),

            // Security note
            Text(
              '🔐 This QR code is cryptographically tied to this device.\n'
              'It cannot be spoofed or transferred.',
              textAlign: TextAlign.center,
              style: QRBrickTheme.bodySmall(
                isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String description;
  final Color color;
  final VoidCallback? onTap;
  final bool isLoading;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.description,
    required this.color,
    this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: QRBrickTheme.titleSmall(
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
          if (isLoading)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
              size: 20,
            ),
        ],
      ),
    );
  }
}
