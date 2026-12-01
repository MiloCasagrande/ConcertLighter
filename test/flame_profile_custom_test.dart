// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/domain/models/flame_profile.dart';

void main() {
  test('FlameProfile.fromCustomColor generates cohesive 4-tier palette', () {
    const inputColor = Color(0xFFE040FB); // Vivid Purple
    final profile = FlameProfile.fromCustomColor(inputColor);

    expect(profile.id, 'flame_custom');
    expect(profile.name, 'Custom');
    expect(profile.mainBodyColor, inputColor);

    // Inner core must be brighter and much lower saturation than body
    final coreHsv = HSVColor.fromColor(profile.innerCoreColor);
    final bodyHsv = HSVColor.fromColor(profile.mainBodyColor);
    expect(coreHsv.saturation, lessThan(bodyHsv.saturation));
    expect(coreHsv.value, greaterThanOrEqualTo(0.95));

    // Root and outer halo must be non-null and valid colors
    expect(profile.rootBaseColor.a, 1.0);
    expect(profile.outerHaloColor.a, 1.0);
  });
}
