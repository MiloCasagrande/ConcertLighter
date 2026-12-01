// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:concert_lighter/data/repositories/color_history_repository.dart';
import 'package:concert_lighter/data/repositories/flame_profile_repository.dart';
import 'package:concert_lighter/data/repositories/lighter_skin_repository.dart';
import 'package:concert_lighter/data/services/color_storage_service.dart';
import 'package:concert_lighter/data/services/haptic_service.dart';
import 'package:concert_lighter/data/services/sensor_service.dart';
import 'package:concert_lighter/ui/features/concert_stage/view_models/concert_stage_view_model.dart';
import 'package:concert_lighter/ui/features/customizer/views/customizer_sheet.dart';

ConcertStageViewModel _createTestViewModel({double flickerIntensity = 1.0}) {
  return ConcertStageViewModel(
    skinRepository: const StaticLighterSkinRepository(),
    profileRepository: const StaticFlameProfileRepository(),
    colorHistoryRepository: DefaultColorHistoryRepository(
      storageService: SharedPreferencesColorStorageService(),
    ),
    sensorService: SensorService(autoStart: false),
    hapticService: const HapticService(),
    autoStartSensors: false,
    flickerIntensity: flickerIntensity,
  );
}

void main() {
  testWidgets('Flame intensity slider displays and updates vm.flickerIntensity on drag',
      (WidgetTester tester) async {
    final vm = _createTestViewModel(flickerIntensity: 1.0);

    await tester.pumpWidget(
      ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: vm,
        child: const MaterialApp(
          home: Scaffold(
            body: CustomizerSheet(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final sliderFinder = find.byKey(const Key('flame_intensity_slider'));
    expect(sliderFinder, findsOneWidget);

    final sliderWidget = tester.widget<Slider>(sliderFinder);
    expect(sliderWidget.min, 0.5);
    expect(sliderWidget.max, 1.4);
    expect(sliderWidget.value, 1.0);

    // Drag the slider to the right
    await tester.drag(sliderFinder, const Offset(100.0, 0.0));
    await tester.pumpAndSettle();

    expect(vm.flickerIntensity, greaterThan(1.0));

    // Drag the slider to the left
    await tester.drag(sliderFinder, const Offset(-200.0, 0.0));
    await tester.pumpAndSettle();

    expect(vm.flickerIntensity, lessThan(1.0));

    vm.dispose();
  });
}
