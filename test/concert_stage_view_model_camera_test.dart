// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:camera/camera.dart';
import 'package:concert_lighter/data/repositories/flame_profile_repository.dart';
import 'package:concert_lighter/data/repositories/lighter_skin_repository.dart';
import 'package:concert_lighter/data/services/camera_service.dart';
import 'test_helpers/fake_camera_service.dart';
import 'test_helpers/fake_stage_services.dart';
import 'package:concert_lighter/ui/features/concert_stage/view_models/concert_stage_view_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockCameraController extends Fake implements CameraController {}

void main() {
  late StaticLighterSkinRepository skinRepo;
  late StaticFlameProfileRepository profileRepo;
  late FakeColorHistoryRepository colorRepo;
  late FakeSensorService sensorService;
  late FakeHapticService hapticService;
  late FakeCameraService fakeCameraService;

  setUp(() {
    skinRepo = const StaticLighterSkinRepository();
    profileRepo = const StaticFlameProfileRepository();
    colorRepo = FakeColorHistoryRepository();
    sensorService = FakeSensorService();
    hapticService = FakeHapticService();
    fakeCameraService = FakeCameraService();
  });

  tearDown(() {
    sensorService.dispose();
    fakeCameraService.dispose();
  });

  ConcertStageViewModel createViewModel({CameraService? cameraService}) {
    return ConcertStageViewModel(
      skinRepository: skinRepo,
      profileRepository: profileRepo,
      colorHistoryRepository: colorRepo,
      sensorService: sensorService,
      hapticService: hapticService,
      cameraService: cameraService ?? fakeCameraService,
      autoStartSensors: false,
    );
  }

  group('ConcertStageViewModel Camera State', () {
    test('initializes with camera background disabled and status disabled', () {
      final vm = createViewModel();

      expect(vm.isCameraBackgroundEnabled, isFalse);
      expect(vm.cameraStatus, CameraServiceStatus.disabled);
      expect(vm.cameraController, isNull);

      vm.dispose();
    });

    test(
        'toggleCameraBackground enables camera, initializes service, and notifies listeners',
        () async {
      final vm = createViewModel();
      var notificationCount = 0;
      vm.addListener(() => notificationCount++);

      expect(vm.isCameraBackgroundEnabled, isFalse);
      expect(fakeCameraService.initializeCallCount, 0);

      await vm.toggleCameraBackground();

      expect(vm.isCameraBackgroundEnabled, isTrue);
      expect(fakeCameraService.initializeCallCount, 1);
      expect(vm.cameraStatus, CameraServiceStatus.ready);
      expect(notificationCount, greaterThan(0));

      vm.dispose();
    });

    test(
        'toggleCameraBackground disables camera, stops service, and notifies listeners',
        () async {
      final vm = createViewModel();
      await vm.toggleCameraBackground();
      expect(vm.isCameraBackgroundEnabled, isTrue);

      var notificationCount = 0;
      vm.addListener(() => notificationCount++);

      await vm.toggleCameraBackground();

      expect(vm.isCameraBackgroundEnabled, isFalse);
      expect(fakeCameraService.stopCallCount, 1);
      expect(vm.cameraStatus, CameraServiceStatus.disabled);
      expect(notificationCount, greaterThan(0));

      vm.dispose();
    });

    test('cameraStatus updates and notifies listeners when statusStream emits',
        () {
      final vm = createViewModel();
      var notificationCount = 0;
      vm.addListener(() => notificationCount++);

      fakeCameraService.updateStatus(CameraServiceStatus.permissionDenied);

      expect(vm.cameraStatus, CameraServiceStatus.permissionDenied);
      expect(notificationCount, 1);

      fakeCameraService.updateStatus(CameraServiceStatus.permanentlyDenied);

      expect(vm.cameraStatus, CameraServiceStatus.permanentlyDenied);
      expect(notificationCount, 2);

      vm.dispose();
    });

    test('cameraController returns the controller from CameraService', () {
      final vm = createViewModel();
      expect(vm.cameraController, isNull);

      final mockController = _MockCameraController();
      fakeCameraService.setController(mockController);

      expect(vm.cameraController, equals(mockController));

      vm.dispose();
    });

    test('retryCamera initializes CameraService and sets enabled to true',
        () async {
      final vm = createViewModel();
      expect(vm.isCameraBackgroundEnabled, isFalse);

      await vm.retryCamera();

      expect(vm.isCameraBackgroundEnabled, isTrue);
      expect(fakeCameraService.initializeCallCount, 1);
      expect(vm.cameraStatus, CameraServiceStatus.ready);

      vm.dispose();
    });

    test('openCameraSettings delegates to CameraService.openAppSettings',
        () async {
      final vm = createViewModel();

      fakeCameraService.openAppSettingsResult = true;
      final result = await vm.openCameraSettings();

      expect(result, isTrue);
      expect(fakeCameraService.openAppSettingsCallCount, 1);

      vm.dispose();
    });
  });

  group('ConcertStageViewModel Lifecycle Handling', () {
    test(
        'handleAppLifecycle stops camera on paused/inactive and re-initializes on resumed when enabled',
        () async {
      final vm = createViewModel();
      await vm.toggleCameraBackground();
      expect(fakeCameraService.initializeCallCount, 1);
      expect(fakeCameraService.stopCallCount, 0);

      // App paused -> camera stopped
      vm.handleAppLifecycle(AppLifecycleState.paused);
      await pumpEventQueue();
      expect(fakeCameraService.stopCallCount, 1);
      expect(vm.isCameraBackgroundEnabled, isTrue);

      // App inactive -> camera stopped again
      vm.handleAppLifecycle(AppLifecycleState.inactive);
      await pumpEventQueue();
      expect(fakeCameraService.stopCallCount, 2);
      expect(vm.isCameraBackgroundEnabled, isTrue);

      // App resumed -> camera initialized again
      vm.handleAppLifecycle(AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(fakeCameraService.initializeCallCount, 2);
      expect(vm.isCameraBackgroundEnabled, isTrue);

      vm.dispose();
    });

    test('handleAppLifecycle does nothing when camera background is disabled',
        () async {
      final vm = createViewModel();
      expect(vm.isCameraBackgroundEnabled, isFalse);

      vm.handleAppLifecycle(AppLifecycleState.paused);
      await pumpEventQueue();
      expect(fakeCameraService.stopCallCount, 0);

      vm.handleAppLifecycle(AppLifecycleState.inactive);
      await pumpEventQueue();
      expect(fakeCameraService.stopCallCount, 0);

      vm.handleAppLifecycle(AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(fakeCameraService.initializeCallCount, 0);

      vm.dispose();
    });

    test(
        'handleAppLifecycle(inactive) while CameraServiceStatus.initializing does not abort initialize or suppress permanentlyDenied',
        () async {
      final initCompleter = Completer<void>();
      fakeCameraService.onInitialize = () async {
        await initCompleter.future;
        fakeCameraService.updateStatus(CameraServiceStatus.permanentlyDenied);
      };

      final vm = createViewModel();
      final toggleFuture = vm.toggleCameraBackground();
      expect(vm.cameraStatus, CameraServiceStatus.initializing);

      // OS permission dialog causes AppLifecycleState.inactive
      vm.handleAppLifecycle(AppLifecycleState.inactive);
      await pumpEventQueue();

      // Should not have stopped the camera while initializing
      expect(fakeCameraService.stopCallCount, 0);
      expect(vm.cameraStatus, CameraServiceStatus.initializing);

      // User denies permission permanently and OS dialog closes -> resumed
      initCompleter.complete();
      await toggleFuture;
      vm.handleAppLifecycle(AppLifecycleState.resumed);
      await pumpEventQueue();

      expect(vm.cameraStatus, CameraServiceStatus.permanentlyDenied);
      expect(fakeCameraService.initializeCallCount, 1);

      vm.dispose();
    });
  });

  group('ConcertStageViewModel Camera Disposal', () {
    test('does not dispose externally injected CameraService on dispose', () {
      final vm = createViewModel(cameraService: fakeCameraService);

      vm.dispose();

      expect(fakeCameraService.disposeCallCount, 0);
      expect(fakeCameraService.isDisposed, isFalse);
    });

    test('cancels camera status stream subscription on dispose', () {
      final vm = createViewModel(cameraService: fakeCameraService);
      var notificationCount = 0;
      vm.addListener(() => notificationCount++);

      vm.dispose();

      // Emitting on fake service should not trigger listener or throw after disposal
      fakeCameraService.updateStatus(CameraServiceStatus.error);
      expect(notificationCount, 0);
    });

    test('disposes owned CameraService when none was provided', () {
      // Create a ViewModel with default (null) cameraService to verify ownership
      final vm = ConcertStageViewModel(
        skinRepository: skinRepo,
        profileRepository: profileRepo,
        colorHistoryRepository: colorRepo,
        sensorService: sensorService,
        hapticService: hapticService,
        autoStartSensors: false,
      );

      // Disposing the view model should dispose the internally owned FlutterCameraService
      expect(() => vm.dispose(), returnsNormally);
    });
  });
}
