// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/domain/models/lighter_skin.dart';
import 'package:concert_lighter/ui/core/lighter_lighting_overlay.dart';
import 'package:concert_lighter/ui/features/concert_stage/views/lighter_body_widget.dart';
import 'package:concert_lighter/domain/models/flame_profile.dart';

void main() {
  testWidgets('renders Classic skin without errors',
      (WidgetTester tester) async {
    final classic = LighterSkin.defaultSkins
        .firstWhere((s) => s.id == 'skin_classic');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 140,
              height: 280,
              child: LighterBodyWidget(skin: classic),
            ),
          ),
        ),
      ),
    );
    expect(
        find.descendant(
            of: find.byType(LighterBodyWidget), matching: find.byType(Image)),
        findsOneWidget);
  });

  testWidgets('renders Flip-Top skin without errors', (WidgetTester tester) async {
    final flipTop = LighterSkin.defaultSkins
        .firstWhere((s) => s.id == 'skin_flip_top');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 160,
              height: 260,
              child: LighterBodyWidget(skin: flipTop),
            ),
          ),
        ),
      ),
    );
    expect(
        find.descendant(
            of: find.byType(LighterBodyWidget), matching: find.byType(Image)),
        findsWidgets);
  });

  testWidgets('renders Utility Wand skin with Image widget and handles tap',
      (WidgetTester tester) async {
    final wand =
        LighterSkin.defaultSkins.firstWhere((s) => s.id == 'skin_wand');
    expect(wand.bodyType, LighterBodyType.utility);

    bool flickCalled = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 120,
              height: 320,
              child: LighterBodyWidget(
                skin: wand,
                isIgnited: false,
                onFlickWheel: () => flickCalled = true,
              ),
            ),
          ),
        ),
      ),
    );

    expect(
      find.descendant(
        of: find.byType(LighterBodyWidget),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byType(LighterBodyWidget));
    await tester.pump();
    expect(flickCalled, isTrue);
  });

  testWidgets('renders Flip-Top in open and closed lid states',
      (WidgetTester tester) async {
    final flipTop = LighterSkin.defaultSkins
        .firstWhere((s) => s.bodyType == LighterBodyType.flipTop);
    final profile = FlameProfile.defaultProfiles.first;

    // Render open Flip-Top
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LighterBodyWidget(
            skin: flipTop,
            profile: profile,
            isIgnited: false,
            isLidOpen: true,
            tilt: Offset.zero,
            intensity: 0.0,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LighterBodyWidget), findsOneWidget);

    // Render closed Flip-Top
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LighterBodyWidget(
            skin: flipTop,
            profile: profile,
            isIgnited: false,
            isLidOpen: false,
            tilt: Offset.zero,
            intensity: 0.0,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LighterBodyWidget), findsOneWidget);
  });

  testWidgets(
      'tapping closed Flip-Top calls onOpenLid and does not trigger sparks',
      (WidgetTester tester) async {
    final flipTop = LighterSkin.defaultSkins
        .firstWhere((s) => s.bodyType == LighterBodyType.flipTop);
    final profile = FlameProfile.defaultProfiles.first;
    bool openCalled = false;
    bool wheelCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LighterBodyWidget(
            skin: flipTop,
            profile: profile,
            isIgnited: false,
            isLidOpen: false,
            tilt: Offset.zero,
            intensity: 0.0,
            onOpenLid: () => openCalled = true,
            onFlickWheel: () => wheelCalled = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(LighterBodyWidget));
    await tester.pump();

    expect(openCalled, true);
    expect(wheelCalled, false);
  });

  testWidgets(
      'tapping LighterBodyWidget when unlit triggers sparks, whereas tapping when ignited invokes onFlickWheel without triggering sparks',
      (WidgetTester tester) async {
    final classic = LighterSkin.defaultSkins
        .firstWhere((s) => s.id == 'skin_classic');
    final profile = FlameProfile.defaultProfiles.first;
    int wheelCalls = 0;

    // 1. Tapping when isIgnited: false triggers sparks
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 140,
            height: 280,
            child: LighterBodyWidget(
              skin: classic,
              profile: profile,
              isIgnited: false,
              onFlickWheel: () => wheelCalls++,
            ),
          ),
        ),
      ),
    );

    final sparkCustomPaintFinder = find.descendant(
      of: find.byType(LighterLightingOverlay),
      matching: find.byType(CustomPaint),
    );
    expect(sparkCustomPaintFinder, findsNothing);

    await tester.tap(find.byType(LighterBodyWidget));
    await tester.pump(const Duration(milliseconds: 50));

    expect(wheelCalls, 1);
    expect(sparkCustomPaintFinder, findsOneWidget);

    // Let spark animation finish
    await tester.pump(const Duration(milliseconds: 400));
    expect(sparkCustomPaintFinder, findsNothing);

    // 2. Tapping when isIgnited: true invokes onFlickWheel without triggering sparks
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 140,
            height: 280,
            child: LighterBodyWidget(
              skin: classic,
              profile: profile,
              isIgnited: true,
              onFlickWheel: () => wheelCalls++,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(LighterBodyWidget));
    await tester.pump(const Duration(milliseconds: 50));

    expect(wheelCalls, 2);
    expect(sparkCustomPaintFinder, findsNothing);
  });

  testWidgets(
      'renders Wax Candle skin and lights without flint sparks',
      (WidgetTester tester) async {
    final candle =
        LighterSkin.defaultSkins.firstWhere((s) => s.id == 'skin_candle');
    expect(candle.bodyType, LighterBodyType.candle);

    bool tapCalled = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 140,
              height: 280,
              child: LighterBodyWidget(
                skin: candle,
                isIgnited: false,
                onFlickWheel: () => tapCalled = true,
              ),
            ),
          ),
        ),
      ),
    );

    expect(
      find.descendant(
        of: find.byType(LighterBodyWidget),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byType(LighterBodyWidget));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tapCalled, isTrue);

    // Ensure no spark CustomPaint was spawned under LighterLightingOverlay
    final overlayCustomPaints = find.descendant(
      of: find.byType(LighterLightingOverlay),
      matching: find.byType(CustomPaint),
    );
    expect(overlayCustomPaints, findsNothing);
  });
}
