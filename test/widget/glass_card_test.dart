// test/widget/glass_card_test.dart
// Widget tests for the GlassCard component.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qrbrick/widgets/glass_card.dart';

void main() {
  group('GlassCard', () {
    testWidgets('renders child correctly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GlassCard(
              child: Text('Hello QRBrick'),
            ),
          ),
        ),
      );

      expect(find.text('Hello QRBrick'), findsOneWidget);
    });

    testWidgets('onTap callback fires', (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GlassCard(
              onTap: () => tapped = true,
              child: const Text('Tap me'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Tap me'));
      expect(tapped, isTrue);
    });

    testWidgets('GlassCardShimmer renders without error', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GlassCardShimmer(height: 80),
          ),
        ),
      );

      expect(find.byType(GlassCardShimmer), findsOneWidget);
    });
  });
}
