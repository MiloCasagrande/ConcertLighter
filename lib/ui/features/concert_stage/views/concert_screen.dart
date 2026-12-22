// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../data/services/camera_service.dart';
import '../../../../domain/models/lighter_skin.dart';
import '../../../../domain/models/flame_profile.dart';
import '../../../../domain/models/lighter_zoom.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../core/ambient_glow_widget.dart';
import '../../../core/flame_widget.dart';
import '../../customizer/views/customizer_sheet.dart';
import '../view_models/concert_stage_view_model.dart';
import 'camera_background_widget.dart';
import 'camera_permission_dialog.dart';
import 'lighter_body_widget.dart';

class ConcertScreen extends StatefulWidget {
  final Duration topBarAutoHideDelay;

  const ConcertScreen({
    super.key,
    this.topBarAutoHideDelay = const Duration(seconds: 4),
  });

  @override
  State<ConcertScreen> createState() => _ConcertScreenState();
}

class _ConcertScreenState extends State<ConcertScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  ConcertStageViewModel? _viewModel;
  late final AnimationController _zoomController;
  late final CurvedAnimation _curvedZoom;
  final ValueNotifier<bool> _controlsVisible = ValueNotifier<bool>(true);
  Timer? _autoHideTimer;
  int _activePointers = 0;
  bool _isCustomizerOpen = false;
  bool _isAppPaused = false;
  bool _isAccessibleNavigation = false;
  bool _lastIsIgnited = true;
  bool _lastCameraEnabled = false;
  CameraServiceStatus? _lastCameraStatus;
  bool _isShowingPermissionDialog = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _zoomController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _curvedZoom =
        CurvedAnimation(parent: _zoomController, curve: Curves.easeInOutCubic);

    try {
      final q = Uri.base.queryParameters;
      if (q['customizer'] == 'true' || q['settings'] == 'true') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showCustomizer();
        });
      }
    } catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final accessibleNav = MediaQuery.accessibleNavigationOf(context);
    if (_isAccessibleNavigation != accessibleNav) {
      _isAccessibleNavigation = accessibleNav;
      if (accessibleNav) {
        _autoHideTimer?.cancel();
        _autoHideTimer = null;
        _controlsVisible.value = true;
      } else {
        _scheduleAutoHide();
      }
    }

    final viewModel = context.read<ConcertStageViewModel>();
    if (_viewModel != viewModel) {
      _viewModel?.removeListener(_onStateChanged);
      _viewModel = viewModel;
      _viewModel?.addListener(_onStateChanged);
      _zoomController.value = viewModel.zoom == LighterZoom.closeUp ? 1.0 : 0.0;
      _lastIsIgnited = viewModel.isIgnited;
      _lastCameraEnabled = viewModel.isCameraBackgroundEnabled;
      _lastCameraStatus = viewModel.cameraStatus;
      if (!viewModel.isIgnited) {
        _autoHideTimer?.cancel();
        _autoHideTimer = null;
        _controlsVisible.value = true;
      } else {
        _scheduleAutoHide();
      }
    }
  }

  @override
  void didUpdateWidget(covariant ConcertScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.topBarAutoHideDelay != oldWidget.topBarAutoHideDelay &&
        _controlsVisible.value) {
      _scheduleAutoHide();
    }
  }

  void _scheduleAutoHide() {
    _autoHideTimer?.cancel();
    _autoHideTimer = null;
    final isIgnited = _viewModel?.isIgnited ?? false;
    if (!isIgnited ||
        _activePointers > 0 ||
        _isCustomizerOpen ||
        _isShowingPermissionDialog ||
        _isAppPaused ||
        _isAccessibleNavigation) {
      return;
    }
    _autoHideTimer = Timer(widget.topBarAutoHideDelay, () {
      if (mounted &&
          (_viewModel?.isIgnited ?? false) &&
          _activePointers == 0 &&
          !_isAccessibleNavigation) {
        _controlsVisible.value = false;
      }
    });
  }

  void _onPointerDown() {
    _activePointers++;
    _autoHideTimer?.cancel();
    _autoHideTimer = null;
    if (!_controlsVisible.value) {
      _controlsVisible.value = true;
    }
  }

  void _onPointerUpOrCancel() {
    if (_activePointers > 0) {
      _activePointers--;
    }
    if (_activePointers == 0) {
      _scheduleAutoHide();
    }
  }

  void _reapplyImmersiveMode() {
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky)
          .catchError((_) {}),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _viewModel?.handleAppLifecycle(state);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _isAppPaused = true;
      _autoHideTimer?.cancel();
      _autoHideTimer = null;
    } else if (state == AppLifecycleState.resumed) {
      _isAppPaused = false;
      _reapplyImmersiveMode();
      if (_controlsVisible.value) {
        _scheduleAutoHide();
      }
    }
  }

  void _onStateChanged() {
    if (_viewModel != null) {
      if (_viewModel!.zoom == LighterZoom.closeUp &&
          !_zoomController.isCompleted) {
        _zoomController.forward();
      } else if (_viewModel!.zoom == LighterZoom.full &&
          !_zoomController.isDismissed) {
        _zoomController.reverse();
      }

      final isIgnited = _viewModel!.isIgnited;
      if (isIgnited != _lastIsIgnited) {
        _lastIsIgnited = isIgnited;
        if (!isIgnited) {
          _autoHideTimer?.cancel();
          _autoHideTimer = null;
          _controlsVisible.value = true;
        } else {
          _scheduleAutoHide();
        }
      }

      final cameraEnabled = _viewModel!.isCameraBackgroundEnabled;
      final cameraStatus = _viewModel!.cameraStatus;

      if (cameraEnabled &&
          cameraStatus == CameraServiceStatus.permanentlyDenied &&
          (!_lastCameraEnabled ||
              _lastCameraStatus != CameraServiceStatus.permanentlyDenied) &&
          !_isShowingPermissionDialog) {
        _isShowingPermissionDialog = true;
        _autoHideTimer?.cancel();
        _autoHideTimer = null;
        _controlsVisible.value = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(
            CameraPermissionDialog.show(context).whenComplete(() {
              if (mounted) {
                _isShowingPermissionDialog = false;
                _reapplyImmersiveMode();
                _scheduleAutoHide();
              }
            }),
          );
        });
      }

      _lastCameraEnabled = cameraEnabled;
      _lastCameraStatus = cameraStatus;
    }
  }

  @override
  void dispose() {
    _autoHideTimer?.cancel();
    _controlsVisible.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _curvedZoom.dispose();
    _zoomController.dispose();
    _viewModel?.removeListener(_onStateChanged);
    super.dispose();
  }

  void _showCustomizer() {
    if (_isCustomizerOpen) return;
    _isCustomizerOpen = true;
    _autoHideTimer?.cancel();
    _autoHideTimer = null;
    _controlsVisible.value = true;
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<ConcertStageViewModel>(),
          child: const CustomizerSheet(),
        ),
      ).whenComplete(() {
        if (mounted) {
          _isCustomizerOpen = false;
          _reapplyImmersiveMode();
          _scheduleAutoHide();
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ConcertStageViewModel>();
    final l10n = context.l10n;
    final size = MediaQuery.of(context).size;
    final padding = MediaQuery.of(context).padding;
    final screenSize = size;

    // ponytail: exclude continuous tilt stream from root layout selector to prevent Scaffold rebuilds
    return Selector<ConcertStageViewModel, _StageLayoutState>(
      selector: (_, m) => _StageLayoutState(
        skin: m.activeSkin,
        profile: m.activeProfile,
        isIgnited: m.isIgnited,
        isLidOpen: m.isLidOpen,
        isCameraBackgroundEnabled: m.isCameraBackgroundEnabled,
        isMicBlowoutEnabled: m.isMicBlowoutEnabled,
        isSoundEnabled: m.isSoundEnabled,
      ),
      builder: (context, state, child) {
        final skin = state.skin;

        // Available space between top action bar and bottom tip label
        final topBarHeight = padding.top + 60.0;
        final bottomTipHeight = padding.bottom + 48.0;
        final availableHeight =
            (screenSize.height - topBarHeight - bottomTipHeight)
                .clamp(320.0, 1000.0);
        final availableWidth = screenSize.width;

        // Constrain to a proportional stage footprint:
        // - On mobile: fills width and height
        // - On desktop/tablets: stays proportional and centered
        final stageWidth = math.min(availableWidth, 440.0);
        final stageHeight = math.min(availableHeight, 820.0);
        final verticalOffset = (availableHeight - stageHeight) / 2.0;
        final stageBottom = bottomTipHeight + verticalOffset;
        final stageLeft = (availableWidth - stageWidth) / 2.0;
        final stageScreenTop = screenSize.height - stageBottom - stageHeight;
        final topBarInStage = topBarHeight - stageScreenTop;
        const safeMargin = 20.0;
        final minFlameTipStageY = topBarInStage + safeMargin;

        final double baseBodyWidth;
        final double baseBodyHeight;
        final double baseFlameWidth = math.min(stageWidth * 0.98, 420.0);
        const double baseFlameHeight = 460.0;

        if (skin.bodyType == LighterBodyType.flipTop) {
          // Flip-Top: broad, heavy metal case with flipped lid (1:1 image box)
          final flipTopDimension =
              math.min(stageWidth * 0.88, stageHeight * 0.52);
          baseBodyWidth = flipTopDimension;
          baseBodyHeight = flipTopDimension;
        } else {
          // Classic / Utility Wand / Wax Candle: tall and slender body
          final targetHeight = math.min(stageHeight * 0.56, 460.0);
          baseBodyHeight = targetHeight;
          baseBodyWidth = baseBodyHeight * skin.bodyAspectRatio;
        }

        return Scaffold(
          backgroundColor: const Color(0xFF0A0A0E),
          body: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => _onPointerDown(),
            onPointerUp: (_) => _onPointerUpOrCancel(),
            onPointerCancel: (_) => _onPointerUpOrCancel(),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onDoubleTap: () => vm.toggleZoom(),
              // Drag gesture allows virtual tilt emulation in simulator / desktop
              onPanUpdate: (details) {
                final dx = (details.localPosition.dx / size.width - 0.5) * 2.0;
                final verticalOffset =
                    (details.localPosition.dy / size.height - 0.5).abs();
                final dy = (1.0 - verticalOffset * 0.6).clamp(0.4, 1.0);
                vm.setManualTilt(dx, dy);
              },
              onPanEnd: (details) {
                vm.releaseManualTilt();
                vm.handleFlingVelocity(details.velocity.pixelsPerSecond.dx);
              },
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  // Pass-through live camera background
                  const CameraBackgroundWidget(),

                  // Ambient concert room glow
                  // ponytail: isolate glow rebuilds to tilt, ignition, and flame profile
                  AmbientGlowWidget(
                    profile: state.profile,
                    isIgnited: state.isIgnited && state.isLidOpen,
                    tilt: Offset.zero,
                    tiltBuilder: (context, builder) =>
                        Selector<ConcertStageViewModel, Offset>(
                      selector: (_, vm) => vm.isIgnited ? vm.tilt : Offset.zero,
                      builder: (context, tilt, _) => builder(tilt),
                    ),
                  ),

                  // Lighter & Flame Assembly (bottom-anchored, screen-filling on mobile)
                  Positioned(
                    left: stageLeft,
                    bottom: stageBottom,
                    width: stageWidth,
                    height: stageHeight,
                    child: AnimatedBuilder(
                      animation: _zoomController,
                      builder: (context, child) {
                        final t = _curvedZoom.value;
                        final scale = 1.0 + 0.75 * t;
                        final bodyWidth = baseBodyWidth * scale;
                        final bodyHeight = baseBodyHeight * scale;

                        final closeUpBodyHeight = baseBodyHeight * 1.75;
                        final bodyBottomFocus = stageHeight -
                            closeUpBodyHeight *
                                (1.0 - skin.wickAnchorRatio.dy) -
                            (stageHeight * 0.68);
                        final bodyBottom = lerpDouble(0.0, bodyBottomFocus, t)!;
                        final bodyLeftFull = (stageWidth - bodyWidth) / 2.0;
                        final bodyLeftFocus = stageWidth / 2.0 -
                            bodyWidth * skin.wickAnchorRatio.dx;
                        final bodyLeft =
                            lerpDouble(bodyLeftFull, bodyLeftFocus, t)!;
                        final bodyTop = stageHeight - bodyHeight - bodyBottom;

                        final wickX =
                            bodyLeft + bodyWidth * skin.wickAnchorRatio.dx;
                        final wickY =
                            bodyTop + bodyHeight * skin.wickAnchorRatio.dy;

                        final maxFlameHeight =
                            (wickY - minFlameTipStageY) / 0.86;
                        const targetCloseUpFlameHeight = baseFlameHeight * 1.35;
                        final closeUpFlameHeight =
                            math.min(targetCloseUpFlameHeight, maxFlameHeight);
                        final flameHeight =
                            lerpDouble(baseFlameHeight, closeUpFlameHeight, t)!;
                        final flameWidth =
                            (flameHeight / baseFlameHeight) * baseFlameWidth;
                        final flameLeft = wickX - flameWidth * 0.50;
                        final flameTop = wickY - flameHeight * 0.86;

                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              top: flameTop,
                              left: flameLeft,
                              child: Selector<
                                  ConcertStageViewModel,
                                  ({
                                    Offset tilt,
                                    double intensity,
                                    double turbulence
                                  })>(
                                selector: (_, vm) => (
                                  tilt: vm.isIgnited ? vm.tilt : Offset.zero,
                                  intensity: vm.flickerIntensity,
                                  turbulence:
                                      vm.isIgnited ? vm.turbulence : 0.0,
                                ),
                                builder: (context, flameState, _) =>
                                    FlameWidget(
                                  tilt: flameState.tilt,
                                  profile: state.profile,
                                  intensity: flameState.intensity,
                                  turbulence: flameState.turbulence,
                                  isIgnited: state.isIgnited && state.isLidOpen,
                                  size: Size(flameWidth, flameHeight),
                                  baseWidth: state.skin.flameBaseWidth,
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: bodyBottom,
                              left: bodyLeft,
                              child: SizedBox(
                                width: bodyWidth,
                                height: bodyHeight,
                                child: Selector<ConcertStageViewModel,
                                    ({Offset tilt, double intensity})>(
                                  selector: (_, vm) => (
                                    tilt: vm.isIgnited ? vm.tilt : Offset.zero,
                                    intensity: vm.flickerIntensity,
                                  ),
                                  builder: (context, bodyState, _) =>
                                      LighterBodyWidget(
                                    skin: state.skin,
                                    profile: state.profile,
                                    isIgnited: state.isIgnited,
                                    isLidOpen: state.isLidOpen,
                                    tilt: bodyState.tilt,
                                    intensity: bodyState.intensity,
                                    onFlickWheel: () => vm.toggleIgnition(),
                                    onOpenLid: () => vm.setLidOpen(true),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                  // Top action bar (auto-hides after inactivity while ignited)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _controlsVisible,
                      builder: (context, visible, topBarChild) =>
                          ExcludeSemantics(
                        excluding: !visible,
                        child: IgnorePointer(
                          ignoring: !visible,
                          child: AnimatedOpacity(
                            key: const Key('top_bar_opacity'),
                            opacity: visible ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeInOut,
                            child: topBarChild,
                          ),
                        ),
                      ),
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                key: const Key('ignite_toggle_button'),
                                tooltip: l10n.tooltipToggleFlame,
                                icon: Icon(
                                  state.isIgnited
                                      ? Icons.local_fire_department
                                      : Icons.fireplace_outlined,
                                  color: state.isIgnited
                                      ? state.profile.mainBodyColor
                                      : Colors.white38,
                                  size: 28,
                                ),
                                onPressed: () => vm.toggleIgnition(),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    key: const Key('camera_toggle_button'),
                                    tooltip: l10n.tooltipToggleCamera,
                                    icon: Icon(
                                      state.isCameraBackgroundEnabled
                                          ? Icons.videocam
                                          : Icons.videocam_off_outlined,
                                      color: state.isCameraBackgroundEnabled
                                          ? Colors.white
                                          : Colors.white60,
                                      size: 28,
                                    ),
                                    onPressed: () =>
                                        vm.toggleCameraBackground(),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    key: const Key('mic_toggle_button'),
                                    tooltip: l10n.tooltipToggleMic,
                                    icon: Icon(
                                      state.isMicBlowoutEnabled
                                          ? Icons.mic
                                          : Icons.mic_off_outlined,
                                      color: state.isMicBlowoutEnabled
                                          ? Colors.white
                                          : Colors.white60,
                                      size: 28,
                                    ),
                                    onPressed: () async {
                                      final target = !state.isMicBlowoutEnabled;
                                      final granted =
                                          await vm.toggleMicBlowout(target);
                                      if (target &&
                                          !granted &&
                                          context.mounted) {
                                        ScaffoldMessenger.of(context)
                                          ..hideCurrentSnackBar()
                                          ..showSnackBar(
                                            SnackBar(
                                              key: const Key(
                                                  'mic_permission_snackbar'),
                                              content: Text(
                                                l10n.micPermissionRequiredMessage,
                                              ),
                                              action: SnackBarAction(
                                                label: l10n.actionSettings,
                                                onPressed:
                                                    vm.openCameraSettings,
                                              ),
                                            ),
                                          );
                                      }
                                    },
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    key: const Key('sound_toggle_button'),
                                    tooltip: l10n.tooltipToggleSound,
                                    icon: Icon(
                                      state.isSoundEnabled
                                          ? Icons.volume_up
                                          : Icons.volume_off_outlined,
                                      color: state.isSoundEnabled
                                          ? Colors.white
                                          : Colors.white60,
                                      size: 28,
                                    ),
                                    onPressed: () => vm.toggleSound(),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    tooltip: l10n.tooltipCustomizeLighter,
                                    icon: const Icon(Icons.tune_rounded,
                                        color: Colors.white70, size: 28),
                                    onPressed: _showCustomizer,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Bottom tip label (auto-hides with top bar while ignited)
                  Positioned(
                    bottom: 24,
                    left: 0,
                    right: 0,
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _controlsVisible,
                      builder: (context, visible, tipChild) => ExcludeSemantics(
                        excluding: !visible,
                        child: IgnorePointer(
                          child: AnimatedOpacity(
                            key: const Key('bottom_tip_opacity'),
                            opacity: visible ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeInOut,
                            child: tipChild,
                          ),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          state.isIgnited
                              ? l10n.stageTipIgnited
                              : (state.skin.bodyType == LighterBodyType.candle
                                  ? l10n.stageTipExtinguishedCandle
                                  : l10n.stageTipExtinguished),
                          style: const TextStyle(
                              color: Colors.white24,
                              fontSize: 13,
                              letterSpacing: 0.5),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

@immutable
class _StageLayoutState {
  final LighterSkin skin;
  final FlameProfile profile;
  final bool isIgnited;
  final bool isLidOpen;
  final bool isCameraBackgroundEnabled;
  final bool isMicBlowoutEnabled;
  final bool isSoundEnabled;

  const _StageLayoutState({
    required this.skin,
    required this.profile,
    required this.isIgnited,
    required this.isLidOpen,
    required this.isCameraBackgroundEnabled,
    required this.isMicBlowoutEnabled,
    required this.isSoundEnabled,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _StageLayoutState &&
          skin.id == other.skin.id &&
          profile.id == other.profile.id &&
          profile.mainBodyColor == other.profile.mainBodyColor &&
          profile.rootBaseColor == other.profile.rootBaseColor &&
          profile.innerCoreColor == other.profile.innerCoreColor &&
          profile.outerHaloColor == other.profile.outerHaloColor &&
          isIgnited == other.isIgnited &&
          isLidOpen == other.isLidOpen &&
          isCameraBackgroundEnabled == other.isCameraBackgroundEnabled &&
          isMicBlowoutEnabled == other.isMicBlowoutEnabled &&
          isSoundEnabled == other.isSoundEnabled;

  @override
  int get hashCode => Object.hash(
        skin.id,
        profile.id,
        profile.mainBodyColor,
        profile.rootBaseColor,
        profile.innerCoreColor,
        profile.outerHaloColor,
        isIgnited,
        isLidOpen,
        isCameraBackgroundEnabled,
        isMicBlowoutEnabled,
        isSoundEnabled,
      );
}
