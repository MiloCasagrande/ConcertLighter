// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import '../../domain/models/lighter_skin.dart';

abstract class LighterSkinRepository {
  List<LighterSkin> getAllSkins();
  LighterSkin getDefaultSkin();
  LighterSkin? findSkinByIdOrName(String query);
}

class StaticLighterSkinRepository implements LighterSkinRepository {
  final List<LighterSkin> _skins;

  const StaticLighterSkinRepository({
    List<LighterSkin> skins = LighterSkin.defaultSkins,
  }) : _skins = skins;

  @override
  List<LighterSkin> getAllSkins() => List.unmodifiable(_skins);

  @override
  LighterSkin getDefaultSkin() => _skins.first;

  @override
  LighterSkin? findSkinByIdOrName(String query) {
    final lower = query.toLowerCase();
    for (final skin in _skins) {
      if (skin.id.toLowerCase().contains(lower) ||
          skin.name.toLowerCase().contains(lower)) {
        return skin;
      }
    }
    return null;
  }
}
