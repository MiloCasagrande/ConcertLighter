// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:camera/camera.dart';
import 'package:concert_lighter/data/repositories/flame_profile_repository.dart';
import 'package:concert_lighter/data/repositories/lighter_skin_repository.dart';
import 'package:concert_lighter/data/services/camera_service.dart';
import 'test_helpers/fake_camera_service.dart';
import 'test_helpers/fake_stage_services.dart';
import 'package:concert_lighter/ui/core/ambient_glow_widget.dart';
import 'package:concert_lighter/ui/core/flame_widget.dart';
import 'package:concert_lighter/ui/features/concert_stage/view_models/concert_stage_view_model.dart';
import 'package:concert_lighter/ui/features/concert_stage/views/camera_background_widget.dart';
import 'package:concert_lighter/ui/features/concert_stage/views/camera_permission_dialog.dart';
import 'package:concert_lighter/ui/features/concert_stage/views/concert_screen.dart';
import 'package:concert_lighter/ui/features/customizer/views/customizer_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _TestCameraController extends ValueNotifier<CameraValue>
    implements CameraController {
  _TestCameraController(super.value);

  @override
  Widget buildPreview() {
    return const SizedBox(key: Key('mock_camera_preview_texture'));
  }

  @override
  Future<void> dispose() async {
    super.dispose();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const testCameraDescription = CameraDescription(
    name: 'back',
    lensDirection: CameraLensDirection.back,
    sensorOrientation: 90,
  );

  late _TestCameraController initializedController;
  late FakeCameraService fakeCameraService;

  setUp(() {
    initializedController = _TestCameraController(
      const CameraValue.uninitialized(testCameraDescription).copyWith(
        isInitialized: true,
        previewSize: const Size(1920, 1080),
      ),
    );
    fakeCameraService = FakeCameraService(
      initialStatus: CameraServiceStatus.ready,
      controller: initializedController,
    );
  });

  tearDown(() {
    initializedController.dispose();
    fakeCameraService.dispose();
  });

  ConcertStageViewModel createViewModel({
    CameraService? cameraService,
  }) {
    return ConcertStageViewModel(
      skinRepository: const StaticLighterSkinRepository(),
      profileRepository: const StaticFlameProfileRepository(),
      colorHistoryRepository: FakeColorHistoryRepository(),
      sensorService: FakeSensorService(),
      hapticService: FakeHapticService(),
      cameraService: cameraService ?? fakeCameraService,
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

  group('ConcertScreen Camera Integration', () {
    testWidgets('Top bar camera button toggles camera background in view model',
        (tester) async {
      final viewModel = createViewModel();

      await tester.pumpWidget(createWidgetUnderTest(viewModel));
      await tester.pump();

      // Camera toggle button should be present in top action bar
      final cameraButtonFinder = find.byKey(const Key('camera_toggle_button'));
      expect(cameraButtonFinder, findsOneWidget);

      // Initially disabled
      expect(viewModel.isCameraBackgroundEnabled, isFalse);
      expect(find.byIcon(Icons.videocam_off_outlined), findsOneWidget);

      // Tap camera button to enable
      await tester.tap(cameraButtonFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(viewModel.isCameraBackgroundEnabled, isTrue);
      expect(find.byIcon(Icons.videocam), findsOneWidget);

      // Tap camera button again to disable
      await tester.tap(cameraButtonFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(viewModel.isCameraBackgroundEnabled, isFalse);
      expect(find.byIcon(Icons.videocam_off_outlined), findsOneWidget);

      viewModel.dispose();
    });

    testWidgets(
        'CameraBackgroundWidget is in stack behind AmbientGlowWidget and lighter elements remain responsive',
        (tester) async {
      final viewModel = createViewModel();

      await tester.pumpWidget(createWidgetUnderTest(viewModel));
      await tester.pump();

      // CameraBackgroundWidget is placed in the widget tree
      expect(find.byType(CameraBackgroundWidget), findsOneWidget);
      expect(find.byType(AmbientGlowWidget), findsOneWidget);
      expect(find.byType(FlameWidget), findsOneWidget);

      // Stack contains CameraBackgroundWidget before AmbientGlowWidget
      final stackFinder = find.byType(Stack).first;
      final stackWidget = tester.widget<Stack>(stackFinder);
      final widgetTypes =
          stackWidget.children.map((w) => w.runtimeType).toList();

      final cameraIdx = widgetTypes.indexOf(CameraBackgroundWidget);
      final ambientIdx = widgetTypes.indexOf(AmbientGlowWidget);
      expect(cameraIdx, isNonNegative);
      expect(ambientIdx, isNonNegative);
      expect(cameraIdx, lessThan(ambientIdx));

      // Toggle camera on
      await tester.tap(find.byKey(const Key('camera_toggle_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Ambient glow and flame remain visible and mounted over camera
      expect(find.byType(CameraPreview), findsOneWidget);
      expect(find.byType(AmbientGlowWidget), findsOneWidget);
      expect(find.byType(FlameWidget), findsOneWidget);

      // Tap ignition toggle button to ensure gestures still work over camera
      await tester.tap(find.byKey(const Key('ignite_toggle_button')));
      await tester.pump(const Duration(milliseconds: 350));
      expect(viewModel.isIgnited, isFalse);

      viewModel.dispose();
    });

    testWidgets(
        'When permission is permanently denied, CameraPermissionDialog is displayed',
        (tester) async {
      final deniedCameraService = FakeCameraService(
        initialStatus: CameraServiceStatus.disabled,
        nextInitializeStatus: CameraServiceStatus.permanentlyDenied,
      );
      final viewModel = createViewModel(cameraService: deniedCameraService);

      await tester.pumpWidget(createWidgetUnderTest(viewModel));
      await tester.pump();

      expect(find.byType(CameraPermissionDialog), findsNothing);

      // Tap camera button to enable
      await tester.tap(find.byKey(const Key('camera_toggle_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));

      // Dialog should be shown
      expect(find.byType(CameraPermissionDialog), findsOneWidget);
      expect(find.text('Camera Access Required'), findsOneWidget);

      // Tap Cancel to dismiss
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(CameraPermissionDialog), findsNothing);

      viewModel.dispose();
      deniedCameraService.dispose();
    });

    testWidgets(
        'Lifecycle state changes route to handleAppLifecycle in view model',
        (tester) async {
      final viewModel = createViewModel();

      await tester.pumpWidget(createWidgetUnderTest(viewModel));
      await tester.pump();

      // Enable camera background
      await tester.tap(find.byKey(const Key('camera_toggle_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(viewModel.isCameraBackgroundEnabled, isTrue);

      final initialStopCount = fakeCameraService.stopCallCount;
      final initialInitCount = fakeCameraService.initializeCallCount;

      // Simulate app paused
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(fakeCameraService.stopCallCount, initialStopCount + 1);

      // Simulate app resumed
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(fakeCameraService.initializeCallCount, initialInitCount + 1);

      viewModel.dispose();
    });

    testWidgets('CustomizerSheet toggles camera background via switch',
        (tester) async {
      final viewModel = createViewModel();

      await tester.pumpWidget(
        ChangeNotifierProvider<ConcertStageViewModel>.value(
          value: viewModel,
          child: const MaterialApp(
            home: Scaffold(
              body: CustomizerSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find camera background switch
      final switchFinder = find.byKey(const Key('camera_background_switch'));
      expect(switchFinder, findsOneWidget);
      expect(find.text('Camera Background'), findsOneWidget);

      expect(viewModel.isCameraBackgroundEnabled, isFalse);

      // Tap switch to enable
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(viewModel.isCameraBackgroundEnabled, isTrue);

      // Tap switch to disable
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(viewModel.isCameraBackgroundEnabled, isFalse);

      viewModel.dispose();
    });
  });
}
