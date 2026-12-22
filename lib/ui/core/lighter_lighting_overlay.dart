// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../domain/models/lighter_skin.dart';
import '../../domain/models/flame_profile.dart';

/// Renders dynamic 2.5D flame lighting, specular highlights, and flint spark
/// particles on top of the lighter body casing.
class LighterLightingOverlay extends StatefulWidget {
  final LighterSkin skin;
  final FlameProfile? profile;
  final bool isIgnited;
  final Offset tilt;
  final double intensity;
  final Widget? child;

  const LighterLightingOverlay({
    super.key,
    required this.skin,
    this.profile,
    this.isIgnited = true,
    this.tilt = Offset.zero,
    this.intensity = 1.0,
    this.child,
  });

  @override
  State<LighterLightingOverlay> createState() => LighterLightingOverlayState();
}

class LighterLightingOverlayState extends State<LighterLightingOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _flickerController;
  late final AnimationController _ignitionController;
  late final AnimationController _sparkController;
  final List<_SparkParticle> _sparks = [];
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _flickerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    if (widget.isIgnited) {
      _flickerController.repeat();
    }

    _ignitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      value: widget.isIgnited ? 1.0 : 0.0,
    );

    _sparkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    )
      ..addListener(() {
        for (final spark in _sparks) {
          spark.update();
        }
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _sparks.clear();
        }
      });
  }

  @override
  void didUpdateWidget(LighterLightingOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isIgnited != oldWidget.isIgnited) {
      if (widget.isIgnited) {
        _flickerController.repeat();
        _ignitionController.forward();
      } else {
        _ignitionController.reverse().then((_) {
          if (!widget.isIgnited && mounted) {
            _flickerController.stop();
          }
        });
      }
    }
  }

  /// Triggers a burst of flint spark particles when striking the wheel
  void triggerSparks() {
    _sparks.clear();
    final (originX, originY) = switch (widget.skin.bodyType) {
      LighterBodyType.flipTop => (0.72, 0.30),
      LighterBodyType.utility || LighterBodyType.candle => (
          widget.skin.wickAnchorRatio.dx,
          widget.skin.wickAnchorRatio.dy,
        ),
      LighterBodyType.classic => (0.65, 0.20),
    };

    for (int i = 0; i < 10; i++) {
      final angle = -math.pi * 0.75 + (_random.nextDouble() - 0.5) * 1.2;
      final speed = 3.0 + _random.nextDouble() * 5.0;
      _sparks.add(
        _SparkParticle(
          x: originX,
          y: originY,
          vx: math.cos(angle) * speed * 0.003,
          vy: math.sin(angle) * speed * 0.003,
          color: _random.nextBool()
              ? const Color(0xFFFFEB3B)
              : const Color(0xFFFF9800),
          size: 1.5 + _random.nextDouble() * 2.5,
        ),
      );
    }
    _sparkController.forward(from: 0.0);
  }

  @override
  void dispose() {
    _flickerController.dispose();
    _ignitionController.dispose();
    _sparkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveProfile =
        widget.profile ?? FlameProfile.defaultProfiles.first;

    return AnimatedBuilder(
      animation: Listenable.merge([
        _flickerController,
        _ignitionController,
        _sparkController,
      ]),
      builder: (context, _) {
        final double t = _flickerController.value * 2.0 * math.pi;
        final double flicker =
            1.0 + 0.15 * math.sin(t * 7.0) * math.cos(t * 11.0);
        final double ignitionAlpha = _ignitionController.value;
        final double flickerFactor = flicker * widget.intensity * ignitionAlpha;

        Widget body = widget.child ?? const SizedBox.expand();

        // When ignited, apply dynamic flame lighting strictly onto the lighter body
        // using ShaderMask with BlendMode.srcATop. Because srcATop preserves destination
        // alpha (alpha_out = dst_alpha), any transparent pixel in the background or around
        // the flame has alpha = 0 and is completely untouched.
        if (flickerFactor > 0.01) {
          final isCandle = widget.skin.bodyType == LighterBodyType.candle;
          body = ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (Rect bounds) {
              final w = bounds.width;
              final h = bounds.height;
              if (w <= 0 || h <= 0) {
                return const LinearGradient(
                  colors: [Colors.transparent, Colors.transparent],
                ).createShader(bounds);
              }
              final wickX =
                  w * widget.skin.wickAnchorRatio.dx + (widget.tilt.dx * 12.0);
              final wickY =
                  h * widget.skin.wickAnchorRatio.dy - (widget.tilt.dy - 1.0) * 6.0;

              return RadialGradient(
                center: Alignment(
                  (wickX / w - 0.5) * 2.0,
                  (wickY / h - 0.5) * 2.0,
                ),
                radius: isCandle ? 0.95 : 0.85,
                colors: isCandle
                    ? [
                        Colors.white.withValues(alpha: 0.40 * flickerFactor),
                        effectiveProfile.mainBodyColor
                            .withValues(alpha: 0.36 * flickerFactor),
                        effectiveProfile.outerHaloColor
                            .withValues(alpha: 0.16 * flickerFactor),
                        Colors.transparent,
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.35 * flickerFactor),
                        effectiveProfile.mainBodyColor
                            .withValues(alpha: 0.28 * flickerFactor),
                        effectiveProfile.outerHaloColor
                            .withValues(alpha: 0.10 * flickerFactor),
                        Colors.transparent,
                      ],
                stops: isCandle
                    ? const [0.0, 0.22, 0.58, 1.0]
                    : const [0.0, 0.25, 0.60, 1.0],
              ).createShader(bounds);
            },
            child: body,
          );
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            body,
            // Sparks fly on top unclipped into the air
            if (_sparks.isNotEmpty && _sparkController.isAnimating)
              CustomPaint(
                painter: _SparksPainter(
                  sparks: _sparks,
                  sparkProgress: _sparkController.value,
                ),
              ),
          ],
        );
      },
    );
  }
}

// ponytail: removed obsolete getLighterSilhouette; ShaderMask(BlendMode.srcATop) natively confines lighting to alpha

class _SparksPainter extends CustomPainter {
  final List<_SparkParticle> sparks;
  final double sparkProgress;
  final Paint _sparkPaint = Paint()..blendMode = BlendMode.plus;

  _SparksPainter({
    required this.sparks,
    required this.sparkProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (sparks.isEmpty || sparkProgress >= 1.0) return;

    final alpha = (1.0 - sparkProgress).clamp(0.0, 1.0);

    for (final spark in sparks) {
      _sparkPaint.color = spark.color.withValues(alpha: alpha);
      final px = spark.x * size.width;
      final py = spark.y * size.height;
      canvas.drawCircle(Offset(px, py), spark.size * alpha, _sparkPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparksPainter oldDelegate) {
    return oldDelegate.sparkProgress != sparkProgress ||
        (sparks.isNotEmpty && oldDelegate.sparks.isNotEmpty);
  }
}

class _SparkParticle {
  double x;
  double y;
  double vx;
  double vy;
  final Color color;
  final double size;

  _SparkParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.size,
  });

  void update() {
    x += vx;
    y += vy;
    vy += 0.0004; // gravity pull on sparks
  }
}
