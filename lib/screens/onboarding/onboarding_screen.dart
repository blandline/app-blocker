// lib/screens/onboarding/onboarding_screen.dart
// 4-page onboarding with permissions request.

import 'dart:io';
import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../services/permission_service.dart';
import '../../services/storage_service.dart';
import '../../widgets/glass_card.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _currentPage = 0;
  bool _isRequestingPermissions = false;

  final _pages = const [
    _OnboardingPage(
      emoji: '🔒',
      title: 'Take Back\nYour Focus',
      subtitle:
          'QRBrick uses a physical QR code as the only key to unlock your blocked apps. No willpower required.',
      accentColor: QRBrickTheme.darkAccent,
    ),
    _OnboardingPage(
      emoji: '📦',
      title: 'Create\nVaults',
      subtitle:
          'Group distracting apps into vaults. Instagram, TikTok, Reddit — lock them all at once.',
      accentColor: Color(0xFF7B5EA7),
    ),
    _OnboardingPage(
      emoji: '🖨️',
      title: 'Print Your\nEscape Key',
      subtitle:
          'Generate a unique QR code, print it, and put it somewhere inconvenient — like your car. To unlock, you\'ll have to go get it.',
      accentColor: Color(0xFF2ED573),
    ),
    _OnboardingPage(
      emoji: '🔐',
      title: 'Serious\nAbout Focus?',
      subtitle:
          'Enable Strict Mode to limit unlock attempts to 3. Once locked, only your printed QR key opens it.',
      accentColor: Color(0xFFFFB142),
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_currentPage < _pages.length - 1) {
      await _controller.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    } else {
      await _requestPermissionsAndFinish();
    }
  }

  Future<void> _requestPermissionsAndFinish() async {
    setState(() => _isRequestingPermissions = true);

    await PermissionService.requestCamera();
    await PermissionService.requestBlockingPermission();

    await StorageService.setHasOnboarded(true);

    if (mounted) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: QRBrickTheme.backgroundGradient(dark: isDark),
            ),
          ),

          // Page content
          PageView.builder(
            controller: _controller,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemCount: _pages.length,
            itemBuilder: (_, i) => _pages[i],
          ),

          // Bottom controls
          Positioned(
            left: 24,
            right: 24,
            bottom: MediaQuery.of(context).padding.bottom + 40,
            child: Column(
              children: [
                // Page indicators
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _pages.length,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _currentPage ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: i == _currentPage
                            ? (isDark ? QRBrickTheme.darkAccent : QRBrickTheme.lightAccent)
                            : (isDark ? Colors.white.withAlpha(60) : Colors.black.withAlpha(40)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // CTA button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isRequestingPermissions ? null : _next,
                    child: _isRequestingPermissions
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _currentPage == _pages.length - 1
                                ? 'Grant Permissions & Start'
                                : 'Continue',
                          ),
                  ),
                ),

                if (_currentPage < _pages.length - 1) ...[
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _requestPermissionsAndFinish,
                    child: Text(
                      'Skip',
                      style: QRBrickTheme.bodyMedium(
                        isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final Color accentColor;

  const _OnboardingPage({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.of(context).size;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(height: size.height * 0.12),

          // Emoji illustration
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: accentColor.withAlpha(25),
              shape: BoxShape.circle,
              border: Border.all(
                color: accentColor.withAlpha(60),
                width: 2,
              ),
            ),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 52)),
            ),
          ),

          const SizedBox(height: 48),

          Text(
            title,
            textAlign: TextAlign.center,
            style: QRBrickTheme.displayMedium(
              isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
            ),
          ),

          const SizedBox(height: 20),

          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: QRBrickTheme.bodyLarge(
              isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
            ),
          ),

          // iOS Screen Time note
          if (Platform.isIOS) ...[
            const SizedBox(height: 24),
            GlassCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: accentColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Requires iOS 16+ for Screen Time blocking.',
                      style: QRBrickTheme.bodySmall(
                        isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
