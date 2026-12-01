// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/data/repositories/lighter_skin_repository.dart';

void main() {
  late StaticLighterSkinRepository repository;

  setUp(() {
    repository = const StaticLighterSkinRepository();
  });

  test('getAllSkins returns available default skins', () {
    final skins = repository.getAllSkins();
    expect(skins.length, greaterThanOrEqualTo(2));
    expect(skins.any((s) => s.id == 'skin_classic'), isTrue);
    expect(skins.any((s) => s.id == 'skin_flip_top'), isTrue);
  });

  test('getDefaultSkin returns first skin', () {
    final defaultSkin = repository.getDefaultSkin();
    expect(defaultSkin.id, 'skin_classic');
  });

  test('findSkinByIdOrName matches query by id or name case-insensitively', () {
    expect(repository.findSkinByIdOrName('skin_classic')?.id, 'skin_classic');
    expect(repository.findSkinByIdOrName('Flip-Top')?.id, 'skin_flip_top');
    expect(repository.findSkinByIdOrName('classic')?.id, 'skin_classic');
    expect(repository.findSkinByIdOrName('non_existent'), isNull);
  });
}
