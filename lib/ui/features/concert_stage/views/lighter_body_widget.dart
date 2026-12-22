// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import '../../../../domain/models/lighter_skin.dart';
import '../../../../domain/models/flame_profile.dart';
import '../../../core/lighter_lighting_overlay.dart';

class LighterBodyWidget extends StatefulWidget {
  final LighterSkin skin;
  final VoidCallback? onFlickWheel;
  final VoidCallback? onOpenLid;
  final FlameProfile? profile;
  final bool isIgnited;
  final bool isLidOpen;
  final Offset tilt;
  final double intensity;

  const LighterBodyWidget({
    super.key,
    required this.skin,
    this.onFlickWheel,
    this.onOpenLid,
    this.profile,
    this.isIgnited = true,
    this.isLidOpen = true,
    this.tilt = Offset.zero,
    this.intensity = 1.0,
  });

  @override
  State<LighterBodyWidget> createState() => _LighterBodyWidgetState();
}

class _LighterBodyWidgetState extends State<LighterBodyWidget>
    with SingleTickerProviderStateMixin {
  final GlobalKey<LighterLightingOverlayState> _overlayKey =
      GlobalKey<LighterLightingOverlayState>();

  late AnimationController _lidController;
  late Animation<double> _lidAngle;

  @override
  void initState() {
    super.initState();
    _lidController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 180));
    _lidAngle = Tween<double>(begin: 0.0, end: 1.85).animate(_lidController);
    if (widget.isLidOpen) {
      _lidController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(LighterBodyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLidOpen != oldWidget.isLidOpen) {
      if (widget.isLidOpen) {
        _lidController.forward();
      } else {
        _lidController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _lidController.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.skin.bodyType == LighterBodyType.flipTop && !widget.isLidOpen) {
      widget.onOpenLid?.call();
    } else {
      if (!widget.isIgnited &&
          widget.skin.bodyType != LighterBodyType.candle) {
        _overlayKey.currentState?.triggerSparks();
      }
      widget.onFlickWheel?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget bodyContent;
    if (widget.skin.lidImageAssetPath != null) {
      bodyContent = Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            widget.skin.imageAssetPath!,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
          AnimatedBuilder(
            animation: _lidAngle,
            child: Image.asset(
              widget.skin.lidImageAssetPath!,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
            builder: (context, child) => Transform(
              alignment:
                  const FractionalOffset(455.0 / 1024.0, 433.0 / 1024.0),
              transform: Matrix4.rotationZ(-_lidAngle.value),
              child: child,
            ),
          ),
        ],
      );
    } else {
      // ponytail: all supported skins provide photographic assets
      bodyContent = Image.asset(
        widget.skin.imageAssetPath!,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      );
    }

    return GestureDetector(
      onTap: _handleTap,
      child: LighterLightingOverlay(
        key: _overlayKey,
        skin: widget.skin,
        profile: widget.profile,
        isIgnited: widget.isIgnited,
        tilt: widget.tilt,
        intensity: widget.intensity,
        child: bodyContent,
      ),
    );
  }
}
