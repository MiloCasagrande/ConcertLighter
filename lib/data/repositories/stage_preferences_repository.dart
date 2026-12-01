// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:shared_preferences/shared_preferences.dart';

abstract class StagePreferencesRepository {
  Future<String?> getSavedSkinId();
  Future<void> saveSkinId(String id);
  Future<String?> getSavedProfileId();
  Future<void> saveProfileId(String id);
  Future<String?> getSavedZoom();
  Future<void> saveZoom(String zoomName);
  Future<bool?> getSavedCameraEnabled();
  Future<void> saveCameraEnabled(bool enabled);
  Future<bool?> getSavedSoundEnabled();
  Future<void> saveSoundEnabled(bool enabled);
  Future<bool> getSavedMicBlowoutEnabled();
  Future<void> saveMicBlowoutEnabled(bool enabled);
  Future<double?> getSavedFlickerIntensity();
  Future<void> saveFlickerIntensity(double intensity);
}

class DefaultStagePreferencesRepository implements StagePreferencesRepository {
  static const String skinIdKey = 'stage_skin_id';
  static const String profileIdKey = 'stage_profile_id';
  static const String zoomKey = 'stage_zoom';
  static const String cameraEnabledKey = 'stage_camera_enabled';
  static const String soundEnabledKey = 'stage_sound_enabled';
  static const String micBlowoutEnabledKey = 'stage_mic_blowout_enabled';
  static const String flickerIntensityKey = 'stage_flicker_intensity';

  final SharedPreferences? _preferences;

  // ponytail: Direct SharedPreferences access without indirection keeps persistence minimal and idiomatic.
  DefaultStagePreferencesRepository({SharedPreferences? preferences})
      : _preferences = preferences;

  Future<SharedPreferences> get _prefs async =>
      _preferences ?? await SharedPreferences.getInstance();

  @override
  Future<String?> getSavedSkinId() async {
    final prefs = await _prefs;
    return prefs.getString(skinIdKey);
  }

  @override
  Future<void> saveSkinId(String id) async {
    final prefs = await _prefs;
    await prefs.setString(skinIdKey, id);
  }

  @override
  Future<String?> getSavedProfileId() async {
    final prefs = await _prefs;
    return prefs.getString(profileIdKey);
  }

  @override
  Future<void> saveProfileId(String id) async {
    final prefs = await _prefs;
    await prefs.setString(profileIdKey, id);
  }

  @override
  Future<String?> getSavedZoom() async {
    final prefs = await _prefs;
    return prefs.getString(zoomKey);
  }

  @override
  Future<void> saveZoom(String zoomName) async {
    final prefs = await _prefs;
    await prefs.setString(zoomKey, zoomName);
  }

  @override
  Future<bool?> getSavedCameraEnabled() async {
    final prefs = await _prefs;
    return prefs.getBool(cameraEnabledKey);
  }

  @override
  Future<void> saveCameraEnabled(bool enabled) async {
    final prefs = await _prefs;
    await prefs.setBool(cameraEnabledKey, enabled);
  }

  @override
  Future<bool?> getSavedSoundEnabled() async {
    final prefs = await _prefs;
    return prefs.getBool(soundEnabledKey);
  }

  @override
  Future<void> saveSoundEnabled(bool enabled) async {
    final prefs = await _prefs;
    await prefs.setBool(soundEnabledKey, enabled);
  }

  @override
  Future<bool> getSavedMicBlowoutEnabled() async {
    final prefs = await _prefs;
    return prefs.getBool(micBlowoutEnabledKey) ?? false;
  }

  @override
  Future<void> saveMicBlowoutEnabled(bool enabled) async {
    final prefs = await _prefs;
    await prefs.setBool(micBlowoutEnabledKey, enabled);
  }

  @override
  Future<double?> getSavedFlickerIntensity() async {
    final prefs = await _prefs;
    return prefs.getDouble(flickerIntensityKey);
  }

  @override
  Future<void> saveFlickerIntensity(double intensity) async {
    final prefs = await _prefs;
    await prefs.setDouble(flickerIntensityKey, intensity);
  }
}
