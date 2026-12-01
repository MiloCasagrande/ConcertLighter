// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/data/repositories/flame_profile_repository.dart';

void main() {
  late StaticFlameProfileRepository repository;

  setUp(() {
    repository = const StaticFlameProfileRepository();
  });

  test('getAllProfiles returns list of profiles', () {
    final profiles = repository.getAllProfiles();
    expect(profiles.length, greaterThanOrEqualTo(8));
  });

  test('getDefaultProfile returns first profile', () {
    final defaultProfile = repository.getDefaultProfile();
    expect(defaultProfile.id, 'flame_classic_orange');
  });

  test('getProfileForId returns matching profile or fallback', () {
    expect(repository.getProfileForId('flame_naphtha').name, 'Naphtha');
    expect(repository.getProfileForId('unknown_id').id, 'flame_classic_orange');
  });

  test('findProfileByIdOrName finds profile case-insensitively', () {
    expect(
        repository.findProfileByIdOrName('butane')?.id, 'flame_classic_orange');
    expect(repository.findProfileByIdOrName('NAPHTHA')?.id, 'flame_naphtha');
    expect(repository.findProfileByIdOrName('non_existent'), isNull);
  });
}
