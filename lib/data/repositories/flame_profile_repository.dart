// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import '../../domain/models/flame_profile.dart';

abstract class FlameProfileRepository {
  List<FlameProfile> getAllProfiles();
  FlameProfile getDefaultProfile();
  FlameProfile? findProfileByIdOrName(String query);
  FlameProfile getProfileForId(String id);
}

class StaticFlameProfileRepository implements FlameProfileRepository {
  final List<FlameProfile> _profiles;

  const StaticFlameProfileRepository({
    List<FlameProfile> profiles = FlameProfile.defaultProfiles,
  }) : _profiles = profiles;

  @override
  List<FlameProfile> getAllProfiles() => List.unmodifiable(_profiles);

  @override
  FlameProfile getDefaultProfile() => _profiles.first;

  @override
  FlameProfile? findProfileByIdOrName(String query) {
    final lower = query.toLowerCase();
    for (final profile in _profiles) {
      if (profile.id.toLowerCase().contains(lower) ||
          profile.name.toLowerCase().contains(lower)) {
        return profile;
      }
    }
    return null;
  }

  @override
  FlameProfile getProfileForId(String id) {
    return _profiles.firstWhere(
      (p) => p.id == id,
      orElse: () => _profiles.first,
    );
  }
}
