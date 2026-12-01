// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../data/services/camera_service.dart';
import '../view_models/concert_stage_view_model.dart';

/// Full-bleed pass-through video background streaming the device rear camera
/// behind the concert lighter and ambient glow.
///
/// Features [BoxFit.cover] fitting to prevent aspect ratio distortion across
/// varying screen and camera sensor dimensions, as well as a dark vignette
/// overlay gradient guaranteeing flame shaders and lighter skin rim lights
/// maintain high contrast and punch.
class CameraBackgroundWidget extends StatelessWidget {
  /// Whether camera pass-through rendering is enabled.
  final bool? isEnabled;

  /// Current status of the camera stream.
  final CameraServiceStatus? status;

  /// Controller managing the active camera hardware stream.
  final CameraController? controller;

  /// Creates a [CameraBackgroundWidget].
  ///
  /// When constructor parameters are omitted, the widget resolves
  /// properties dynamically from the ambient [ConcertStageViewModel].
  const CameraBackgroundWidget({
    super.key,
    this.isEnabled,
    this.status,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    if (isEnabled != null && status != null && controller != null) {
      return _buildPreview(
        context,
        isEnabled: isEnabled!,
        status: status!,
        controller: controller,
      );
    }

    // ponytail: fallback safely if no ConcertStageViewModel is in scope
    try {
      Provider.of<ConcertStageViewModel>(context, listen: false);
    } catch (_) {
      return const SizedBox.shrink();
    }

    return Selector<ConcertStageViewModel, _CameraWidgetState>(
      selector: (_, vm) => _CameraWidgetState(
        isEnabled: vm.isCameraBackgroundEnabled,
        status: vm.cameraStatus,
        controller: vm.cameraController,
      ),
      builder: (context, state, _) {
        return _buildPreview(
          context,
          isEnabled: isEnabled ?? state.isEnabled,
          status: status ?? state.status,
          controller: controller ?? state.controller,
        );
      },
    );
  }

  Widget _buildPreview(
    BuildContext context, {
    required bool isEnabled,
    required CameraServiceStatus status,
    required CameraController? controller,
  }) {
    if (!isEnabled ||
        status != CameraServiceStatus.ready ||
        controller == null ||
        !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }

    final size = MediaQuery.sizeOf(context);
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final previewSize = controller.value.previewSize;

    // Mobile camera sensors report dimensions in landscape orientation.
    // In portrait orientation, width and height are inverted to maintain aspect ratio.
    final previewWidth = previewSize != null
        ? (isLandscape ? previewSize.width : previewSize.height)
        : size.width;
    final previewHeight = previewSize != null
        ? (isLandscape ? previewSize.height : previewSize.width)
        : size.height;

    return ClipRect(
      child: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: previewWidth,
                height: previewHeight,
                child: CameraPreview(controller),
              ),
            ),
            // Dark vignette overlay ensuring flame contrast against bright concert lighting
            Container(
              key: const Key('camera_vignette_overlay'),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x66000000),
                    Color(0x88000000),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

@immutable
class _CameraWidgetState {
  final bool isEnabled;
  final CameraServiceStatus status;
  final CameraController? controller;

  const _CameraWidgetState({
    required this.isEnabled,
    required this.status,
    required this.controller,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _CameraWidgetState &&
          isEnabled == other.isEnabled &&
          status == other.status &&
          controller == other.controller;

  @override
  int get hashCode => Object.hash(isEnabled, status, controller);
}
