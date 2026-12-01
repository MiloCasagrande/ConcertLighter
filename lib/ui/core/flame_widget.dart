// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:ui' as ui;
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import '../../domain/models/flame_profile.dart';
import 'flame_painter.dart';

class FlameWidget extends StatefulWidget {
  final Offset tilt;
  final FlameProfile profile;
  final double intensity;
  final bool isIgnited;
  final Size size;
  final double baseWidth;
  final double turbulence;

  const FlameWidget({
    super.key,
    required this.tilt,
    required this.profile,
    this.intensity = 1.0,
    this.isIgnited = true,
    this.size = const Size(200, 300),
    this.baseWidth = 1.0,
    this.turbulence = 0.0,
  });

  @override
  State<FlameWidget> createState() => _FlameWidgetState();
}

class _FlameWidgetState extends State<FlameWidget>
    with SingleTickerProviderStateMixin {
  static Future<ui.FragmentProgram>? _programFuture;
  late final Ticker _ticker;
  final ValueNotifier<double> _timeNotifier = ValueNotifier<double>(0.0);
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    _loadShader();
    _ticker = createTicker((Duration elapsed) {
      if (mounted && widget.isIgnited) {
        _timeNotifier.value = elapsed.inMicroseconds / 1000000.0;
      }
    });
    if (widget.isIgnited) {
      _ticker.start();
    }
  }

  Future<void> _loadShader() async {
    try {
      // ponytail: memoize fragment program asset compilation across widget mounts
      _programFuture ??=
          ui.FragmentProgram.fromAsset('assets/shaders/flame.frag');
      final program = await _programFuture!;
      if (mounted) {
        setState(() {
          _shader = program.fragmentShader();
        });
      }
    } catch (_) {
      _programFuture = null;
      // Fallback handles gracefully in test/unsupported environments
    }
  }

  @override
  void didUpdateWidget(FlameWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isIgnited != oldWidget.isIgnited) {
      if (widget.isIgnited) {
        if (!_ticker.isActive) _ticker.start();
      } else {
        if (_ticker.isActive) _ticker.stop();
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _timeNotifier.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isIgnited) {
      return SizedBox(width: widget.size.width, height: widget.size.height);
    }

    return SizedBox(
      width: widget.size.width,
      height: widget.size.height,
      child: CustomPaint(
        painter: FlamePainter(
          shader: _shader,
          timeNotifier: _timeNotifier,
          tilt: widget.tilt,
          profile: widget.profile,
          intensity: widget.intensity,
          baseWidth: widget.baseWidth,
          turbulence: widget.turbulence,
        ),
      ),
    );
  }
}
