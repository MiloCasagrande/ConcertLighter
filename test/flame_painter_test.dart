// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/domain/models/flame_profile.dart';
import 'package:concert_lighter/ui/core/flame_widget.dart';
import 'package:concert_lighter/ui/core/flame_painter.dart';

void main() {
  testWidgets('FlameWidget mounts and renders fallback cleanly without shader',
      (WidgetTester tester) async {
    final profile = FlameProfile.defaultProfiles.first;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlameWidget(
            tilt: const Offset(0.2, 0.0),
            profile: profile,
            isIgnited: true,
          ),
        ),
      ),
    );

    expect(find.byType(FlameWidget), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);

    // Verify shouldRepaint logic
    final notifier1 = ValueNotifier(1.0);
    final notifier2 = ValueNotifier(2.0);
    final painter1 = FlamePainter(
        shader: null,
        timeNotifier: notifier1,
        tilt: Offset.zero,
        profile: profile,
        intensity: 1.0);
    final painter2 = FlamePainter(
        shader: null,
        timeNotifier: notifier2,
        tilt: Offset.zero,
        profile: profile,
        intensity: 1.0);
    expect(painter2.shouldRepaint(painter1), true);

    // Verify shouldRepaint when tilt changes in 2D
    final painterUpright = FlamePainter(
      shader: null,
      timeNotifier: notifier1,
      tilt: const Offset(0.0, 1.0),
      profile: profile,
      intensity: 1.0,
    );
    final painterTiltedX = FlamePainter(
      shader: null,
      timeNotifier: notifier1,
      tilt: const Offset(1.0, 0.0),
      profile: profile,
      intensity: 1.0,
    );
    final painterInvertedY = FlamePainter(
      shader: null,
      timeNotifier: notifier1,
      tilt: const Offset(0.0, -1.0),
      profile: profile,
      intensity: 1.0,
    );
    expect(painterTiltedX.shouldRepaint(painterUpright), isTrue);
    expect(painterInvertedY.shouldRepaint(painterUpright), isTrue);
    expect(painterUpright.shouldRepaint(painterUpright), isFalse);

    // Verify shouldRepaint when switching from Butane to Naphtha on Flip-Top
    final butane = FlameProfile.defaultProfiles
        .firstWhere((p) => p.id == 'flame_classic_orange');
    final naphtha =
        FlameProfile.defaultProfiles.firstWhere((p) => p.id == 'flame_naphtha');
    final flipTopButane = FlamePainter(
        shader: null,
        timeNotifier: notifier1,
        tilt: Offset.zero,
        profile: butane,
        intensity: 1.0,
        baseWidth: 2.2);
    final flipTopNaphtha = FlamePainter(
        shader: null,
        timeNotifier: notifier1,
        tilt: Offset.zero,
        profile: naphtha,
        intensity: 1.0,
        baseWidth: 2.2);
    expect(flipTopNaphtha.shouldRepaint(flipTopButane), true);
  });

  testWidgets('FlamePainter fallback paints cleanly with non-zero 2D tilt',
      (WidgetTester tester) async {
    final profile = FlameProfile.defaultProfiles.first;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomPaint(
            size: const Size(200, 400),
            painter: FlamePainter(
              shader: null,
              timeNotifier: ValueNotifier(1.0),
              tilt: const Offset(0.7, -0.3),
              profile: profile,
              intensity: 1.0,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(CustomPaint), findsWidgets);
    await expectLater(tester.takeException(), isNull);
  });
}

