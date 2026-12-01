// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:concert_lighter/data/services/color_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferencesColorStorageService service;

  setUp(() {
    service = SharedPreferencesColorStorageService();
  });

  group('SharedPreferencesColorStorageService', () {
    test('readCustomColorArgb returns null when nothing is stored', () async {
      SharedPreferences.setMockInitialValues({});
      final color = await service.readCustomColorArgb();
      expect(color, isNull);
    });

    test('readRecentColorArgbs returns empty list when nothing is stored',
        () async {
      SharedPreferences.setMockInitialValues({});
      final colors = await service.readRecentColorArgbs();
      expect(colors, isEmpty);
    });

    test('round-trip read and write custom color ARGB', () async {
      SharedPreferences.setMockInitialValues({});
      const expectedArgb = 0xFFFF5722;

      await service.writeCustomColorArgb(expectedArgb);
      final storedArgb = await service.readCustomColorArgb();

      expect(storedArgb, equals(expectedArgb));
    });

    test('round-trip read and write recent color ARGBs', () async {
      SharedPreferences.setMockInitialValues({});
      const expectedArgbs = [0xFFFF5722, 0xFF4CAF50, 0xFF2196F3];

      await service.writeRecentColorArgbs(expectedArgbs);
      final storedArgbs = await service.readRecentColorArgbs();

      expect(storedArgbs, equals(expectedArgbs));
    });

    test('readRecentColorArgbs filters out malformed non-integer strings',
        () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesColorStorageService.recentColorsKey: [
          '4294901760',
          'corrupt',
          'not_a_number',
          '4278255360',
          '',
        ],
      });

      final storedArgbs = await service.readRecentColorArgbs();

      expect(storedArgbs, equals([4294901760, 4278255360]));
    });
  });
}
