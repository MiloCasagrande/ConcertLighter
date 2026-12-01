// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/data/services/color_storage_service.dart';
import 'package:concert_lighter/data/repositories/color_history_repository.dart';

class FakeColorStorageService implements ColorStorageService {
  int? customColor;
  List<int> recentColors = [];

  @override
  Future<int?> readCustomColorArgb() async => customColor;

  @override
  Future<void> writeCustomColorArgb(int argb) async {
    customColor = argb;
  }

  @override
  Future<List<int>> readRecentColorArgbs() async => List.of(recentColors);

  @override
  Future<void> writeRecentColorArgbs(List<int> argbs) async {
    recentColors = List.of(argbs);
  }
}

void main() {
  late FakeColorStorageService storage;
  late DefaultColorHistoryRepository repository;

  setUp(() {
    storage = FakeColorStorageService();
    repository = DefaultColorHistoryRepository(storageService: storage);
  });

  test('getSavedCustomColor returns null when uninitialized', () async {
    final color = await repository.getSavedCustomColor();
    expect(color, isNull);
  });

  test('getRecentColors returns empty list when uninitialized', () async {
    final recents = await repository.getRecentColors();
    expect(recents, isEmpty);
  });

  test('saveColorSelection persists and maintains 3-item deduplicated queue',
      () async {
    // 1st color saved
    await repository.saveColorSelection(const Color(0xFFFF0000));
    expect(await repository.getSavedCustomColor(), const Color(0xFFFF0000));
    expect(await repository.getRecentColors(), isEmpty);

    // 2nd color saved -> 1st enters recents
    await repository.saveColorSelection(const Color(0xFF00FF00));
    expect(await repository.getSavedCustomColor(), const Color(0xFF00FF00));
    var recents = await repository.getRecentColors();
    expect(recents, [const Color(0xFFFF0000)]);

    // 3rd color saved -> 2nd enters recents
    await repository.saveColorSelection(const Color(0xFF0000FF));
    recents = await repository.getRecentColors();
    expect(recents, [const Color(0xFF00FF00), const Color(0xFFFF0000)]);

    // 4th color saved -> 3rd enters recents, max length 3 reached
    await repository.saveColorSelection(const Color(0xFFFFFF00));
    recents = await repository.getRecentColors();
    expect(recents, [
      const Color(0xFF0000FF),
      const Color(0xFF00FF00),
      const Color(0xFFFF0000),
    ]);

    // 5th color saved -> oldest item dropped
    await repository.saveColorSelection(const Color(0xFFFF00FF));
    recents = await repository.getRecentColors();
    expect(recents, [
      const Color(0xFFFFFF00),
      const Color(0xFF0000FF),
      const Color(0xFF00FF00),
    ]);

    // Saving identical color does not add duplicate
    await repository.saveColorSelection(const Color(0xFFFF00FF));
    recents = await repository.getRecentColors();
    expect(recents.length, 3);
  });
}
