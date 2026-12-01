// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:concert_lighter/domain/models/flame_profile.dart';
import 'package:concert_lighter/domain/models/lighter_skin.dart';
import 'package:concert_lighter/l10n/app_localizations.dart';
import 'package:concert_lighter/l10n/l10n_extensions.dart';
import 'package:concert_lighter/main.dart';
import 'package:concert_lighter/ui/features/concert_stage/views/concert_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ConcertLighterApp wires AppLocalizations for English locale',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ConcertLighterApp());
    await tester.pump();

    final context = tester.element(find.byType(ConcertScreen));
    final l10n = AppLocalizations.of(context);
    expect(l10n, isNotNull);
    expect(l10n!.appTitle, 'ConcertLighter');
    expect(l10n.stageTipIgnited, 'Tilt device or drag screen to sway flame');

    // Verify all built-in skins and fuel profiles resolve localized names
    for (final skin in LighterSkin.defaultSkins) {
      expect(l10n.localizedSkinName(skin), skin.name);
    }
    for (final profile in FlameProfile.defaultProfiles) {
      expect(l10n.localizedProfileName(profile), profile.name);
    }
  });
}
