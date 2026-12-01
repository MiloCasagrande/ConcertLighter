// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import '../../domain/models/flame_profile.dart';

class FlamePainter extends CustomPainter {
  final ui.FragmentShader? shader;
  final ValueNotifier<double> timeNotifier;
  final Offset tilt;
  final FlameProfile profile;
  final double intensity;
  final double baseWidth;
  final double turbulence;
  // ponytail: reuse single Paint object in 60-120fps hot loop
  final Paint _paint = Paint();

  FlamePainter({
    required this.shader,
    required this.timeNotifier,
    required this.tilt,
    required this.profile,
    required this.intensity,
    this.baseWidth = 1.0,
    this.turbulence = 0.0,
  }) : super(repaint: timeNotifier);

  @override
  void paint(Canvas canvas, Size size) {
    if (shader == null) {
      // Fallback procedural canvas rendering if shader is still loading
      _paintFallback(canvas, size);
      return;
    }

    final Color rootColor = profile.rootBaseColor;
    final Color innerColor = profile.innerCoreColor;
    final Color mainColor = profile.mainBodyColor;
    final Color outerColor = profile.outerHaloColor;

    // Set uniforms
    shader!.setFloat(0, size.width);
    shader!.setFloat(1, size.height);
    shader!.setFloat(2, timeNotifier.value);
    shader!.setFloat(3, tilt.dx);
    shader!.setFloat(4, tilt.dy);

    // Root Base Color (RGB normalized) - Premixed combustion root
    shader!.setFloat(5, rootColor.r);
    shader!.setFloat(6, rootColor.g);
    shader!.setFloat(7, rootColor.b);

    // Inner Core Color (RGB normalized) - High heat incandescence
    shader!.setFloat(8, innerColor.r);
    shader!.setFloat(9, innerColor.g);
    shader!.setFloat(10, innerColor.b);

    // Main Body Color (RGB normalized) - Flame body
    shader!.setFloat(11, mainColor.r);
    shader!.setFloat(12, mainColor.g);
    shader!.setFloat(13, mainColor.b);

    // Outer Halo Color (RGB normalized) - Outer mantle & dissipation
    shader!.setFloat(14, outerColor.r);
    shader!.setFloat(15, outerColor.g);
    shader!.setFloat(16, outerColor.b);

    // Intensity
    shader!.setFloat(17, intensity);

    // Base Width scale (1.0 for Classic, 2.2 for Flip-Top)
    shader!.setFloat(18, baseWidth);

    // Turbulence (swing-wind + breath puff)
    shader!.setFloat(19, turbulence);

    // Profile flicker speed
    shader!.setFloat(20, profile.flickerSpeed);

    _paint.shader = shader;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), _paint);
  }

  void _paintFallback(Canvas canvas, Size size) {
    final Color rootColor = profile.rootBaseColor;
    final Color innerColor = profile.innerCoreColor;
    final Color mainColor = profile.mainBodyColor;
    final Color outerColor = profile.outerHaloColor;

    final jitterX = math.sin(timeNotifier.value * 12.0) * 4.0 * turbulence;
    final center = Offset(
      size.width * 0.5 + tilt.dx * 30 + jitterX,
      size.height * 0.5 - (tilt.dy - 1.0) * 15,
    );
    final radius = size.width * 0.35 * baseWidth.clamp(1.0, 1.4);
    _paint.shader = ui.Gradient.radial(
      center,
      radius,
      [
        innerColor,
        mainColor,
        rootColor,
        outerColor,
        Colors.transparent,
      ],
      [0.0, 0.35, 0.65, 0.85, 1.0],
    );
    canvas.drawCircle(center, radius, _paint);
  }

  @override
  bool shouldRepaint(covariant FlamePainter oldDelegate) {
    return oldDelegate.timeNotifier != timeNotifier ||
        oldDelegate.tilt != tilt ||
        oldDelegate.profile != profile ||
        oldDelegate.intensity != intensity ||
        oldDelegate.baseWidth != baseWidth ||
        oldDelegate.turbulence != turbulence ||
        oldDelegate.shader != shader;
  }
}
