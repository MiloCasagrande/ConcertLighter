// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:camera/camera.dart';
import 'package:concert_lighter/data/repositories/color_history_repository.dart';
import 'package:concert_lighter/data/repositories/flame_profile_repository.dart';
import 'package:concert_lighter/data/repositories/lighter_skin_repository.dart';
import 'package:concert_lighter/data/services/camera_service.dart';
import 'test_helpers/fake_camera_service.dart';
import 'package:concert_lighter/data/services/haptic_service.dart';
import 'package:concert_lighter/data/services/sensor_service.dart';
import 'package:concert_lighter/ui/features/concert_stage/view_models/concert_stage_view_model.dart';
import 'package:concert_lighter/ui/features/concert_stage/views/camera_background_widget.dart';
import 'package:concert_lighter/ui/features/concert_stage/views/camera_permission_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeColorHistoryRepository implements ColorHistoryRepository {
  @override
  Future<Color?> getSavedCustomColor() async => null;
  @override
  Future<List<Color>> getRecentColors() async => [];
  @override
  Future<void> saveColorSelection(Color newColor) async {}
}

class _FakeSensorService extends SensorService {
  _FakeSensorService() : super(autoStart: false);
}

class _FakeHapticService extends HapticService {
  @override
  void igniteFeedback() {}
  @override
  void lightImpact() {}
  @override
  void heavyImpact() {}
  @override
  void lightClick() {}
}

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
  late _TestCameraController uninitializedController;

  setUp(() {
    initializedController = _TestCameraController(
      const CameraValue.uninitialized(testCameraDescription).copyWith(
        isInitialized: true,
        previewSize: const Size(1920, 1080),
      ),
    );

    uninitializedController = _TestCameraController(
      const CameraValue.uninitialized(testCameraDescription),
    );
  });

  tearDown(() {
    initializedController.dispose();
    uninitializedController.dispose();
  });

  ConcertStageViewModel createViewModel({
    required FakeCameraService cameraService,
  }) {
    return ConcertStageViewModel(
      skinRepository: const StaticLighterSkinRepository(),
      profileRepository: const StaticFlameProfileRepository(),
      colorHistoryRepository: _FakeColorHistoryRepository(),
      sensorService: _FakeSensorService(),
      hapticService: _FakeHapticService(),
      cameraService: cameraService,
      autoStartSensors: false,
    );
  }

  group('CameraBackgroundWidget', () {
    testWidgets('renders fallback SizedBox.shrink when isEnabled is false',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CameraBackgroundWidget(
              isEnabled: false,
              status: CameraServiceStatus.ready,
              controller: initializedController,
            ),
          ),
        ),
      );

      expect(find.byType(CameraPreview), findsNothing);
      expect(find.byKey(const Key('camera_vignette_overlay')), findsNothing);
      expect(find.byType(SizedBox), findsOneWidget);
    });

    testWidgets(
        'renders fallback SizedBox.shrink when status is not ready (initializing, disabled, error)',
        (tester) async {
      for (final status in [
        CameraServiceStatus.disabled,
        CameraServiceStatus.initializing,
        CameraServiceStatus.permissionDenied,
        CameraServiceStatus.permanentlyDenied,
        CameraServiceStatus.unavailable,
        CameraServiceStatus.error,
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CameraBackgroundWidget(
                isEnabled: true,
                status: status,
                controller: initializedController,
              ),
            ),
          ),
        );

        expect(find.byType(CameraPreview), findsNothing);
        expect(find.byKey(const Key('camera_vignette_overlay')), findsNothing);
      }
    });

    testWidgets('renders fallback SizedBox.shrink when controller is null',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CameraBackgroundWidget(
              isEnabled: true,
              status: CameraServiceStatus.ready,
              controller: null,
            ),
          ),
        ),
      );

      expect(find.byType(CameraPreview), findsNothing);
      expect(find.byKey(const Key('camera_vignette_overlay')), findsNothing);
    });

    testWidgets(
        'renders fallback SizedBox.shrink when controller is not initialized',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CameraBackgroundWidget(
              isEnabled: true,
              status: CameraServiceStatus.ready,
              controller: uninitializedController,
            ),
          ),
        ),
      );

      expect(find.byType(CameraPreview), findsNothing);
      expect(find.byKey(const Key('camera_vignette_overlay')), findsNothing);
    });

    testWidgets(
        'renders CameraPreview with BoxFit.cover and dark vignette overlay when ready and initialized',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CameraBackgroundWidget(
              isEnabled: true,
              status: CameraServiceStatus.ready,
              controller: initializedController,
            ),
          ),
        ),
      );

      // Camera preview should be present
      expect(find.byType(CameraPreview), findsOneWidget);
      expect(
          find.byKey(const Key('mock_camera_preview_texture')), findsOneWidget);

      // FittedBox should be configured with BoxFit.cover
      final fittedBoxFinder = find.byType(FittedBox);
      expect(fittedBoxFinder, findsOneWidget);
      final fittedBox = tester.widget<FittedBox>(fittedBoxFinder);
      expect(fittedBox.fit, equals(BoxFit.cover));

      // ClipRect should wrap the widget
      expect(find.byType(ClipRect), findsOneWidget);

      // Dark vignette overlay should be present with dark linear gradient
      final overlayFinder = find.byKey(const Key('camera_vignette_overlay'));
      expect(overlayFinder, findsOneWidget);

      final container = tester.widget<Container>(overlayFinder);
      final decoration = container.decoration as BoxDecoration?;
      expect(decoration, isNotNull);
      expect(decoration!.gradient, isA<LinearGradient>());
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.begin, equals(Alignment.topCenter));
      expect(gradient.end, equals(Alignment.bottomCenter));
      expect(
          gradient.colors,
          equals(const [
            Color(0x66000000),
            Color(0x88000000),
          ]));
    });

    testWidgets(
        'reads from ConcertStageViewModel via Provider when parameters are omitted',
        (tester) async {
      final fakeCameraService = FakeCameraService(
        initialStatus: CameraServiceStatus.ready,
        controller: initializedController,
      );
      final viewModel = createViewModel(cameraService: fakeCameraService);

      // Initially disabled in viewModel
      await tester.pumpWidget(
        ChangeNotifierProvider<ConcertStageViewModel>.value(
          value: viewModel,
          child: const MaterialApp(
            home: Scaffold(
              body: CameraBackgroundWidget(),
            ),
          ),
        ),
      );

      expect(find.byType(CameraPreview), findsNothing);
      expect(find.byKey(const Key('camera_vignette_overlay')), findsNothing);

      // Toggle camera on in viewModel
      await viewModel.toggleCameraBackground();
      await tester.pump();

      expect(find.byType(CameraPreview), findsOneWidget);
      expect(find.byKey(const Key('camera_vignette_overlay')), findsOneWidget);

      viewModel.dispose();
      fakeCameraService.dispose();
    });

    testWidgets('does not rebuild on sensor tilt updates', (tester) async {
      final fakeCameraService = FakeCameraService(
        initialStatus: CameraServiceStatus.ready,
        controller: initializedController,
      );
      final viewModel = createViewModel(cameraService: fakeCameraService);
      await viewModel.toggleCameraBackground();

      await tester.pumpWidget(
        ChangeNotifierProvider<ConcertStageViewModel>.value(
          value: viewModel,
          child: const MaterialApp(
            home: Scaffold(
              body: CameraBackgroundWidget(),
            ),
          ),
        ),
      );
      await tester.pump();

      final overlayFinder = find.byKey(const Key('camera_vignette_overlay'));
      expect(overlayFinder, findsOneWidget);
      final initialOverlay = tester.widget(overlayFinder);

      viewModel.setManualTilt(0.7, -0.4);
      await tester.pump();

      final afterTiltOverlay = tester.widget(overlayFinder);
      expect(identical(afterTiltOverlay, initialOverlay), isTrue);

      viewModel.dispose();
      fakeCameraService.dispose();
    });
  });

  group('CameraPermissionDialog', () {
    testWidgets('renders title, content, Cancel, and Open Settings buttons',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CameraPermissionDialog(),
          ),
        ),
      );

      expect(find.text('Camera Access Required'), findsOneWidget);
      expect(
        find.textContaining('camera permission', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Open Settings'), findsOneWidget);
    });

    testWidgets('Cancel button dismisses dialog and calls onCancel',
        (tester) async {
      var cancelled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  showDialog<bool>(
                    context: context,
                    builder: (_) => CameraPermissionDialog(
                      onCancel: () => cancelled = true,
                    ),
                  );
                },
                child: const Text('Show Dialog'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();

      expect(find.byType(CameraPermissionDialog), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(CameraPermissionDialog), findsNothing);
      expect(cancelled, isTrue);
    });

    testWidgets(
        'Open Settings button calls onOpenSettings and dismisses dialog',
        (tester) async {
      var settingsOpened = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  CameraPermissionDialog.show(
                    context,
                    onOpenSettings: () async {
                      settingsOpened = true;
                    },
                  );
                },
                child: const Text('Show Dialog'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();

      expect(find.byType(CameraPermissionDialog), findsOneWidget);

      await tester.tap(find.text('Open Settings'));
      await tester.pumpAndSettle();

      expect(find.byType(CameraPermissionDialog), findsNothing);
      expect(settingsOpened, isTrue);
    });

    testWidgets(
        'Open Settings button delegates to ConcertStageViewModel when onOpenSettings is null',
        (tester) async {
      final fakeCameraService = FakeCameraService();
      final viewModel = createViewModel(cameraService: fakeCameraService);

      await tester.pumpWidget(
        ChangeNotifierProvider<ConcertStageViewModel>.value(
          value: viewModel,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    CameraPermissionDialog.show(context);
                  },
                  child: const Text('Show Dialog'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();

      expect(find.byType(CameraPermissionDialog), findsOneWidget);
      expect(fakeCameraService.openAppSettingsCallCount, 0);

      await tester.tap(find.text('Open Settings'));
      await tester.pumpAndSettle();

      expect(find.byType(CameraPermissionDialog), findsNothing);
      expect(fakeCameraService.openAppSettingsCallCount, 1);

      viewModel.dispose();
      fakeCameraService.dispose();
    });
  });
}
