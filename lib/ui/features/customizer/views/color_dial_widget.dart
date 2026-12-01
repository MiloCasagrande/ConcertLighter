// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/l10n_extensions.dart';

/// Interactive circular color dial widget that maps hue to angle and saturation
/// to radial distance, with brightness slider and recent color suggestions.
class ColorDialWidget extends StatefulWidget {
  final Color initialColor;
  final List<Color> recentColors;
  final ValueChanged<Color> onColorChanged;

  const ColorDialWidget({
    super.key,
    required this.initialColor,
    required this.recentColors,
    required this.onColorChanged,
  });

  @override
  State<ColorDialWidget> createState() => _ColorDialWidgetState();
}

class _ColorDialWidgetState extends State<ColorDialWidget> {
  late double _hue;
  late double _saturation;
  late double _value;
  Color? _exactSelectedColor;

  static const double _dialSize = 220.0;

  @override
  void initState() {
    super.initState();
    _initFromColor(widget.initialColor);
  }

  @override
  void didUpdateWidget(covariant ColorDialWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialColor.toARGB32() != widget.initialColor.toARGB32() &&
        widget.initialColor.toARGB32() != _currentColor.toARGB32()) {
      setState(() {
        _initFromColor(widget.initialColor);
      });
    }
  }

  void _initFromColor(Color color) {
    _exactSelectedColor = color;
    final hsv = HSVColor.fromColor(color);
    _hue = hsv.hue;
    _saturation = hsv.saturation;
    _value = hsv.value.clamp(0.15, 1.0);
  }

  Color get _currentColor {
    if (_exactSelectedColor != null) {
      return _exactSelectedColor!;
    }
    return HSVColor.fromAHSV(1.0, _hue, _saturation, _value).toColor();
  }

  void _handleDialGesture(Offset localPosition, double size) {
    final center = Offset(size / 2, size / 2);
    final radius = size / 2;
    final dx = localPosition.dx - center.dx;
    final dy = localPosition.dy - center.dy;
    final dist = math.sqrt(dx * dx + dy * dy);

    final newSaturation = (dist / radius).clamp(0.0, 1.0);
    double newHue = _hue;
    if (dist > 1.0) {
      final rad = math.atan2(dy, dx);
      newHue = (rad * 180.0 / math.pi + 360.0) % 360.0;
    }

    _exactSelectedColor = null;
    setState(() {
      _hue = newHue;
      _saturation = newSaturation;
    });
    widget.onColorChanged(_currentColor);
  }

  void _selectRecentColor(Color color) {
    final hsv = HSVColor.fromColor(color);
    setState(() {
      _exactSelectedColor = color;
      _hue = hsv.hue;
      _saturation = hsv.saturation;
      _value = hsv.value.clamp(0.15, 1.0);
    });
    widget.onColorChanged(color);
  }

  String _formatHex(Color color) {
    final argb = color.toARGB32();
    final hex =
        (argb & 0x00FFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();
    return '#$hex';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currentColor = _currentColor;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Active color preview circle with hex label
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              key: const Key('active_color_preview'),
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: currentColor,
                border: Border.all(color: Colors.white38, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: currentColor.withValues(alpha: 0.4),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              _formatHex(currentColor),
              key: const Key('active_color_hex'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Radial color dial
        Center(
          child: GestureDetector(
            key: const Key('color_dial_gesture_detector'),
            onPanStart: (details) =>
                _handleDialGesture(details.localPosition, _dialSize),
            onPanUpdate: (details) =>
                _handleDialGesture(details.localPosition, _dialSize),
            onTapDown: (details) =>
                _handleDialGesture(details.localPosition, _dialSize),
            child: CustomPaint(
              key: const Key('color_dial_custom_paint'),
              size: const Size(_dialSize, _dialSize),
              painter: _RadialDialPainter(
                hue: _hue,
                saturation: _saturation,
                value: _value,
                currentColor: currentColor,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Value/brightness slider
        Row(
          children: [
            const Icon(Icons.brightness_6, size: 20, color: Colors.white70),
            const SizedBox(width: 8),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 8),
                  overlayShape:
                      const RoundSliderOverlayShape(overlayRadius: 16),
                ),
                child: Slider(
                  key: const Key('brightness_slider'),
                  value: _value,
                  min: 0.15,
                  max: 1.0,
                  activeColor: currentColor,
                  inactiveColor: Colors.white24,
                  onChanged: (val) {
                    _exactSelectedColor = null;
                    setState(() {
                      _value = val;
                    });
                    widget.onColorChanged(_currentColor);
                  },
                ),
              ),
            ),
          ],
        ),

        // Recent colors suggestions
        if (widget.recentColors.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                l10n.colorDialRecentLabel,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 12),
              for (int i = 0; i < widget.recentColors.take(3).length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Tooltip(
                  message: l10n.colorDialRecentColorTooltip,
                  child: Semantics(
                    button: true,
                    label: l10n.colorDialRecentColorSemantic(
                      widget.recentColors[i]
                          .toARGB32()
                          .toRadixString(16)
                          .padLeft(8, '0')
                          .toUpperCase(),
                    ),
                    child: GestureDetector(
                      key: Key('recent_color_$i'),
                      onTap: () => _selectRecentColor(widget.recentColors[i]),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.recentColors[i],
                          border: Border.all(
                            color: currentColor.toARGB32() ==
                                    widget.recentColors[i].toARGB32()
                                ? Colors.white
                                : Colors.white24,
                            width: currentColor.toARGB32() ==
                                    widget.recentColors[i].toARGB32()
                                ? 2.5
                                : 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _RadialDialPainter extends CustomPainter {
  final double hue;
  final double saturation;
  final double value;
  final Color currentColor;

  const _RadialDialPainter({
    required this.hue,
    required this.saturation,
    required this.value,
    required this.currentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;

    // Dial background circle clip
    final circlePath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    canvas.save();
    canvas.clipPath(circlePath);

    // 1. Hue sweep gradient (angular dimension)
    final sweepPaint = Paint()
      ..shader = const SweepGradient(
        colors: [
          Color(0xFFFF0000), // Red 0°
          Color(0xFFFFFF00), // Yellow 60°
          Color(0xFF00FF00), // Green 120°
          Color(0xFF00FFFF), // Cyan 180°
          Color(0xFF0000FF), // Blue 240°
          Color(0xFFFF00FF), // Magenta 300°
          Color(0xFFFF0000), // Red 360°
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, sweepPaint);

    // 2. Saturation radial gradient (center is white, edge is transparent)
    final saturationPaint = Paint()
      ..shader = const RadialGradient(
        colors: [
          Color(0xFFFFFFFF),
          Color(0x00FFFFFF),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, saturationPaint);

    // 3. Value darkness overlay
    if (value < 1.0) {
      final darknessPaint = Paint()
        ..color = Colors.black.withValues(alpha: (1.0 - value).clamp(0.0, 1.0));
      canvas.drawCircle(center, radius, darknessPaint);
    }

    canvas.restore();

    // Dial outer subtle border
    final borderPaint = Paint()
      ..color = Colors.white24
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius, borderPaint);

    // Thumb handle tracking current hue & saturation
    final angleRad = hue * math.pi / 180.0;
    final thumbDist = saturation * radius;
    final thumbCenter = Offset(
      center.dx + thumbDist * math.cos(angleRad),
      center.dy + thumbDist * math.sin(angleRad),
    );

    // Thumb shadow
    canvas.drawCircle(
      thumbCenter,
      12.0,
      Paint()
        ..color = Colors.black38
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    // Thumb white outline
    canvas.drawCircle(
      thumbCenter,
      11.0,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Thumb inner color fill
    canvas.drawCircle(
      thumbCenter,
      9.0,
      Paint()
        ..color = currentColor
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _RadialDialPainter oldDelegate) {
    return oldDelegate.hue != hue ||
        oldDelegate.saturation != saturation ||
        oldDelegate.value != value ||
        oldDelegate.currentColor != currentColor;
  }
}
