// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';

class FlameProfile {
  final String id;
  final String name;
  final String fuelDescription;
  final Color rootBaseColor;
  final Color innerCoreColor;
  final Color mainBodyColor;
  final Color outerHaloColor;
  final double defaultIntensity;
  final double flickerSpeed;

  const FlameProfile({
    required this.id,
    required this.name,
    this.fuelDescription = '',
    required this.rootBaseColor,
    required this.innerCoreColor,
    required this.mainBodyColor,
    required this.outerHaloColor,
    this.defaultIntensity = 1.0,
    this.flickerSpeed = 1.0,
  });

  /// Procedurally harmonizes a 4-stage combustion palette from a single custom color.
  static FlameProfile fromCustomColor(Color color) {
    // ponytail: procedural color harmonization without circular use-case indirection
    final hsv = HSVColor.fromColor(color);

    // 1. Main Body: The user's exact chosen color
    final mainBodyColor = color;

    // 2. Inner Core: High-heat combustion center (desaturated & bright)
    final innerCoreColor = hsv
        .withSaturation((hsv.saturation * 0.15).clamp(0.05, 0.25))
        .withValue(1.0)
        .toColor();

    // 3. Root Base: Premixed combustion reaction root (cooler shift, deeper saturation)
    final rootHue = (hsv.hue + 15.0) % 360.0;
    final rootBaseColor = HSVColor.fromAHSV(
      1.0,
      rootHue,
      (hsv.saturation * 1.1).clamp(0.7, 1.0),
      (hsv.value * 0.75).clamp(0.4, 0.8),
    ).toColor();

    // 4. Outer Halo: Mantle dissipation rim (warmer shift, rich saturation)
    final haloHue = (hsv.hue - 10.0 + 360.0) % 360.0;
    final outerHaloColor = HSVColor.fromAHSV(
      1.0,
      haloHue,
      (hsv.saturation * 1.05).clamp(0.6, 1.0),
      (hsv.value * 0.85).clamp(0.5, 0.9),
    ).toColor();

    return FlameProfile(
      id: 'flame_custom',
      name: 'Custom',
      fuelDescription: 'User-selected custom spectral combustion',
      rootBaseColor: rootBaseColor,
      innerCoreColor: innerCoreColor,
      mainBodyColor: mainBodyColor,
      outerHaloColor: outerHaloColor,
    );
  }

  /// Default predefined profiles for backward compatibility and static catalogs.
  static const List<FlameProfile> defaultProfiles = [
    FlameProfile(
      id: 'flame_classic_orange',
      name: 'Butane',
      fuelDescription:
          'Clean pressurized C4H10 gas with luminous lemon-yellow soot incandescence',
      rootBaseColor:
          Color(0xFF00B0FF), // vibrant electric cyan Swan radical root
      innerCoreColor:
          Color(0xFFFFFFFF), // pure brilliant white-hot incandescent core
      mainBodyColor:
          Color(0xFFFFEA00), // radiant luminous lemon-yellow flame body
      outerHaloColor: Color(0xFFFFC400), // sunny warm yellow-gold mantle rim
    ),
    FlameProfile(
      id: 'flame_naphtha',
      name: 'Naphtha',
      fuelDescription:
          'Liquid C7-C9 lighter fluid with warm golden-yellow blackbody soot',
      rootBaseColor: Color(0xFF0D47A1), // deep royal navy combustion root
      innerCoreColor: Color(0xFFFFF8E1), // warm soft ivory-gold core
      mainBodyColor: Color(
          0xFFFFA000), // rich warm golden-amber body with distinct orange warmth
      outerHaloColor: Color(0xFFFF5722), // deep flame-orange mantle rim
    ),
    FlameProfile(
      id: 'flame_emerald_green',
      name: 'Boric Acid',
      fuelDescription:
          'Trimethyl borate B(OCH3)3 with vivid 546nm BO2 radical emission',
      rootBaseColor: Color(0xFF004D40), // deep viridian / teal reaction root
      innerCoreColor: Color(0xFFE8F8F5), // pale mint-white core
      mainBodyColor: Color(0xFF00E676), // vibrant emerald green body
      outerHaloColor: Color(0xFF1B5E20), // dark forest green rim
    ),
    FlameProfile(
      id: 'flame_strontium_crimson',
      name: 'Strontium',
      fuelDescription:
          'Strontium chloride SrCl2 pyrotechnic 650nm scarlet-red emission',
      rootBaseColor: Color(0xFF880E4F), // deep ruby-violet root
      innerCoreColor: Color(0xFFFFEBEE), // coral-white incandescent core
      mainBodyColor: Color(0xFFFF1744), // brilliant scarlet crimson body
      outerHaloColor: Color(0xFFB71C1C), // deep burgundy mantle rim
    ),
    FlameProfile(
      id: 'flame_electric_blue',
      name: 'Copper',
      fuelDescription:
          'Copper(I) chloride CuCl with 430nm electric azure chemiluminescence',
      rootBaseColor: Color(0xFF0D47A1), // deep cobalt navy base
      innerCoreColor: Color(0xFFFFFFFF), // pure white-hot center
      mainBodyColor: Color(0xFF00E5FF), // brilliant electric cyan body
      outerHaloColor: Color(0xFF1976D2), // royal blue outer mantle
    ),
    FlameProfile(
      id: 'flame_synth_purple',
      name: 'Potassium',
      fuelDescription:
          'Potassium salts KCl with violet 404nm and near-IR 768nm doublet',
      rootBaseColor: Color(0xFF1A237E), // deep midnight indigo base
      innerCoreColor: Color(0xFFFCE4EC), // pale lilac core
      mainBodyColor: Color(0xFFE040FB), // neon magenta-purple body
      outerHaloColor: Color(0xFF4A148C), // deep grape violet rim
    ),
    FlameProfile(
      id: 'flame_solar_white',
      name: 'Magnesium',
      fuelDescription:
          'High-enthalpy 2,800°C magnesium oxidation producing blinding white incandescence',
      rootBaseColor: Color(0xFFFFB300), // warm amber-gold ignition root
      innerCoreColor: Color(0xFFFFFFFF), // blinding pure white core
      mainBodyColor: Color(0xFFFFFDE7), // radiant white-gold body
      outerHaloColor: Color(0xFFFFD54F), // soft solar gold dissipation rim
    ),
    FlameProfile(
      id: 'flame_sodium_amber',
      name: 'Sodium',
      fuelDescription:
          'Sodium chloride NaCl atomic emission from intense 589nm D-line doublet',
      rootBaseColor: Color(0xFF1565C0), // royal blue reaction collar
      innerCoreColor: Color(0xFFFFF59D), // pale amber-white core
      mainBodyColor: Color(0xFFFFC107), // pure monochromatic sodium yellow body
      outerHaloColor: Color(0xFFFF8F00), // warm golden amber mantle
    ),
  ];
}
