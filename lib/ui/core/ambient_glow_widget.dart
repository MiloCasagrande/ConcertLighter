// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import '../../domain/models/flame_profile.dart';

class AmbientGlowWidget extends StatelessWidget {
  final FlameProfile profile;
  final bool isIgnited;
  final Offset tilt;
  final Widget Function(
    BuildContext context,
    Widget Function(Offset tilt) builder,
  )? tiltBuilder;

  const AmbientGlowWidget({
    super.key,
    required this.profile,
    required this.isIgnited,
    required this.tilt,
    this.tiltBuilder,
  });

  Widget _buildGlow(Offset effectiveTilt) {
    return IgnorePointer(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: isIgnited ? 1.0 : 0.0,
        child: Container(
          key: const Key('ambient_glow_container'),
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(
                effectiveTilt.dx * 0.35,
                -0.2 - (effectiveTilt.dy - 1.0) * 0.20,
              ),
              radius: 1.1,
              colors: [
                profile.mainBodyColor.withValues(alpha: 0.18),
                profile.outerHaloColor.withValues(alpha: 0.08),
                Colors.transparent,
              ],
              stops: const [0.0, 0.45, 1.0],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (tiltBuilder != null) {
      return tiltBuilder!(context, _buildGlow);
    }
    return _buildGlow(tilt);
  }
}
