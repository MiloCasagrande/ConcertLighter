// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:concert_lighter/domain/models/lighter_skin.dart';
import 'package:concert_lighter/domain/models/lighter_zoom.dart';
import 'package:concert_lighter/data/repositories/lighter_skin_repository.dart';
import 'package:concert_lighter/data/repositories/flame_profile_repository.dart';
import 'package:concert_lighter/data/repositories/color_history_repository.dart';
import 'package:concert_lighter/data/services/color_storage_service.dart';
import 'package:concert_lighter/data/services/sensor_service.dart';
import 'package:concert_lighter/data/services/haptic_service.dart';
import 'package:concert_lighter/ui/features/concert_stage/view_models/concert_stage_view_model.dart';
import 'package:concert_lighter/ui/features/concert_stage/views/concert_screen.dart';
import 'package:concert_lighter/ui/features/concert_stage/views/lighter_body_widget.dart';
import 'package:concert_lighter/ui/core/ambient_glow_widget.dart';
import 'package:concert_lighter/ui/core/flame_widget.dart';

ConcertStageViewModel createTestViewModel({
  LighterSkin? initialSkin,
  LighterZoom initialZoom = LighterZoom.full,
}) {
  return ConcertStageViewModel(
    skinRepository: const StaticLighterSkinRepository(),
    profileRepository: const StaticFlameProfileRepository(),
    colorHistoryRepository: DefaultColorHistoryRepository(
      storageService: SharedPreferencesColorStorageService(),
    ),
    sensorService: SensorService(autoStart: false),
    hapticService: const HapticService(),
    initialSkin: initialSkin,
    initialZoom: initialZoom,
    autoStartSensors: false,
  );
}

