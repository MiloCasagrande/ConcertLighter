// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/main.dart';
import 'package:concert_lighter/ui/features/concert_stage/views/concert_screen.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ConcertLighterApp());
    expect(find.byType(ConcertScreen), findsOneWidget);
  });
}
