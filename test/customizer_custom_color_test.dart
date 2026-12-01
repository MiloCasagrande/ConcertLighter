// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:concert_lighter/main.dart';
import 'package:concert_lighter/data/repositories/lighter_skin_repository.dart';
import 'package:concert_lighter/data/repositories/flame_profile_repository.dart';
import 'package:concert_lighter/data/repositories/color_history_repository.dart';
import 'package:concert_lighter/data/services/color_storage_service.dart';
import 'package:concert_lighter/data/services/sensor_service.dart';
import 'package:concert_lighter/data/services/haptic_service.dart';
import 'package:concert_lighter/ui/features/concert_stage/view_models/concert_stage_view_model.dart';
import 'package:concert_lighter/ui/features/customizer/views/customizer_sheet.dart';

ConcertStageViewModel createTestViewModel({
  Color? initialCustomColor,
}) {
  final vm = ConcertStageViewModel(
    skinRepository: const StaticLighterSkinRepository(),
    profileRepository: const StaticFlameProfileRepository(),
    colorHistoryRepository: DefaultColorHistoryRepository(
      storageService: SharedPreferencesColorStorageService(),
    ),
    sensorService: SensorService(autoStart: false),
    hapticService: const HapticService(),
    autoStartSensors: false,
  );
  return vm;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'CustomizerSheet renders Custom fuel chip and allows selecting/editing color',
      (WidgetTester tester) async {
    final state = createTestViewModel();
    await state.loadPreferences();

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

    // Verify "Custom" fuel chip exists
    final customChip = find.byKey(const Key('custom_fuel_chip'));
    expect(customChip, findsOneWidget);

    await tester.ensureVisible(customChip);
    await tester.pumpAndSettle();

    // Tap Custom chip
    await tester.tap(customChip);
    await tester.pumpAndSettle();

    expect(state.isCustomProfileActive, isTrue);
    expect(state.activeProfile.id, 'flame_custom');

    // Tap edit icon on Custom chip to open dialog
    final editIcon = find.byKey(const Key('custom_fuel_edit_button'));
    expect(editIcon, findsOneWidget);
    expect(find.byTooltip('Edit custom flame color'), findsOneWidget);
    expect(find.bySemanticsLabel('Edit custom flame color'), findsOneWidget);
    await tester.tap(editIcon);
    await tester.pumpAndSettle();

    expect(find.text('Custom Flame Color'), findsOneWidget);
  });

  testWidgets('Confirming dialog updates state custom color and active profile',
      (WidgetTester tester) async {
    final state = createTestViewModel();
    await state.loadPreferences();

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

    // Select custom chip
    final customChip = find.byKey(const Key('custom_fuel_chip'));
    await tester.ensureVisible(customChip);
    await tester.pumpAndSettle();
    await tester.tap(customChip);
    await tester.pumpAndSettle();

    // Tap edit button to open dialog
    await tester.tap(find.byKey(const Key('custom_fuel_edit_button')));
    await tester.pumpAndSettle();

    // Tap Done button in dialog
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(state.isCustomProfileActive, isTrue);
  });

  testWidgets(
      'Tapping Custom fuel chip when already selected opens dialog, Cancel keeps color',
      (WidgetTester tester) async {
    final state = createTestViewModel();
    await state.loadPreferences();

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

    final customChip = find.byKey(const Key('custom_fuel_chip'));
    await tester.ensureVisible(customChip);
    await tester.pumpAndSettle();

    // First tap selects custom
    await tester.tap(customChip);
    await tester.pumpAndSettle();
    expect(state.isCustomProfileActive, isTrue);

    final initialColor = state.customFlameColor;

    // Second tap on already selected chip opens dialog
    await tester.tap(customChip);
    await tester.pumpAndSettle();
    expect(find.text('Custom Flame Color'), findsOneWidget);

    // Tap Cancel
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Custom Flame Color'), findsNothing);
    expect(state.customFlameColor, initialColor);
  });

  testWidgets('ConcertLighterApp loads persisted custom color on startup',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'custom_flame_color': 0xFF00FF00,
    });

    await tester.pumpWidget(const ConcertLighterApp());
    await tester.pump(const Duration(milliseconds: 100));

    final element = tester.element(find.byType(MaterialApp));
    final state = Provider.of<ConcertStageViewModel>(element, listen: false);

    expect(state.customFlameColor, const Color(0xFF00FF00));
  });
}
