// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';

import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

/// Selects a camera prioritizing [CameraLensDirection.back].
///
/// Falls back to the first available camera if no back camera is found
/// (e.g. web, desktop, emulator), or returns `null` if [cameras] is empty.
CameraDescription? selectTargetCamera(List<CameraDescription> cameras) {
  if (cameras.isEmpty) {
    return null;
  }
  for (final camera in cameras) {
    if (camera.lensDirection == CameraLensDirection.back) {
      return camera;
    }
  }
  return cameras.first;
}

/// Represents the operating and permission status of [CameraService].
enum CameraServiceStatus {
  disabled,
  initializing,
  ready,
  permissionDenied,
  permanentlyDenied,
  unavailable,
  error,
}

/// Abstract interface for managing device camera streams for background effects.
abstract class CameraService {
  /// Stream emitting changes in [status].
  Stream<CameraServiceStatus> get statusStream;

  /// Current status of the camera service.
  CameraServiceStatus get status;

  /// The active [CameraController] when [status] is [CameraServiceStatus.ready], or null.
  CameraController? get controller;

  /// Initializes camera hardware and starts the preview stream.
  Future<void> initialize();

  /// Stops the camera feed and releases hardware resources.
  Future<void> stop();

  /// Opens the device settings page to allow granting camera permissions.
  Future<bool> openAppSettings();

  /// Disposes service streams and resources.
  void dispose();
}

/// Production implementation of [CameraService] wrapping [package:camera]
/// and [package:permission_handler].
class FlutterCameraService implements CameraService {
  final Future<List<CameraDescription>> Function() _getCameras;
  final Future<ph.PermissionStatus> Function() _requestPermission;
  final Future<bool> Function() _openSettings;
  final CameraController Function(
      CameraDescription description, ResolutionPreset preset) _createController;

  final StreamController<CameraServiceStatus> _statusController =
      StreamController<CameraServiceStatus>.broadcast(sync: true);

  CameraServiceStatus _status = CameraServiceStatus.disabled;
  CameraController? _controller;
  Future<void>? _disposeFuture;
  bool _isDisposed = false;

  FlutterCameraService({
    Future<List<CameraDescription>> Function()? getCameras,
    Future<ph.PermissionStatus> Function()? requestPermission,
    Future<bool> Function()? openSettings,
    CameraController Function(
            CameraDescription description, ResolutionPreset preset)?
        createController,
  })  : _getCameras = getCameras ?? availableCameras,
        _requestPermission =
            requestPermission ?? (() => ph.Permission.camera.request()),
        _openSettings = openSettings ?? ph.openAppSettings,
        _createController = createController ??
            ((desc, preset) =>
                CameraController(desc, preset, enableAudio: false));

  @override
  Stream<CameraServiceStatus> get statusStream => _statusController.stream;

  @override
  CameraServiceStatus get status => _status;

  @override
  CameraController? get controller => _controller;

  bool get isDisposed => _isDisposed;

  void _updateStatus(CameraServiceStatus newStatus) {
    _status = newStatus;
    if (!_statusController.isClosed) {
      _statusController.add(newStatus);
    }
  }

  @override
  Future<void> initialize() async {
    if (_isDisposed) return;
    if (_status == CameraServiceStatus.initializing) return;

    _updateStatus(CameraServiceStatus.initializing);

    CameraController? controller;
    try {
      final permission = await _requestPermission();
      if (_isDisposed || _status != CameraServiceStatus.initializing) return;

      if (permission.isPermanentlyDenied || permission.isRestricted) {
        _updateStatus(CameraServiceStatus.permanentlyDenied);
        return;
      }

      if (!permission.isGranted && !permission.isLimited) {
        _updateStatus(CameraServiceStatus.permissionDenied);
        return;
      }

      final cameras = await _getCameras();
      if (_isDisposed || _status != CameraServiceStatus.initializing) return;

      if (cameras.isEmpty) {
        _updateStatus(CameraServiceStatus.unavailable);
        return;
      }

      final camera = selectTargetCamera(cameras);
      if (camera == null) {
        _updateStatus(CameraServiceStatus.unavailable);
        return;
      }

      if (_disposeFuture != null) {
        await _disposeFuture;
      }

      final oldController = _controller;
      _controller = null;
      if (oldController != null) {
        try {
          await oldController.dispose();
        } catch (_) {}
      }

      if (_isDisposed || _status != CameraServiceStatus.initializing) return;

      controller = _createController(camera, ResolutionPreset.medium);
      _controller = controller;

      await controller.initialize();
      if (_isDisposed || _status != CameraServiceStatus.initializing) {
        try {
          await controller.dispose();
        } catch (_) {}
        if (identical(_controller, controller)) {
          _controller = null;
        }
        return;
      }

      _updateStatus(CameraServiceStatus.ready);
    } on CameraException catch (e) {
      if (controller != null) {
        try {
          await controller.dispose();
        } catch (_) {}
        if (identical(_controller, controller)) {
          _controller = null;
        }
      }
      if (_isDisposed || _status != CameraServiceStatus.initializing) return;
      if (e.code == 'CameraAccessDenied' || e.code == 'cameraPermission') {
        _updateStatus(CameraServiceStatus.permissionDenied);
      } else {
        _updateStatus(CameraServiceStatus.error);
      }
    } catch (_) {
      if (controller != null) {
        try {
          await controller.dispose();
        } catch (_) {}
        if (identical(_controller, controller)) {
          _controller = null;
        }
      }
      if (_isDisposed || _status != CameraServiceStatus.initializing) return;
      _updateStatus(CameraServiceStatus.error);
    }
  }

  @override
  Future<void> stop() async {
    _updateStatus(CameraServiceStatus.disabled);
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      final future = () async {
        try {
          await controller.dispose();
        } catch (_) {}
      }();
      _disposeFuture = future;
      await future;
      if (identical(_disposeFuture, future)) {
        _disposeFuture = null;
      }
    }
  }

  @override
  Future<bool> openAppSettings() async {
    return await _openSettings();
  }

  @override
  void dispose() {
    _isDisposed = true;
    stop();
    _statusController.close();
  }
}
