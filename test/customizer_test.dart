// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:concert_lighter/domain/models/flame_profile.dart';
import 'package:concert_lighter/domain/models/lighter_zoom.dart';
import 'package:concert_lighter/data/repositories/lighter_skin_repository.dart';
import 'package:concert_lighter/data/repositories/flame_profile_repository.dart';
import 'package:concert_lighter/data/repositories/color_history_repository.dart';
import 'package:concert_lighter/data/services/color_storage_service.dart';
import 'package:concert_lighter/data/services/sensor_service.dart';
import 'package:concert_lighter/data/services/haptic_service.dart';
import 'package:concert_lighter/ui/features/concert_stage/view_models/concert_stage_view_model.dart';
import 'package:concert_lighter/ui/features/customizer/views/customizer_sheet.dart';

ConcertStageViewModel createTestViewModel({
  FlameProfile? initialProfile,
  LighterZoom initialZoom = LighterZoom.full,
  Future<PermissionStatus> Function()? microphonePermissionRequester,
}) {
  return ConcertStageViewModel(
    skinRepository: const StaticLighterSkinRepository(),
    profileRepository: const StaticFlameProfileRepository(),
    colorHistoryRepository: DefaultColorHistoryRepository(
      storageService: SharedPreferencesColorStorageService(),
    ),
    sensorService: SensorService(autoStart: false),
    hapticService: const HapticService(),
    initialProfile: initialProfile,
    initialZoom: initialZoom,
    autoStartSensors: false,
    microphonePermissionRequester: microphonePermissionRequester,
  );
}

void main() {
  testWidgets('CustomizerSheet allows selecting skin and flame profile',
      (WidgetTester tester) async {
    final state = createTestViewModel();

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(
            body: CustomizerSheet(),
          ),
        ),
      ),
    );

    expect(find.text('Lighter Type'), findsOneWidget);
    expect(find.text('Fuel'), findsOneWidget);

    // Tap on Flip-Top skin
    await tester.tap(find.text('Flip-Top'));
    await tester.pumpAndSettle();
    expect(state.activeSkin.id, 'skin_flip_top');

    // Tap on Naphtha profile
    await tester.tap(find.text('Naphtha'));
    await tester.pumpAndSettle();
    expect(state.activeProfile.id, 'flame_naphtha');

    // Tap on Wax Candle skin
    await tester.ensureVisible(find.text('Wax Candle'));
    await tester.tap(find.text('Wax Candle'));
    await tester.pumpAndSettle();
    expect(state.activeSkin.id, 'skin_candle');
  });

  testWidgets(
      'CustomizerSheet automatically scrolls to focused combustible on open',
      (WidgetTester tester) async {
    final copper = const StaticFlameProfileRepository()
        .findProfileByIdOrName('flame_electric_blue');
    final state = createTestViewModel(initialProfile: copper);

    // Simulate narrow iPhone SE screen width (375x667)
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(
            body: CustomizerSheet(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Copper is immediately in view on narrow viewport and centered
    final copperFinder = find.text('Copper');
    expect(copperFinder, findsOneWidget);
    final copperRect = tester.getRect(copperFinder);
    expect(copperRect.left, greaterThan(0.0));
    expect(copperRect.right, lessThan(375.0));
  });

  testWidgets('CustomizerSheet allows selecting zoom view',
      (WidgetTester tester) async {
    final state = createTestViewModel();

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(
            body: CustomizerSheet(),
          ),
        ),
      ),
    );

    expect(find.text('View'), findsOneWidget);
    expect(find.text('Full'), findsOneWidget);
    expect(find.text('Close-Up'), findsOneWidget);

    // Tap Close-Up
    await tester.tap(find.text('Close-Up'));
    await tester.pumpAndSettle();
    expect(state.zoom, LighterZoom.closeUp);

    // Tap Full
    await tester.tap(find.text('Full'));
    await tester.pumpAndSettle();
    expect(state.zoom, LighterZoom.full);
  });

  testWidgets(
      'invoking vm.setManualTilt while CustomizerSheet is mounted does not rebuild sheet or chips',
      (WidgetTester tester) async {
    final state = createTestViewModel();

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(
            body: CustomizerSheet(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final customFuelFinder = find.byKey(const Key('custom_fuel_chip'));
    expect(customFuelFinder, findsOneWidget);
    final initialCustomChip = tester.widget(customFuelFinder);

    final viewTextFinder = find.text('View');
    expect(viewTextFinder, findsOneWidget);
    final initialViewText = tester.widget(viewTextFinder);

    // Apply manual tilt update
    state.setManualTilt(0.8, -0.2);
    await tester.pump();

    // Verify CustomizerSheet did not rebuild its content
    final afterTiltCustomChip = tester.widget(customFuelFinder);
    expect(identical(afterTiltCustomChip, initialCustomChip), isTrue);

    final afterTiltViewText = tester.widget(viewTextFinder);
    expect(identical(afterTiltViewText, initialViewText), isTrue);
  });

  testWidgets('CustomizerSheet toggles sound effects switch',
      (WidgetTester tester) async {
    final state = createTestViewModel();

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: CustomizerSheet()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sound Effects'), findsOneWidget);
    final switchFinder = find.byKey(const Key('sound_effects_switch'));
    expect(switchFinder, findsOneWidget);
    expect(state.isSoundEnabled, isTrue);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(state.isSoundEnabled, isFalse);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(state.isSoundEnabled, isTrue);
  });

  testWidgets(
      'CustomizerSheet renders Blow to Extinguish switch and toggles mic blowout',
      (WidgetTester tester) async {
    final state = createTestViewModel(
      microphonePermissionRequester: () async => PermissionStatus.granted,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: CustomizerSheet()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Blow to Extinguish'), findsOneWidget);
    final switchFinder = find.byKey(const Key('mic_blowout_switch'));
    expect(switchFinder, findsOneWidget);
    expect(state.isMicBlowoutEnabled, isFalse);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(state.isMicBlowoutEnabled, isTrue);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(state.isMicBlowoutEnabled, isFalse);
  });
}
