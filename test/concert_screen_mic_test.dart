// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:concert_lighter/data/repositories/flame_profile_repository.dart';
import 'package:concert_lighter/data/repositories/lighter_skin_repository.dart';
import 'package:concert_lighter/ui/features/concert_stage/view_models/concert_stage_view_model.dart';
import 'package:concert_lighter/ui/features/concert_stage/views/concert_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'test_helpers/fake_audio_service.dart';
import 'test_helpers/fake_breath_detection_service.dart';
import 'test_helpers/fake_camera_service.dart';
import 'test_helpers/fake_stage_services.dart';

void main() {
  late FakeCameraService fakeCameraService;
  late FakeBreathDetectionService fakeBreathService;
  late FakeAudioService fakeAudioService;

  setUp(() {
    fakeCameraService = FakeCameraService();
    fakeBreathService = FakeBreathDetectionService();
    fakeAudioService = FakeAudioService();
  });

  tearDown(() {
    fakeCameraService.dispose();
    fakeBreathService.dispose();
  });

  ConcertStageViewModel createViewModel({
    Future<PermissionStatus> Function()? microphonePermissionRequester,
    bool isMicBlowoutEnabled = false,
  }) {
    return ConcertStageViewModel(
      skinRepository: const StaticLighterSkinRepository(),
      profileRepository: const StaticFlameProfileRepository(),
      colorHistoryRepository: FakeColorHistoryRepository(),
      sensorService: FakeSensorService(),
      hapticService: FakeHapticService(),
      cameraService: fakeCameraService,
      breathService: fakeBreathService,
      audioService: fakeAudioService,
      microphonePermissionRequester: microphonePermissionRequester ??
          (() async => PermissionStatus.granted),
      isMicBlowoutEnabled: isMicBlowoutEnabled,
      autoStartSensors: false,
    );
  }

  Widget createWidgetUnderTest(ConcertStageViewModel viewModel) {
    return ChangeNotifierProvider<ConcertStageViewModel>.value(
      value: viewModel,
      child: const MaterialApp(
        home: ConcertScreen(),
      ),
    );
  }

  group('ConcertScreen Microphone Toggle Button', () {
    testWidgets('renders mic toggle button in top action bar with proper state icon',
        (tester) async {
      final viewModel = createViewModel(isMicBlowoutEnabled: false);

      await tester.pumpWidget(createWidgetUnderTest(viewModel));
      await tester.pump();

      final micButtonFinder = find.byKey(const Key('mic_toggle_button'));
      expect(micButtonFinder, findsOneWidget);

      final icon = tester.widget<Icon>(
        find.descendant(of: micButtonFinder, matching: find.byType(Icon)),
      );
      expect(icon.icon, Icons.mic_off_outlined);
      expect(icon.color, Colors.white60);
    });

    testWidgets('tapping mic toggle button toggles mic blowout on and off',
        (tester) async {
      final viewModel = createViewModel(
        isMicBlowoutEnabled: false,
        microphonePermissionRequester: () async => PermissionStatus.granted,
      );

      await tester.pumpWidget(createWidgetUnderTest(viewModel));
      await tester.pump();

      final micButtonFinder = find.byKey(const Key('mic_toggle_button'));

      // 1. Initially disabled
      expect(viewModel.isMicBlowoutEnabled, isFalse);
      expect(find.byIcon(Icons.mic_off_outlined), findsOneWidget);

      // 2. Tap to enable
      await tester.tap(micButtonFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(viewModel.isMicBlowoutEnabled, isTrue);
      expect(fakeBreathService.isListening, isTrue);
      expect(find.byIcon(Icons.mic), findsOneWidget);

      // 3. Tap to disable
      await tester.tap(micButtonFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(viewModel.isMicBlowoutEnabled, isFalse);
      expect(fakeBreathService.isListening, isFalse);
      expect(find.byIcon(Icons.mic_off_outlined), findsOneWidget);
    });

    testWidgets(
        'tapping mic toggle button when permission is denied shows mic_permission_snackbar with Settings action',
        (tester) async {
      final viewModel = createViewModel(
        isMicBlowoutEnabled: false,
        microphonePermissionRequester: () async => PermissionStatus.denied,
      );

      await tester.pumpWidget(createWidgetUnderTest(viewModel));
      await tester.pump();

      final micButtonFinder = find.byKey(const Key('mic_toggle_button'));
      await tester.tap(micButtonFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));

      expect(viewModel.isMicBlowoutEnabled, isFalse);
      expect(find.byKey(const Key('mic_permission_snackbar')), findsOneWidget);
      expect(
        find.text('Microphone permission is required for Blow to Extinguish.'),
        findsOneWidget,
      );
      expect(find.text('Settings'), findsOneWidget);

      await tester.tap(find.text('Settings'));
      await tester.pump();
      expect(fakeCameraService.openAppSettingsCallCount, 1);
    });
  });

  group('ConcertScreen Sound Toggle Button', () {
    testWidgets('renders sound toggle button in top action bar with proper state icon',
        (tester) async {
      final viewModel = createViewModel();

      await tester.pumpWidget(createWidgetUnderTest(viewModel));
      await tester.pump();

      final soundButtonFinder = find.byKey(const Key('sound_toggle_button'));
      expect(soundButtonFinder, findsOneWidget);

      final icon = tester.widget<Icon>(
        find.descendant(of: soundButtonFinder, matching: find.byType(Icon)),
      );
      expect(icon.icon, Icons.volume_up);
      expect(icon.color, Colors.white);
    });

    testWidgets('tapping sound toggle button toggles sound effects on and off',
        (tester) async {
      final viewModel = createViewModel();

      await tester.pumpWidget(createWidgetUnderTest(viewModel));
      await tester.pump();

      final soundButtonFinder = find.byKey(const Key('sound_toggle_button'));

      // 1. Initially enabled
      expect(viewModel.isSoundEnabled, isTrue);
      expect(find.byIcon(Icons.volume_up), findsOneWidget);

      // 2. Tap to mute
      await tester.tap(soundButtonFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(viewModel.isSoundEnabled, isFalse);
      expect(find.byIcon(Icons.volume_off_outlined), findsOneWidget);

      // 3. Tap to unmute
      await tester.tap(soundButtonFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(viewModel.isSoundEnabled, isTrue);
      expect(find.byIcon(Icons.volume_up), findsOneWidget);
    });
  });
}
