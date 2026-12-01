// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/ui/features/customizer/views/adaptive_color_dial_dialog.dart';

void main() {
  testWidgets('showAdaptiveColorDialDialog renders Material dialog on Android',
      (WidgetTester tester) async {
    Color? chosenColor;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                chosenColor = await showAdaptiveColorDialDialog(
                  context: context,
                  currentColor: const Color(0xFFE040FB),
                  recentColors: const [Color(0xFF00FF00)],
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Custom Flame Color'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(chosenColor, isNotNull);
  });

  testWidgets('showAdaptiveColorDialDialog renders Cupertino dialog on iOS',
      (WidgetTester tester) async {
    Color? chosenColor;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                chosenColor = await showAdaptiveColorDialDialog(
                  context: context,
                  currentColor: const Color(0xFFE040FB),
                  recentColors: const [],
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    expect(find.text('Custom Flame Color'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(chosenColor, isNotNull);
  });

  testWidgets('showAdaptiveColorDialDialog renders Cupertino dialog on macOS',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.macOS),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                await showAdaptiveColorDialDialog(
                  context: context,
                  currentColor: const Color(0xFFE040FB),
                  recentColors: const [],
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
  });

  testWidgets('Material dialog Cancel button pops null',
      (WidgetTester tester) async {
    Color? chosenColor = const Color(0xFF123456);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                chosenColor = await showAdaptiveColorDialDialog(
                  context: context,
                  currentColor: const Color(0xFFE040FB),
                  recentColors: const [],
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(chosenColor, isNull);
  });

  testWidgets(
      'Cupertino dialog Cancel button pops null and Done button pops color',
      (WidgetTester tester) async {
    Color? chosenColor = const Color(0xFF123456);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                chosenColor = await showAdaptiveColorDialDialog(
                  context: context,
                  currentColor: const Color(0xFFE040FB),
                  recentColors: const [],
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(chosenColor, isNull);

    // Reopen and tap Done
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(chosenColor, const Color(0xFFE040FB));
  });

  testWidgets(
      'Selecting a recent color in Material dialog returns selected color on Done',
      (WidgetTester tester) async {
    Color? chosenColor;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                chosenColor = await showAdaptiveColorDialDialog(
                  context: context,
                  currentColor: const Color(0xFFE040FB),
                  recentColors: const [Color(0xFF00FF00)],
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('recent_color_0')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(chosenColor, const Color(0xFF00FF00));
  });

  testWidgets(
      'Selecting a recent color in Cupertino dialog returns selected color on Done',
      (WidgetTester tester) async {
    Color? chosenColor;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                chosenColor = await showAdaptiveColorDialDialog(
                  context: context,
                  currentColor: const Color(0xFFE040FB),
                  recentColors: const [Color(0xFF00FF00)],
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('recent_color_0')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(chosenColor, const Color(0xFF00FF00));
  });
}
