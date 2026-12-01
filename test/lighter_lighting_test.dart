// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/domain/models/lighter_skin.dart';
import 'package:concert_lighter/domain/models/flame_profile.dart';
import 'package:concert_lighter/ui/features/concert_stage/views/lighter_body_widget.dart';
import 'package:concert_lighter/ui/core/lighter_lighting_overlay.dart';
import 'package:concert_lighter/ui/core/ambient_glow_widget.dart';

void main() {
  group('LighterLightingOverlay & Interaction Tests', () {
    testWidgets(
        'AmbientGlowWidget mounts and updates RadialGradient center alignment under 2D tilt',
        (WidgetTester tester) async {
      final profile = FlameProfile.defaultProfiles.first;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AmbientGlowWidget(
              profile: profile,
              isIgnited: true,
              tilt: const Offset(0.5, -0.4),
            ),
          ),
        ),
      );

      expect(find.byType(AmbientGlowWidget), findsOneWidget);
      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(AmbientGlowWidget),
          matching: find.byType(Container),
        ),
      );
      final decoration = container.decoration as BoxDecoration;
      final gradient = decoration.gradient as RadialGradient;
      final alignment = gradient.center as Alignment;
      expect(alignment.x, closeTo(0.5 * 0.35, 0.001));
      expect(alignment.y, closeTo(-0.2 - (-0.4 - 1.0) * 0.20, 0.001));
    });
    testWidgets(
        'LighterLightingOverlay mounts and paints flame light interaction',
        (WidgetTester tester) async {
      final skin = LighterSkin.defaultSkins.first;
      final profile = FlameProfile.defaultProfiles.first;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 170,
                height: 290,
                child: LighterLightingOverlay(
                  skin: skin,
                  profile: profile,
                  isIgnited: true,
                  tilt: const Offset(0.2, 0.0),
                  intensity: 1.2,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(LighterLightingOverlay), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
    });

    testWidgets(
        'LighterLightingOverlay mounts and paints correctly under 2D tilt',
        (WidgetTester tester) async {
      final skin = LighterSkin.defaultSkins.first;
      final profile = FlameProfile.defaultProfiles.first;

      for (final testTilt in const [Offset(0.5, -0.4), Offset(-0.5, 0.8)]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 170,
                  height: 290,
                  child: LighterLightingOverlay(
                    skin: skin,
                    profile: profile,
                    isIgnited: true,
                    tilt: testTilt,
                    intensity: 1.0,
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(LighterLightingOverlay), findsOneWidget);
        expect(find.byType(ShaderMask), findsOneWidget);
        expect(find.byType(CustomPaint), findsWidgets);
      }
    });

    testWidgets(
        'LighterBodyWidget triggers sparks and forwards onFlickWheel on tap',
        (WidgetTester tester) async {
      final skin = LighterSkin.defaultSkins.first;
      bool flickTriggered = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 170,
                height: 290,
                child: LighterBodyWidget(
                  skin: skin,
                  onFlickWheel: () {
                    flickTriggered = true;
                  },
                ),
              ),
            ),
          ),
        ),
      );

      // Tap on the lighter body
      await tester.tap(find.byType(LighterBodyWidget));
      await tester.pump(const Duration(milliseconds: 100));

      expect(flickTriggered, isTrue);
    });

    testWidgets('LighterLightingOverlay animates smoothly when extinguished',
        (WidgetTester tester) async {
      final skin = LighterSkin.defaultSkins.first;
      final profile = FlameProfile.defaultProfiles.first;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 170,
              height: 290,
              child: LighterLightingOverlay(
                skin: skin,
                profile: profile,
                isIgnited: true,
              ),
            ),
          ),
        ),
      );

      // Rebuild with isIgnited = false
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 170,
              height: 290,
              child: LighterLightingOverlay(
                skin: skin,
                profile: profile,
                isIgnited: false,
              ),
            ),
          ),
        ),
      );

      // Advance animation halfway
      await tester.pump(const Duration(milliseconds: 125));
      expect(tester.hasRunningAnimations, isTrue);

      // Complete extinguishing animation
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(LighterLightingOverlay), findsOneWidget);
    });
  });
}
