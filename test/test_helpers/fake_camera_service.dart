// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:camera/camera.dart';
import 'package:concert_lighter/data/services/camera_service.dart';

/// In-memory fake implementation of [CameraService] for unit and widget testing.
class FakeCameraService implements CameraService {
  final StreamController<CameraServiceStatus> _statusController =
      StreamController<CameraServiceStatus>.broadcast(sync: true);

  CameraServiceStatus _status;
  CameraController? _controller;
  bool _isDisposed = false;

  /// The status to emit when [initialize] is called.
  CameraServiceStatus nextInitializeStatus;

  /// The return value for [openAppSettings].
  bool openAppSettingsResult;

  /// Optional callback invoked during [initialize].
  Future<void> Function()? onInitialize;

  /// Optional callback invoked during [stop].
  Future<void> Function()? onStop;

  int initializeCallCount = 0;
  int stopCallCount = 0;
  int disposeCallCount = 0;
  int openAppSettingsCallCount = 0;

  FakeCameraService({
    CameraServiceStatus initialStatus = CameraServiceStatus.disabled,
    this.nextInitializeStatus = CameraServiceStatus.ready,
    CameraController? controller,
    this.openAppSettingsResult = true,
    this.onInitialize,
    this.onStop,
  })  : _status = initialStatus,
        _controller = controller;

  @override
  Stream<CameraServiceStatus> get statusStream => _statusController.stream;

  @override
  CameraServiceStatus get status => _status;

  @override
  CameraController? get controller => _controller;

  bool get isDisposed => _isDisposed;

  void setController(CameraController? controller) {
    _controller = controller;
  }

  void updateStatus(CameraServiceStatus newStatus) {
    _status = newStatus;
    if (!_statusController.isClosed) {
      _statusController.add(newStatus);
    }
  }

  @override
  Future<void> initialize() async {
    initializeCallCount++;
    if (_isDisposed) return;
    updateStatus(CameraServiceStatus.initializing);
    if (onInitialize != null) {
      await onInitialize!();
    } else {
      updateStatus(nextInitializeStatus);
    }
  }

  @override
  Future<void> stop() async {
    stopCallCount++;
    if (onStop != null) {
      await onStop!();
    }
    updateStatus(CameraServiceStatus.disabled);
  }

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCallCount++;
    return openAppSettingsResult;
  }

  @override
  void dispose() {
    _isDisposed = true;
    disposeCallCount++;
    _statusController.close();
  }
}
