// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/domain/models/lighter_skin.dart';
import 'package:concert_lighter/domain/models/flame_profile.dart';
import 'package:concert_lighter/domain/models/lighter_zoom.dart';
import 'package:concert_lighter/data/repositories/lighter_skin_repository.dart';
import 'package:concert_lighter/data/repositories/flame_profile_repository.dart';
import 'package:concert_lighter/data/repositories/color_history_repository.dart';
import 'package:concert_lighter/data/services/color_storage_service.dart';
import 'package:concert_lighter/data/services/sensor_service.dart';
import 'package:concert_lighter/data/services/haptic_service.dart';
import 'package:concert_lighter/ui/features/concert_stage/view_models/concert_stage_view_model.dart';

ConcertStageViewModel createTestViewModel({
  LighterSkin? initialSkin,
  FlameProfile? initialProfile,
  bool isIgnited = true,
  LighterZoom initialZoom = LighterZoom.full,
}) {
  return ConcertStageViewModel(
    skinRepository: const StaticLighterSkinRepository(),
    profileRepository: const StaticFlameProfileRepository(),
    colorHistoryRepository: DefaultColorHistoryRepository(
      storageService: SharedPreferencesColorStorageService(),
    ),
    sensorService: SensorService(autoStart: false),
    hapticService: const HapticService(),
    initialSkin: initialSkin,
    initialProfile: initialProfile,
    isIgnited: isIgnited,
    initialZoom: initialZoom,
    autoStartSensors: false,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Models & State Tests', () {
    test('defaultSkins contains photoreal Classic, Flip-Top, Utility Wand, and Wax Candle skins', () {
      final skins = const StaticLighterSkinRepository().getAllSkins();
      expect(skins.length, 4);
      final ids = skins.map((s) => s.id).toList();
      expect(
        ids,
        containsAll(['skin_classic', 'skin_flip_top', 'skin_wand', 'skin_candle']),
      );

      final wand = skins.firstWhere((s) => s.id == 'skin_wand');
      expect(wand.name, 'Utility Wand');
      expect(wand.bodyType, LighterBodyType.utility);
      expect(wand.wickAnchorRatio, const Offset(0.50, 0.08));
      expect(wand.flameBaseWidth, 0.9);
      expect(wand.bodyAspectRatio, 0.38);
      expect(wand.imageAssetPath, 'assets/images/lighter_wand.png');

      final candle = skins.firstWhere((s) => s.id == 'skin_candle');
      expect(candle.name, 'Wax Candle');
      expect(candle.bodyType, LighterBodyType.candle);
      expect(candle.flameBaseWidth, 0.95);
      expect(candle.bodyAspectRatio, 768.0 / 1376.0);
      expect(candle.defaultProfileId, 'flame_naphtha');
      expect(candle.imageAssetPath, 'assets/images/lighter_candle.png');
    });

    test(
        'defaultProfiles contains vibrant flame profiles with valid root and body colors',
        () {
      final profiles = const StaticFlameProfileRepository().getAllProfiles();
      expect(profiles.length, greaterThanOrEqualTo(5));
      final butane = profiles.firstWhere((p) => p.id == 'flame_classic_orange');
      final naphtha = profiles.firstWhere((p) => p.id == 'flame_naphtha');

      expect(butane.rootBaseColor, isNotNull);
      expect(butane.innerCoreColor, isNotNull);
      expect(butane.mainBodyColor, isNotNull);
      expect(butane.outerHaloColor, isNotNull);

      // Verify Butane and Naphtha have distinctly different colors
      expect(butane.mainBodyColor != naphtha.mainBodyColor, true);
      expect(butane.outerHaloColor != naphtha.outerHaloColor, true);
      expect(butane.rootBaseColor != naphtha.rootBaseColor, true);
    });

    test(
        'ConcertStageViewModel updates skin, profile, and defaults to skin fuel',
        () {
      final state = createTestViewModel();
      expect(state.isIgnited, true);
      // Classic defaults to Butane
      expect(state.activeProfile.id, 'flame_classic_orange');

      state.toggleIgnition();
      expect(state.isIgnited, false);

      final flipTop = const StaticLighterSkinRepository()
          .getAllSkins()
          .firstWhere((s) => s.id == 'skin_flip_top');
      state.selectSkin(flipTop);
      expect(state.activeSkin.id, 'skin_flip_top');
      // Switching to Flip-Top automatically defaults to Naphtha Distillate
      expect(state.activeProfile.id, 'flame_naphtha');

      final blue = const StaticFlameProfileRepository()
          .getAllProfiles()
          .firstWhere((p) => p.id == 'flame_electric_blue');
      state.selectProfile(blue);
      expect(state.activeProfile.id, 'flame_electric_blue');
    });

    test('ConcertStageViewModel updates and clamps flicker intensity', () {
      final state = createTestViewModel();
      expect(state.flickerIntensity, 1.0);

      state.setFlickerIntensity(1.5);
      expect(state.flickerIntensity, 1.5);

      state.setFlickerIntensity(3.0);
      expect(state.flickerIntensity, 2.0);

      state.setFlickerIntensity(0.1);
      expect(state.flickerIntensity, 0.2);
    });

    test(
        'ConcertStageViewModel initializes with optional initialSkin and initialProfile',
        () {
      final flipTop = const StaticLighterSkinRepository()
          .getAllSkins()
          .firstWhere((s) => s.id == 'skin_flip_top');
      final green = const StaticFlameProfileRepository()
          .getAllProfiles()
          .firstWhere((p) => p.id == 'flame_emerald_green');
      final state = createTestViewModel(
        initialSkin: flipTop,
        initialProfile: green,
        isIgnited: false,
      );

      expect(state.activeSkin.id, 'skin_flip_top');
      expect(state.activeProfile.id, 'flame_emerald_green');
      expect(state.isIgnited, false);
      expect(state.flickerIntensity, 1.0);
    });

    test(
        'ConcertStageViewModel tracks isLidOpen and closes/opens lid correctly',
        () {
      final flipTop = const StaticLighterSkinRepository()
          .getAllSkins()
          .firstWhere((s) => s.bodyType == LighterBodyType.flipTop);
      // isIgnited defaults to true, so we pass false to start unlit
      final state = createTestViewModel(initialSkin: flipTop, isIgnited: false);

      expect(state.isLidOpen, true);

      // Close lid while unlit
      state.setLidOpen(false);
      expect(state.isLidOpen, false);
      expect(state.isIgnited, false);

      // Open lid
      state.setLidOpen(true);
      expect(state.isLidOpen, true);
      expect(state.isIgnited, false);

      // Ignite lighter and close lid
      state.toggleIgnition();
      expect(state.isIgnited, true);

      // Closing lid must extinguish flame
      state.setLidOpen(false);
      expect(state.isLidOpen, false);
      expect(state.isIgnited, false);

      // Re-opening lid leaves flame unlit
      state.setLidOpen(true);
      expect(state.isLidOpen, true);
      expect(state.isIgnited, false);
    });

    test('ConcertStageViewModel resets isLidOpen to true when switching skins',
        () {
      final flipTop = const StaticLighterSkinRepository()
          .getAllSkins()
          .firstWhere((s) => s.bodyType == LighterBodyType.flipTop);
      final classic = const StaticLighterSkinRepository()
          .getAllSkins()
          .firstWhere((s) => s.bodyType == LighterBodyType.classic);
      final state = createTestViewModel(initialSkin: flipTop);

      state.setLidOpen(false);
      expect(state.isLidOpen, false);

      state.selectSkin(classic);
      expect(state.isLidOpen, true);
    });

    test(
        'ConcertStageViewModel prevents closing lid for non-Flip-Top skins and keeps flame ignited',
        () {
      final classic = const StaticLighterSkinRepository()
          .getAllSkins()
          .firstWhere((s) => s.bodyType == LighterBodyType.classic);
      final state = createTestViewModel(initialSkin: classic, isIgnited: true);

      expect(state.isLidOpen, true);
      expect(state.isIgnited, true);

      // Attempt to close lid
      state.setLidOpen(false);

      // Should remain open and ignited
      expect(state.isLidOpen, true);
      expect(state.isIgnited, true);
    });

    test(
        'ConcertStageViewModel tracks zoom level and toggles between full and closeUp',
        () {
      final state = createTestViewModel();
      expect(state.zoom, LighterZoom.full);

      state.setZoom(LighterZoom.closeUp);
      expect(state.zoom, LighterZoom.closeUp);

      state.toggleZoom();
      expect(state.zoom, LighterZoom.full);

      state.toggleZoom();
      expect(state.zoom, LighterZoom.closeUp);
    });

    test(
        'ConcertStageViewModel preserves zoom level across skin and profile changes',
        () {
      final state = createTestViewModel(initialZoom: LighterZoom.closeUp);
      expect(state.zoom, LighterZoom.closeUp);

      final flipTop = const StaticLighterSkinRepository()
          .getAllSkins()
          .firstWhere((s) => s.bodyType == LighterBodyType.flipTop);
      state.selectSkin(flipTop);
      expect(state.zoom, LighterZoom.closeUp);

      final profile =
          const StaticFlameProfileRepository().getAllProfiles().last;
      state.selectProfile(profile);
      expect(state.zoom, LighterZoom.closeUp);
    });
  });
}
