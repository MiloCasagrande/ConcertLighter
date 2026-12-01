// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/ui/features/customizer/views/color_dial_widget.dart';

void main() {
  testWidgets(
      'ColorDialWidget renders dial, recent colors, and responds to taps',
      (WidgetTester tester) async {
    Color selectedColor = const Color(0xFFFF0000);
    final recents = [const Color(0xFF00FF00), const Color(0xFF0000FF)];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ColorDialWidget(
            initialColor: selectedColor,
            recentColors: recents,
            onColorChanged: (c) => selectedColor = c,
          ),
        ),
      ),
    );

    // Verify recent color circles are displayed with semantics and tooltips
    expect(find.text('Recent'), findsOneWidget);
    expect(find.byKey(const Key('recent_color_0')), findsOneWidget);
    expect(find.byKey(const Key('recent_color_1')), findsOneWidget);
    expect(find.bySemanticsLabel('Recent color #FF00FF00'), findsOneWidget);
    expect(find.bySemanticsLabel('Recent color #FF0000FF'), findsOneWidget);
    expect(find.byTooltip('Recent color'), findsNWidgets(2));

    // Tap a recent color
    await tester.tap(find.byKey(const Key('recent_color_0')));
    await tester.pump();
    expect(selectedColor, const Color(0xFF00FF00));
  });

  testWidgets('ColorDialWidget displays hex code preview',
      (WidgetTester tester) async {
    Color selectedColor = const Color(0xFFFF0000);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ColorDialWidget(
            initialColor: selectedColor,
            recentColors: const [],
            onColorChanged: (c) => selectedColor = c,
          ),
        ),
      ),
    );

    expect(find.text('#FF0000'), findsOneWidget);
    // When recentColors is empty, 'Recent' label is not shown
    expect(find.text('Recent'), findsNothing);
  });

  testWidgets('ColorDialWidget responds to dial drag and updates color',
      (WidgetTester tester) async {
    Color selectedColor = const Color(0xFFFF0000);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ColorDialWidget(
              initialColor: selectedColor,
              recentColors: const [],
              onColorChanged: (c) => selectedColor = c,
            ),
          ),
        ),
      ),
    );

    final dialFinder = find.byKey(const Key('color_dial_gesture_detector'));
    expect(dialFinder, findsOneWidget);

    // Tap near bottom-center of the dial (towards 90 degrees - green/yellow hue)
    final dialCenter = tester.getCenter(dialFinder);
    await tester.tapAt(dialCenter + const Offset(0, 60));
    await tester.pump();

    expect(selectedColor, isNot(const Color(0xFFFF0000)));
  });

  testWidgets('ColorDialWidget brightness slider updates color value',
      (WidgetTester tester) async {
    Color selectedColor = const Color(0xFFFF0000);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ColorDialWidget(
              initialColor: selectedColor,
              recentColors: const [],
              onColorChanged: (c) => selectedColor = c,
            ),
          ),
        ),
      ),
    );

    final sliderFinder = find.byKey(const Key('brightness_slider'));
    expect(sliderFinder, findsOneWidget);

    // Drag slider towards minimum (left)
    await tester.drag(sliderFinder, const Offset(-100, 0));
    await tester.pump();

    final hsv = HSVColor.fromColor(selectedColor);
    expect(hsv.value, lessThan(0.9));
  });
}
