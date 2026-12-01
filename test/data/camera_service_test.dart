// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';

import 'package:camera/camera.dart';
import 'package:concert_lighter/data/services/camera_service.dart';
import '../test_helpers/fake_camera_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';

class _FakeCameraController extends Fake implements CameraController {
  final Completer<void>? initCompleter;
  bool isInitialized = false;
  bool isDisposed = false;

  _FakeCameraController({this.initCompleter});

  @override
  Future<void> initialize() async {
    if (initCompleter != null) {
      await initCompleter!.future;
    }
    isInitialized = true;
  }

  @override
  Future<void> dispose() async {
    isDisposed = true;
  }
}

void main() {
  group('selectTargetCamera', () {
    test('returns null when camera list is empty', () {
      final camera = selectTargetCamera([]);
      expect(camera, isNull);
    });

    test('prioritizes CameraLensDirection.back camera', () {
      const frontCamera = CameraDescription(
        name: 'front',
        lensDirection: CameraLensDirection.front,
        sensorOrientation: 90,
      );
      const backCamera = CameraDescription(
        name: 'back',
        lensDirection: CameraLensDirection.back,
        sensorOrientation: 90,
      );
      const externalCamera = CameraDescription(
        name: 'external',
        lensDirection: CameraLensDirection.external,
        sensorOrientation: 90,
      );

      final selected =
          selectTargetCamera([frontCamera, backCamera, externalCamera]);
      expect(selected, equals(backCamera));
    });

    test('selects first back camera when multiple back cameras exist', () {
      const backCamera1 = CameraDescription(
        name: 'back_main',
        lensDirection: CameraLensDirection.back,
        sensorOrientation: 90,
      );
      const backCamera2 = CameraDescription(
        name: 'back_wide',
        lensDirection: CameraLensDirection.back,
        sensorOrientation: 90,
      );

      final selected = selectTargetCamera([backCamera1, backCamera2]);
      expect(selected, equals(backCamera1));
    });

    test('falls back to first available camera when no back camera exists', () {
      const frontCamera = CameraDescription(
        name: 'front',
        lensDirection: CameraLensDirection.front,
        sensorOrientation: 90,
      );
      const externalCamera = CameraDescription(
        name: 'external',
        lensDirection: CameraLensDirection.external,
        sensorOrientation: 90,
      );

      final selected = selectTargetCamera([frontCamera, externalCamera]);
      expect(selected, equals(frontCamera));
    });
  });

  group('CameraServiceStatus', () {
    test('contains all expected status values', () {
      expect(
          CameraServiceStatus.values,
          containsAll([
            CameraServiceStatus.disabled,
            CameraServiceStatus.initializing,
            CameraServiceStatus.ready,
            CameraServiceStatus.permissionDenied,
            CameraServiceStatus.permanentlyDenied,
            CameraServiceStatus.unavailable,
            CameraServiceStatus.error,
          ]));
    });
  });

  group('FakeCameraService', () {
    late FakeCameraService fakeService;

    setUp(() {
      fakeService = FakeCameraService();
    });

    tearDown(() {
      fakeService.dispose();
    });

    test('defaults to disabled status and null controller', () {
      expect(fakeService.status, CameraServiceStatus.disabled);
      expect(fakeService.controller, isNull);
      expect(fakeService.initializeCallCount, 0);
      expect(fakeService.stopCallCount, 0);
      expect(fakeService.disposeCallCount, 0);
    });

    test('initialize emits initializing then ready by default', () async {
      final statuses = <CameraServiceStatus>[];
      final subscription = fakeService.statusStream.listen(statuses.add);

      await fakeService.initialize();

      expect(fakeService.initializeCallCount, 1);
      expect(fakeService.status, CameraServiceStatus.ready);
      expect(statuses, [
        CameraServiceStatus.initializing,
        CameraServiceStatus.ready,
      ]);

      await subscription.cancel();
    });

    test('initialize emits custom nextInitializeStatus when configured',
        () async {
      fakeService.nextInitializeStatus = CameraServiceStatus.permissionDenied;

      final statuses = <CameraServiceStatus>[];
      final subscription = fakeService.statusStream.listen(statuses.add);

      await fakeService.initialize();

      expect(fakeService.status, CameraServiceStatus.permissionDenied);
      expect(statuses, [
        CameraServiceStatus.initializing,
        CameraServiceStatus.permissionDenied,
      ]);

      await subscription.cancel();
    });

    test('stop sets status to disabled and increments stopCallCount', () async {
      await fakeService.initialize();
      expect(fakeService.status, CameraServiceStatus.ready);

      final statuses = <CameraServiceStatus>[];
      final subscription = fakeService.statusStream.listen(statuses.add);

      await fakeService.stop();

      expect(fakeService.stopCallCount, 1);
      expect(fakeService.status, CameraServiceStatus.disabled);
      expect(statuses, [CameraServiceStatus.disabled]);

      await subscription.cancel();
    });

    test('updateStatus manually changes status and emits on stream', () async {
      final statuses = <CameraServiceStatus>[];
      final subscription = fakeService.statusStream.listen(statuses.add);

      fakeService.updateStatus(CameraServiceStatus.unavailable);
      expect(fakeService.status, CameraServiceStatus.unavailable);

      fakeService.updateStatus(CameraServiceStatus.error);
      expect(fakeService.status, CameraServiceStatus.error);

      expect(statuses, [
        CameraServiceStatus.unavailable,
        CameraServiceStatus.error,
      ]);

      await subscription.cancel();
    });

    test('setController updates controller reference', () {
      final mockController = _FakeCameraController();
      fakeService.setController(mockController);
      expect(fakeService.controller, equals(mockController));
    });

    test('openAppSettings returns configured result and tracks call count',
        () async {
      fakeService.openAppSettingsResult = true;
      final result1 = await fakeService.openAppSettings();
      expect(result1, isTrue);
      expect(fakeService.openAppSettingsCallCount, 1);

      fakeService.openAppSettingsResult = false;
      final result2 = await fakeService.openAppSettings();
      expect(result2, isFalse);
      expect(fakeService.openAppSettingsCallCount, 2);
    });

    test('dispose tracks disposeCallCount and closes status stream', () {
      fakeService.dispose();
      expect(fakeService.disposeCallCount, 1);
      expect(fakeService.isDisposed, isTrue);
    });
  });

  group('FlutterCameraService', () {
    test('handles permanently denied camera permission', () async {
      final service = FlutterCameraService(
        requestPermission: () async => PermissionStatus.permanentlyDenied,
        getCameras: () async => [],
      );

      final statuses = <CameraServiceStatus>[];
      final subscription = service.statusStream.listen(statuses.add);

      await service.initialize();

      expect(service.status, CameraServiceStatus.permanentlyDenied);
      expect(statuses, [
        CameraServiceStatus.initializing,
        CameraServiceStatus.permanentlyDenied,
      ]);

      await subscription.cancel();
      service.dispose();
    });

    test('handles denied camera permission', () async {
      final service = FlutterCameraService(
        requestPermission: () async => PermissionStatus.denied,
        getCameras: () async => [],
      );

      final statuses = <CameraServiceStatus>[];
      final subscription = service.statusStream.listen(statuses.add);

      await service.initialize();

      expect(service.status, CameraServiceStatus.permissionDenied);
      expect(statuses, [
        CameraServiceStatus.initializing,
        CameraServiceStatus.permissionDenied,
      ]);

      await subscription.cancel();
      service.dispose();
    });

    test(
        'handles unavailable cameras when permission granted but no cameras exist',
        () async {
      final service = FlutterCameraService(
        requestPermission: () async => PermissionStatus.granted,
        getCameras: () async => [],
      );

      final statuses = <CameraServiceStatus>[];
      final subscription = service.statusStream.listen(statuses.add);

      await service.initialize();

      expect(service.status, CameraServiceStatus.unavailable);
      expect(statuses, [
        CameraServiceStatus.initializing,
        CameraServiceStatus.unavailable,
      ]);

      await subscription.cancel();
      service.dispose();
    });

    test('initializes back camera when available and marks status ready',
        () async {
      const frontCamera = CameraDescription(
        name: 'front',
        lensDirection: CameraLensDirection.front,
        sensorOrientation: 90,
      );
      const backCamera = CameraDescription(
        name: 'back',
        lensDirection: CameraLensDirection.back,
        sensorOrientation: 90,
      );

      CameraDescription? selectedDesc;
      final fakeController = _FakeCameraController();

      final service = FlutterCameraService(
        requestPermission: () async => PermissionStatus.granted,
        getCameras: () async => [frontCamera, backCamera],
        createController: (desc, preset) {
          selectedDesc = desc;
          return fakeController;
        },
      );

      final statuses = <CameraServiceStatus>[];
      final subscription = service.statusStream.listen(statuses.add);

      await service.initialize();

      expect(selectedDesc, equals(backCamera));
      expect(fakeController.isInitialized, isTrue);
      expect(service.status, CameraServiceStatus.ready);
      expect(service.controller, equals(fakeController));
      expect(statuses, [
        CameraServiceStatus.initializing,
        CameraServiceStatus.ready,
      ]);

      // Stop disposes controller and transitions to disabled
      await service.stop();
      expect(fakeController.isDisposed, isTrue);
      expect(service.status, CameraServiceStatus.disabled);
      expect(service.controller, isNull);

      await subscription.cancel();
      service.dispose();
    });

    test('sets error status when controller initialization throws', () async {
      const camera = CameraDescription(
        name: 'camera',
        lensDirection: CameraLensDirection.back,
        sensorOrientation: 90,
      );

      final service = FlutterCameraService(
        requestPermission: () async => PermissionStatus.granted,
        getCameras: () async => [camera],
        createController: (desc, preset) {
          throw CameraException('test_error', 'Failed to create controller');
        },
      );

      await service.initialize();

      expect(service.status, CameraServiceStatus.error);
      service.dispose();
    });

    test('openAppSettings delegates to provided openSettings callback',
        () async {
      var opened = false;
      final service = FlutterCameraService(
        openSettings: () async {
          opened = true;
          return true;
        },
      );

      final result = await service.openAppSettings();
      expect(result, isTrue);
      expect(opened, isTrue);

      service.dispose();
    });

    test(
        'aborts and does not transition to ready if stop is called while initialization is in-flight',
        () async {
      const backCamera = CameraDescription(
        name: 'back',
        lensDirection: CameraLensDirection.back,
        sensorOrientation: 90,
      );

      final controllerCreatedCompleter = Completer<void>();
      final controllerInitCompleter = Completer<void>();
      final fakeController =
          _FakeCameraController(initCompleter: controllerInitCompleter);

      final service = FlutterCameraService(
        requestPermission: () async => PermissionStatus.granted,
        getCameras: () async => [backCamera],
        createController: (desc, preset) {
          controllerCreatedCompleter.complete();
          return fakeController;
        },
      );

      final statuses = <CameraServiceStatus>[];
      final subscription = service.statusStream.listen(statuses.add);

      final initFuture = service.initialize();
      expect(service.status, CameraServiceStatus.initializing);

      // Wait until controller is created and controller.initialize() is in-flight
      await controllerCreatedCompleter.future;

      await service.stop();
      expect(service.status, CameraServiceStatus.disabled);

      controllerInitCompleter.complete();
      await initFuture;

      expect(service.status, CameraServiceStatus.disabled);
      expect(service.controller, isNull);
      expect(fakeController.isDisposed, isTrue);
      expect(statuses, [
        CameraServiceStatus.initializing,
        CameraServiceStatus.disabled,
      ]);

      await subscription.cancel();
      service.dispose();
    });

    test(
        'aborts initialization without creating controller if stop is called while getCameras is in-flight',
        () async {
      const backCamera = CameraDescription(
        name: 'back',
        lensDirection: CameraLensDirection.back,
        sensorOrientation: 90,
      );

      final getCamerasCompleter = Completer<List<CameraDescription>>();
      var controllerCreated = false;

      final service = FlutterCameraService(
        requestPermission: () async => PermissionStatus.granted,
        getCameras: () => getCamerasCompleter.future,
        createController: (desc, preset) {
          controllerCreated = true;
          return _FakeCameraController();
        },
      );

      final statuses = <CameraServiceStatus>[];
      final subscription = service.statusStream.listen(statuses.add);

      final initFuture = service.initialize();
      expect(service.status, CameraServiceStatus.initializing);

      await service.stop();
      expect(service.status, CameraServiceStatus.disabled);

      getCamerasCompleter.complete([backCamera]);
      await initFuture;

      expect(service.status, CameraServiceStatus.disabled);
      expect(service.controller, isNull);
      expect(controllerCreated, isFalse);
      expect(statuses, [
        CameraServiceStatus.initializing,
        CameraServiceStatus.disabled,
      ]);

      await subscription.cancel();
      service.dispose();
    });
  });
}
