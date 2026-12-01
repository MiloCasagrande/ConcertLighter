// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:concert_lighter/data/repositories/stage_preferences_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DefaultStagePreferencesRepository', () {
    test('returns null when uninitialized', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = DefaultStagePreferencesRepository();

      expect(await repository.getSavedSkinId(), isNull);
      expect(await repository.getSavedProfileId(), isNull);
      expect(await repository.getSavedZoom(), isNull);
      expect(await repository.getSavedCameraEnabled(), isNull);
      expect(await repository.getSavedSoundEnabled(), isNull);
      expect(await repository.getSavedMicBlowoutEnabled(), isFalse);
      expect(await repository.getSavedFlickerIntensity(), isNull);
    });

    test('reads initial mock values from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({
        DefaultStagePreferencesRepository.skinIdKey: 'skin_flip_top_chrome',
        DefaultStagePreferencesRepository.profileIdKey: 'flame_synthwave',
        DefaultStagePreferencesRepository.zoomKey: 'closeUp',
        DefaultStagePreferencesRepository.cameraEnabledKey: true,
        DefaultStagePreferencesRepository.soundEnabledKey: true,
        DefaultStagePreferencesRepository.micBlowoutEnabledKey: true,
        DefaultStagePreferencesRepository.flickerIntensityKey: 1.25,
      });
      final repository = DefaultStagePreferencesRepository();

      expect(await repository.getSavedSkinId(), 'skin_flip_top_chrome');
      expect(await repository.getSavedProfileId(), 'flame_synthwave');
      expect(await repository.getSavedZoom(), 'closeUp');
      expect(await repository.getSavedCameraEnabled(), isTrue);
      expect(await repository.getSavedSoundEnabled(), isTrue);
      expect(await repository.getSavedMicBlowoutEnabled(), isTrue);
      expect(await repository.getSavedFlickerIntensity(), 1.25);
    });

    test('saves and reads skin id', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = DefaultStagePreferencesRepository();

      await repository.saveSkinId('skin_bic_black');
      expect(await repository.getSavedSkinId(), 'skin_bic_black');
    });

    test('saves and reads profile id', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = DefaultStagePreferencesRepository();

      await repository.saveProfileId('flame_custom');
      expect(await repository.getSavedProfileId(), 'flame_custom');
    });

    test('saves and reads zoom', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = DefaultStagePreferencesRepository();

      await repository.saveZoom('full');
      expect(await repository.getSavedZoom(), 'full');

      await repository.saveZoom('closeUp');
      expect(await repository.getSavedZoom(), 'closeUp');
    });

    test('saves and reads camera enabled', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = DefaultStagePreferencesRepository();

      await repository.saveCameraEnabled(true);
      expect(await repository.getSavedCameraEnabled(), isTrue);

      await repository.saveCameraEnabled(false);
      expect(await repository.getSavedCameraEnabled(), isFalse);
    });

    test('saves and reads sound enabled', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = DefaultStagePreferencesRepository();

      await repository.saveSoundEnabled(true);
      expect(await repository.getSavedSoundEnabled(), isTrue);

      await repository.saveSoundEnabled(false);
      expect(await repository.getSavedSoundEnabled(), isFalse);
    });

    test('saves and reads mic blowout enabled', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = DefaultStagePreferencesRepository();

      await repository.saveMicBlowoutEnabled(true);
      expect(await repository.getSavedMicBlowoutEnabled(), isTrue);

      await repository.saveMicBlowoutEnabled(false);
      expect(await repository.getSavedMicBlowoutEnabled(), isFalse);
    });

    test('saves and reads flicker intensity', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = DefaultStagePreferencesRepository();

      await repository.saveFlickerIntensity(0.75);
      expect(await repository.getSavedFlickerIntensity(), 0.75);

      await repository.saveFlickerIntensity(1.35);
      expect(await repository.getSavedFlickerIntensity(), 1.35);
    });
  });
}
