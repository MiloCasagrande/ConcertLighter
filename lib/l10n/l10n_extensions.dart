// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/widgets.dart';

import '../domain/models/flame_profile.dart';
import '../domain/models/lighter_skin.dart';
import 'app_localizations.dart';
import 'app_localizations_en.dart';

/// Convenience localization helpers on [BuildContext] and [AppLocalizations].
extension L10nContext on BuildContext {
  /// Returns the active [AppLocalizations], falling back to English when
  /// widgets are pumped in isolation without localization delegates.
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? AppLocalizationsEn();
}

extension LocalizedCatalogNames on AppLocalizations {
  /// Returns the localized display name for a built-in [LighterSkin], falling
  /// back to [LighterSkin.name] for custom or test skins.
  String localizedSkinName(LighterSkin skin) => switch (skin.id) {
        'skin_classic' => skinNameClassic,
        'skin_flip_top' => skinNameFlipTop,
        'skin_wand' => skinNameUtilityWand,
        'skin_candle' => skinNameCandle,
        _ => skin.name,
      };

  /// Returns the localized display name for a built-in [FlameProfile], falling
  /// back to [FlameProfile.name] for custom or test profiles.
  String localizedProfileName(FlameProfile profile) => switch (profile.id) {
        'flame_classic_orange' => fuelNameButane,
        'flame_naphtha' => fuelNameNaphtha,
        'flame_emerald_green' => fuelNameBoricAcid,
        'flame_strontium_crimson' => fuelNameStrontium,
        'flame_electric_blue' => fuelNameCopper,
        'flame_synth_purple' => fuelNamePotassium,
        'flame_solar_white' => fuelNameMagnesium,
        'flame_sodium_amber' => fuelNameSodium,
        'flame_custom' => customFuelLabel,
        _ => profile.name,
      };
}