void main() {
  testWidgets(
      'ConcertScreen renders flame, lighter body, and responds to gestures',
      (WidgetTester tester) async {
    final state = createTestViewModel();

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );

    expect(find.byType(FlameWidget), findsOneWidget);
    expect(find.byType(LighterBodyWidget), findsOneWidget);

    // Tap ignition toggle button
    final igniteToggle = find.byKey(const Key('ignite_toggle_button'));
    expect(igniteToggle, findsOneWidget);

    await tester.tap(igniteToggle);
    await tester.pump(const Duration(milliseconds: 350));
    expect(state.isIgnited, false);
  });

  testWidgets(
      'ConcertScreen keeps lighter body visible on screen when extinguished and allows reignition',
      (WidgetTester tester) async {
    final state = createTestViewModel();

    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );
    await tester.pump();

    final bodyFinder = find.byType(LighterBodyWidget);
    final initialBodyRect = tester.getRect(bodyFinder);
    expect(initialBodyRect.top, greaterThan(0.0));
    expect(initialBodyRect.bottom, lessThanOrEqualTo(667.0));

    // Tap lighter body to extinguish
    await tester.tap(bodyFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.isIgnited, false);

    // Lighter body must remain visible in the exact same on-screen position (not fly off-screen)
    final extinguishedBodyRect = tester.getRect(bodyFinder);
    expect(extinguishedBodyRect.top, closeTo(initialBodyRect.top, 1.0));
    expect(extinguishedBodyRect.bottom, closeTo(initialBodyRect.bottom, 1.0));

    // Bottom tip text must show unlit guidance
    expect(find.text('Tap spark wheel to ignite'), findsOneWidget);
    final textRect = tester.getRect(find.text('Tap spark wheel to ignite'));
    expect(textRect.top, greaterThan(600.0));

    // Tap lighter body again to reignite
    await tester.tap(bodyFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.isIgnited, true);

    final reignitedBodyRect = tester.getRect(bodyFinder);
    expect(reignitedBodyRect.top, closeTo(initialBodyRect.top, 1.0));
  });

  testWidgets(
      'ConcertScreen renders larger, bottom-anchored Classic lighter on mobile',
      (WidgetTester tester) async {
    final classic = LighterSkin.defaultSkins
        .firstWhere((s) => s.id == 'skin_classic');
    final state = createTestViewModel(initialSkin: classic);

    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(home: ConcertScreen()),
      ),
    );
    await tester.pump();

    final bodyRect = tester.getRect(find.byType(LighterBodyWidget));
    final tuneIconRect = tester.getRect(find.byIcon(Icons.tune_rounded));
    expect(bodyRect.left, greaterThan(80.0));
    expect(bodyRect.right, lessThan(300.0));
    // Verify Classic is horizontally centered in the 375 screen (center is ~187.5)
    expect((bodyRect.left + bodyRect.right) / 2.0, closeTo(187.5, 2.0));
    // Verify tune icon is at the top right of 375px screen
    expect(tuneIconRect.right, greaterThan(320.0));
    expect(tuneIconRect.right, lessThanOrEqualTo(375.0));
  });

  testWidgets(
      'ConcertScreen renders substantially larger Flip-Top lighter filling mobile width',
      (WidgetTester tester) async {
    final flipTop = LighterSkin.defaultSkins
        .firstWhere((s) => s.id == 'skin_flip_top');
    final state = createTestViewModel(initialSkin: flipTop);

    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(home: ConcertScreen()),
      ),
    );
    await tester.pump();

    final bodySize = tester.getSize(find.byType(LighterBodyWidget));
    // Flip-Top is now square, filling ~290px wide on 375px mobile screen (vastly larger than old 170px)
    expect(bodySize.width, greaterThan(280.0));
    expect(bodySize.height, greaterThan(280.0));

    final bodyBottom = tester.getBottomRight(find.byType(LighterBodyWidget)).dy;
    expect(bodyBottom, greaterThan(600.0));
  });

  testWidgets(
      'ConcertScreen constrains lighter stage proportionally on desktop',
      (WidgetTester tester) async {
    final flipTop = LighterSkin.defaultSkins
        .firstWhere((s) => s.id == 'skin_flip_top');
    final state = createTestViewModel(initialSkin: flipTop);

    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(home: ConcertScreen()),
      ),
    );
    await tester.pump();

    final bodySize = tester.getSize(find.byType(LighterBodyWidget));
    // Capped proportionally within the 440px max stage width
    expect(bodySize.width, lessThanOrEqualTo(440.0));
    expect(bodySize.height, lessThanOrEqualTo(440.0));
  });

  testWidgets(
      'ConcertScreen resets flame tilt to default upright when toggling ignition off and on',
      (WidgetTester tester) async {
    final state = createTestViewModel();

    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(home: ConcertScreen()),
      ),
    );
    await tester.pump();

    // Verify initial flame tilt is zero
    var flameWidget = tester.widget<FlameWidget>(find.byType(FlameWidget));
    expect(flameWidget.tilt, Offset.zero);

    // Drag on the screen to tilt the flame
    await tester.drag(find.byType(ConcertScreen), const Offset(150, 0));
    await tester.pump(const Duration(milliseconds: 350));

    // Flame should now be tilted
    flameWidget = tester.widget<FlameWidget>(find.byType(FlameWidget));
    expect(flameWidget.tilt.dx, isNot(0.0));

    // Lift gesture finger
    await tester.pump();

    // Turn off lighter via ignite toggle button
    final igniteToggle = find.byKey(const Key('ignite_toggle_button'));
    await tester.tap(igniteToggle);
    await tester.pump(const Duration(milliseconds: 350));
    expect(state.isIgnited, false);

    // While unlit, dragging should not modify tilt
    final unlitGesture = await tester.startGesture(const Offset(187, 200));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await unlitGesture.moveBy(const Offset(-30, 0));
      await tester.pump();
    }
    flameWidget = tester.widget<FlameWidget>(find.byType(FlameWidget));
    expect(flameWidget.tilt, Offset.zero);
    await unlitGesture.up();
    await tester.pump();

    // Reignite lighter via ignite toggle button
    await tester.tap(igniteToggle);
    await tester.pump(const Duration(milliseconds: 350));
    expect(state.isIgnited, true);

    // Flame tilt must be reset to Offset.zero upon reignition
    flameWidget = tester.widget<FlameWidget>(find.byType(FlameWidget));
    expect(flameWidget.tilt, Offset.zero);
  });

  testWidgets(
      'ConcertScreen closes Flip-Top lid and snuffs flame on fast fling right',
      (WidgetTester tester) async {
    final flipTop = LighterSkin.defaultSkins
        .firstWhere((s) => s.bodyType == LighterBodyType.flipTop);
    final state = createTestViewModel(initialSkin: flipTop);

    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(home: ConcertScreen()),
      ),
    );
    await tester.pump();

    expect(state.isLidOpen, true);
    expect(state.isIgnited, true);

    // Fast fling to the right (velocity > 900 px/s)
    await tester.fling(
        find.byType(ConcertScreen), const Offset(200, 0), 1200.0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(state.isLidOpen, false);
    expect(state.isIgnited, false);
  });

  testWidgets('ConcertScreen opens Flip-Top lid on fast fling left or body tap',
      (WidgetTester tester) async {
    final flipTop = LighterSkin.defaultSkins
        .firstWhere((s) => s.bodyType == LighterBodyType.flipTop);
    final state = createTestViewModel(initialSkin: flipTop);
    state.setLidOpen(false);

    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(home: ConcertScreen()),
      ),
    );
    await tester.pump();

    expect(state.isLidOpen, false);

    // Fast fling to the left (velocity < -900 px/s)
    await tester.fling(
        find.byType(ConcertScreen), const Offset(-200, 0), 1200.0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(state.isLidOpen, true);
    expect(state.isIgnited, false);

    // Close lid again
    state.setLidOpen(false);
    await tester.pump();
    expect(state.isLidOpen, false);

    // Tap lighter body to open
    await tester.tap(find.byType(LighterBodyWidget));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(state.isLidOpen, true);
    expect(state.isIgnited, false);
  });

  testWidgets('ConcertScreen toggles zoom on double tap',
      (WidgetTester tester) async {
    final state = createTestViewModel();

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.zoom, LighterZoom.full);

    // Double tap the screen
    await tester.tap(find.byType(ConcertScreen));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byType(ConcertScreen));
    await tester.pump(const Duration(milliseconds: 300));

    expect(state.zoom, LighterZoom.closeUp);

    // Double tap again to return to full
    await tester.tap(find.byType(ConcertScreen));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byType(ConcertScreen));
    await tester.pump(const Duration(milliseconds: 300));

    expect(state.zoom, LighterZoom.full);
  });

  testWidgets(
      'ConcertScreen initializes with closeUp zoom when state.zoom is closeUp',
      (WidgetTester tester) async {
    final state = createTestViewModel(initialZoom: LighterZoom.closeUp);

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );
    await tester.pump();

    // Verify closeUp zoom is active immediately on launch
    expect(state.zoom, LighterZoom.closeUp);
  });

  testWidgets(
      'ConcertScreen centers flame horizontally and retains visible lid in closeUp zoom on Flip-Top',
      (WidgetTester tester) async {
    final flipTop = LighterSkin.defaultSkins
        .firstWhere((s) => s.bodyType == LighterBodyType.flipTop);
    final state = createTestViewModel(
        initialSkin: flipTop, initialZoom: LighterZoom.closeUp);

    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );
    await tester.pump();

    // Verify flame center is horizontally centered on the screen (375 / 2 = 187.5)
    final flameCenter = tester.getCenter(find.byType(FlameWidget)).dx;
    expect(flameCenter, closeTo(187.5, 2.0));

    // Verify lid remains visible in LighterBodyWidget (both body and lid images rendered)
    expect(
      find.descendant(
        of: find.byType(LighterBodyWidget),
        matching: find.byType(Image),
      ),
      findsNWidgets(2),
    );
  });

  testWidgets(
      'ConcertScreen keeps flame within screen bounds below top bar in closeUp zoom for Classic',
      (WidgetTester tester) async {
    final classic = LighterSkin.defaultSkins
        .firstWhere((s) => s.bodyType == LighterBodyType.classic);
    final state =
        createTestViewModel(initialSkin: classic, initialZoom: LighterZoom.closeUp);

    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );
    await tester.pump();

    final flameRect = tester.getRect(find.byType(FlameWidget));
    // Top bar is at least 60px + padding. Flame top must be >= 80.0 (below top bar)
    expect(flameRect.top, greaterThanOrEqualTo(80.0));
  });

  testWidgets(
      'ConcertScreen keeps flame within screen bounds below top bar in closeUp zoom for Flip-Top',
      (WidgetTester tester) async {
    final flipTop = LighterSkin.defaultSkins
        .firstWhere((s) => s.bodyType == LighterBodyType.flipTop);
    final state = createTestViewModel(
        initialSkin: flipTop, initialZoom: LighterZoom.closeUp);

    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );
    await tester.pump();

    final flameRect = tester.getRect(find.byType(FlameWidget));
    // Flame top must be >= 80.0 (below top bar)
    expect(flameRect.top, greaterThanOrEqualTo(80.0));
  });

  testWidgets(
      'ConcertScreen keeps flame below top bar on compact 320x568 screen in closeUp zoom',
      (WidgetTester tester) async {
    final classic = LighterSkin.defaultSkins
        .firstWhere((s) => s.bodyType == LighterBodyType.classic);
    final state =
        createTestViewModel(initialSkin: classic, initialZoom: LighterZoom.closeUp);

    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );
    await tester.pump();

    final flameRect = tester.getRect(find.byType(FlameWidget));
    // With 0 padding, topBar is 60px. Flame top must be >= 60.0
    expect(flameRect.top, greaterThanOrEqualTo(60.0));
  });

  testWidgets(
      'ConcertScreen scales flame and keeps it below top bar on large 800x1200 screen in closeUp zoom',
      (WidgetTester tester) async {
    final flipTop = LighterSkin.defaultSkins
        .firstWhere((s) => s.bodyType == LighterBodyType.flipTop);
    final state = createTestViewModel(
        initialSkin: flipTop, initialZoom: LighterZoom.closeUp);

    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );
    await tester.pump();

    final flameRect = tester.getRect(find.byType(FlameWidget));
    expect(flameRect.top, greaterThanOrEqualTo(60.0));
  });

  testWidgets(
      'invoking vm.setManualTilt updates flame and ambient glow tilt without rebuilding top action bar or bottom tip',
      (WidgetTester tester) async {
    final vm = createTestViewModel();

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: vm,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );
    await tester.pump();

    // Verify initial tilt
    final initialFlame = tester.widget<FlameWidget>(find.byType(FlameWidget));
    expect(initialFlame.tilt, equals(Offset.zero));
    expect(find.byType(AmbientGlowWidget), findsOneWidget);
    final initialGlowContainer = tester
        .widget<Container>(find.byKey(const Key('ambient_glow_container')));
    final initialDecoration = initialGlowContainer.decoration as BoxDecoration;
    final initialGradient = initialDecoration.gradient as RadialGradient;
    expect(
      initialGradient.center,
      equals(const Alignment(0.0, -0.2 - (-1.0) * 0.20)),
    );

    final topButtonFinder = find.byKey(const Key('ignite_toggle_button'));
    final initialTopButton = tester.widget(topButtonFinder);

    final tipFinder = find.text('Tilt device or drag screen to sway flame');
    final initialTip = tester.widget(tipFinder);

    // Apply manual tilt update
    vm.setManualTilt(0.5, 0.5);
    await tester.pump();

    // Flame and glow tilt must update
    final updatedFlame = tester.widget<FlameWidget>(find.byType(FlameWidget));
    expect(updatedFlame.tilt, equals(const Offset(0.5, 0.5)));
    final updatedGlowContainer = tester
        .widget<Container>(find.byKey(const Key('ambient_glow_container')));
    final updatedDecoration = updatedGlowContainer.decoration as BoxDecoration;
    final updatedGradient = updatedDecoration.gradient as RadialGradient;
    expect(
      updatedGradient.center,
      equals(const Alignment(0.175, -0.1)),
    );

    // Top action bar and bottom tip label must NOT have rebuilt (same widget instances)
    final afterTiltTopButton = tester.widget(topButtonFinder);
    expect(identical(afterTiltTopButton, initialTopButton), isTrue);

    final afterTiltTip = tester.widget(tipFinder);
    expect(identical(afterTiltTip, initialTip), isTrue);
  });

  testWidgets(
      'updating custom color consecutively updates FlameWidget.profile.mainBodyColor on both calls',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final vm = createTestViewModel();

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: vm,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );
    await tester.pump();

    await vm.updateCustomColor(const Color(0xFF00FF00));
    await tester.pump();

    final firstFlame = tester.widget<FlameWidget>(find.byType(FlameWidget));
    expect(firstFlame.profile.mainBodyColor, equals(const Color(0xFF00FF00)));

    await vm.updateCustomColor(const Color(0xFFFF00FF));
    await tester.pump();

    final secondFlame = tester.widget<FlameWidget>(find.byType(FlameWidget));
    expect(secondFlame.profile.mainBodyColor, equals(const Color(0xFFFF00FF)));
  });

  testWidgets(
      'sensor tilt updates while vm.isIgnited == false do not rebuild LighterBodyWidget',
      (WidgetTester tester) async {
    final sensorService = SensorService(autoStart: false);
    addTearDown(sensorService.dispose);
    final vm = ConcertStageViewModel(
      skinRepository: const StaticLighterSkinRepository(),
      profileRepository: const StaticFlameProfileRepository(),
      colorHistoryRepository: DefaultColorHistoryRepository(
        storageService: SharedPreferencesColorStorageService(),
      ),
      sensorService: sensorService,
      hapticService: const HapticService(),
      isIgnited: false,
      autoStartSensors: true,
    );
    addTearDown(vm.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: vm,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(vm.isIgnited, isFalse);
    final initialBody =
        tester.widget<LighterBodyWidget>(find.byType(LighterBodyWidget));

    // Emit a sensor tilt update while extinguished
    sensorService.setManualTilt(0.45, 0.75);
    await tester.pump();

    expect(vm.tilt, equals(const Offset(0.45, 0.75)));
    final afterTiltBody =
        tester.widget<LighterBodyWidget>(find.byType(LighterBodyWidget));
    expect(identical(afterTiltBody, initialBody), isTrue);
  });

  testWidgets(
      'ConcertScreen renders Utility Wand in both normal and close-up zoom modes',
      (WidgetTester tester) async {
    final state = createTestViewModel(initialZoom: LighterZoom.full);

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );
    await tester.pump();

    final wand =
        LighterSkin.defaultSkins.firstWhere((s) => s.id == 'skin_wand');
    state.selectSkin(wand);
    await tester.pump();

    // Verify LighterBodyWidget has wand skin in normal zoom
    final bodyWidgetNormal =
        tester.widget<LighterBodyWidget>(find.byType(LighterBodyWidget));
    expect(bodyWidgetNormal.skin.id, 'skin_wand');
    expect(bodyWidgetNormal.skin.bodyType, LighterBodyType.utility);
    expect(
      find.descendant(
        of: find.byType(LighterBodyWidget),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );

    // Switch to close-up zoom
    state.setZoom(LighterZoom.closeUp);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify LighterBodyWidget still renders wand skin in close-up
    expect(state.zoom, LighterZoom.closeUp);
    final bodyWidgetCloseUp =
        tester.widget<LighterBodyWidget>(find.byType(LighterBodyWidget));
    expect(bodyWidgetCloseUp.skin.id, 'skin_wand');
    expect(
      find.descendant(
        of: find.byType(LighterBodyWidget),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'ConcertScreen auto-hides top bar while ignited and reveals on touch or extinguish',
      (WidgetTester tester) async {
    final state = createTestViewModel();

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(
            topBarAutoHideDelay: Duration(seconds: 4),
          ),
        ),
      ),
    );
    await tester.pump();

    // Initially visible
    expect(
      tester
          .widget<AnimatedOpacity>(find.byKey(const Key('top_bar_opacity')))
          .opacity,
      1.0,
    );

    // Still visible before 4s
    await tester.pump(const Duration(seconds: 3));
    expect(
      tester
          .widget<AnimatedOpacity>(find.byKey(const Key('top_bar_opacity')))
          .opacity,
      1.0,
    );

    // Hidden after 4s of inactivity while ignited
    await tester.pump(const Duration(seconds: 2));
    expect(
      tester
          .widget<AnimatedOpacity>(find.byKey(const Key('top_bar_opacity')))
          .opacity,
      0.0,
    );
    expect(
      tester
          .widget<AnimatedOpacity>(find.byKey(const Key('bottom_tip_opacity')))
          .opacity,
      0.0,
    );

    // Tapping empty stage area reveals controls again
    await tester.tapAt(const Offset(20, 300));
    await tester.pump();
    expect(
      tester
          .widget<AnimatedOpacity>(find.byKey(const Key('top_bar_opacity')))
          .opacity,
      1.0,
    );

    // Extinguishing keeps controls permanently visible past the auto-hide delay
    state.extinguishFlame();
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));
    expect(
      tester
          .widget<AnimatedOpacity>(find.byKey(const Key('top_bar_opacity')))
          .opacity,
      1.0,
    );
  });

  testWidgets(
      'ConcertScreen hidden top bar blocks taps with IgnorePointer and ExcludeSemantics',
      (WidgetTester tester) async {
    final state = createTestViewModel();

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(
            topBarAutoHideDelay: Duration(seconds: 4),
          ),
        ),
      ),
    );
    await tester.pump();

    // Advance past auto-hide delay
    await tester.pump(const Duration(seconds: 5));
    expect(
      tester
          .widget<AnimatedOpacity>(find.byKey(const Key('top_bar_opacity')))
          .opacity,
      0.0,
    );

    // Hidden top bar must exclude semantics
    final excludeSemantics = tester.widget<ExcludeSemantics>(
      find
          .ancestor(
            of: find.byKey(const Key('top_bar_opacity')),
            matching: find.byType(ExcludeSemantics),
          )
          .first,
    );
    expect(excludeSemantics.excluding, isTrue);

    // Tapping the hidden ignite button must wake controls WITHOUT extinguishing
    final igniteCenter =
        tester.getCenter(find.byKey(const Key('ignite_toggle_button')));
    await tester.tapAt(igniteCenter);
    await tester.pump(const Duration(milliseconds: 350));

    expect(state.isIgnited, isTrue);
    expect(
      tester
          .widget<AnimatedOpacity>(find.byKey(const Key('top_bar_opacity')))
          .opacity,
      1.0,
    );
  });

  testWidgets(
      'ConcertScreen keeps controls visible during sustained drag and CustomizerSheet',
      (WidgetTester tester) async {
    final state = createTestViewModel();

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(
            topBarAutoHideDelay: Duration(seconds: 4),
          ),
        ),
      ),
    );
    await tester.pump();

    // Hold pointer down and drag for >4 seconds without lifting
    final gesture = await tester.startGesture(const Offset(100, 300));
    await tester.pump(const Duration(seconds: 2));
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump(const Duration(seconds: 3));
    expect(
      tester
          .widget<AnimatedOpacity>(find.byKey(const Key('top_bar_opacity')))
          .opacity,
      1.0,
    );

    // Release pointer -> auto-hides after 4s
    await gesture.up();
    await tester.pump(const Duration(seconds: 5));
    expect(
      tester
          .widget<AnimatedOpacity>(find.byKey(const Key('top_bar_opacity')))
          .opacity,
      0.0,
    );

    // Reveal and open CustomizerSheet -> stays visible past 4s while sheet open
    await tester.tapAt(const Offset(20, 300));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 5));
    expect(
      tester
          .widget<AnimatedOpacity>(find.byKey(const Key('top_bar_opacity')))
          .opacity,
      1.0,
    );

    // Dismiss CustomizerSheet -> auto-hides again after 4s
    await tester.tapAt(const Offset(20, 20));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 5));
    expect(
      tester
          .widget<AnimatedOpacity>(find.byKey(const Key('top_bar_opacity')))
          .opacity,
      0.0,
    );
  });

  testWidgets(
      'ConcertScreen renders Wax Candle in Full and Close-Up zoom, accepts flame profiles, and shows candle tip when unlit',
      (WidgetTester tester) async {
    final state = createTestViewModel();

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );
    await tester.pump();

    final candle =
        LighterSkin.defaultSkins.firstWhere((s) => s.id == 'skin_candle');
    state.selectSkin(candle);
    await tester.pump();

    final bodyWidget =
        tester.widget<LighterBodyWidget>(find.byType(LighterBodyWidget));
    expect(bodyWidget.skin.id, 'skin_candle');
    expect(bodyWidget.skin.bodyType, LighterBodyType.candle);

    // Switch flame profile while candle is selected
    final copper = const StaticFlameProfileRepository()
        .findProfileByIdOrName('flame_electric_blue')!;
    state.selectProfile(copper);
    await tester.pump();
    expect(state.activeProfile.id, 'flame_electric_blue');

    // Tap candle body in Full zoom to extinguish and verify candle-specific bottom tip
    await tester.tap(find.byType(LighterBodyWidget));
    await tester.pump(const Duration(milliseconds: 350));
    expect(state.isIgnited, isFalse);
    expect(find.text('Tap candle to light'), findsOneWidget);

    // Tap candle body again to re-light
    await tester.tap(find.byType(LighterBodyWidget));
    await tester.pump(const Duration(milliseconds: 350));
    expect(state.isIgnited, isTrue);

    // Switch to close-up zoom
    state.setZoom(LighterZoom.closeUp);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.zoom, LighterZoom.closeUp);
    expect(
      tester.widget<LighterBodyWidget>(find.byType(LighterBodyWidget)).skin.id,
      'skin_candle',
    );
  });
}
