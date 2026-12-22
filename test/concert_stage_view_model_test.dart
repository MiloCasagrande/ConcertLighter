// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/domain/models/lighter_skin.dart';
import 'package:concert_lighter/domain/models/flame_profile.dart';
import 'package:concert_lighter/domain/models/lighter_zoom.dart';
import 'package:concert_lighter/data/repositories/lighter_skin_repository.dart';
import 'package:concert_lighter/data/repositories/flame_profile_repository.dart';
import 'package:concert_lighter/data/repositories/stage_preferences_repository.dart';
import 'package:concert_lighter/data/services/audio_service.dart';
import 'package:concert_lighter/data/services/breath_detection_service.dart';
import 'package:concert_lighter/ui/features/concert_stage/view_models/concert_stage_view_model.dart';
import 'package:permission_handler/permission_handler.dart';
import 'test_helpers/fake_audio_service.dart';
import 'test_helpers/fake_breath_detection_service.dart';
import 'test_helpers/fake_stage_services.dart';

class FakeStagePreferencesRepository implements StagePreferencesRepository {
  String? savedSkinId;
  String? savedProfileId;
  String? savedZoom;
  bool? savedCameraEnabled;
  bool? savedSoundEnabled;
  bool savedMicBlowoutEnabled = false;
  double? savedFlickerIntensity;
  Future<void>? readDelay;

  @override
  Future<String?> getSavedSkinId() async {
    if (readDelay != null) await readDelay;
    return savedSkinId;
  }

  @override
  Future<void> saveSkinId(String id) async {
    savedSkinId = id;
  }

  @override
  Future<String?> getSavedProfileId() async => savedProfileId;

  @override
  Future<void> saveProfileId(String id) async {
    savedProfileId = id;
  }

  @override
  Future<String?> getSavedZoom() async => savedZoom;

  @override
  Future<void> saveZoom(String zoomName) async {
    savedZoom = zoomName;
  }

  @override
  Future<bool?> getSavedCameraEnabled() async => savedCameraEnabled;

  @override
  Future<void> saveCameraEnabled(bool enabled) async {
    savedCameraEnabled = enabled;
  }

  @override
  Future<bool?> getSavedSoundEnabled() async => savedSoundEnabled;

  @override
  Future<void> saveSoundEnabled(bool enabled) async {
    savedSoundEnabled = enabled;
  }

  @override
  Future<bool> getSavedMicBlowoutEnabled() async => savedMicBlowoutEnabled;

  @override
  Future<void> saveMicBlowoutEnabled(bool enabled) async {
    savedMicBlowoutEnabled = enabled;
  }

  @override
  Future<double?> getSavedFlickerIntensity() async => savedFlickerIntensity;

  @override
  Future<void> saveFlickerIntensity(double intensity) async {
    savedFlickerIntensity = intensity;
  }
}

void main() {
  late StaticLighterSkinRepository skinRepo;
  late StaticFlameProfileRepository profileRepo;
  late FakeColorHistoryRepository colorRepo;
  late FakeStagePreferencesRepository preferencesRepo;
  late FakeSensorService sensorService;
  late FakeHapticService hapticService;
  late FakeAudioService audioService;
  late FakeBreathDetectionService breathService;
  late FakeWakelockService wakelockService;

  setUp(() {
    skinRepo = const StaticLighterSkinRepository();
    profileRepo = const StaticFlameProfileRepository();
    colorRepo = FakeColorHistoryRepository();
    preferencesRepo = FakeStagePreferencesRepository();
    sensorService = FakeSensorService();
    hapticService = FakeHapticService();
    audioService = FakeAudioService();
    breathService = FakeBreathDetectionService();
    wakelockService = FakeWakelockService();
  });

  tearDown(() {
    sensorService.dispose();
    breathService.dispose();
  });

  ConcertStageViewModel createViewModel({
    LighterSkin? initialSkin,
    FlameProfile? initialProfile,
    bool isIgnited = true,
    LighterZoom initialZoom = LighterZoom.full,
    StagePreferencesRepository? preferencesRepository,
    AudioService? customAudioService,
    BreathDetectionService? customBreathService,
    Future<PermissionStatus> Function()? microphonePermissionRequester,
    bool isMicBlowoutEnabled = false,
  }) {
    return ConcertStageViewModel(
      skinRepository: skinRepo,
      profileRepository: profileRepo,
      colorHistoryRepository: colorRepo,
      preferencesRepository: preferencesRepository ?? preferencesRepo,
      sensorService: sensorService,
      hapticService: hapticService,
      audioService: customAudioService ?? audioService,
      breathService: customBreathService ?? breathService,
      wakelockService: wakelockService,
      microphonePermissionRequester: microphonePermissionRequester,
      isMicBlowoutEnabled: isMicBlowoutEnabled,
      initialSkin: initialSkin,
      initialProfile: initialProfile,
      isIgnited: isIgnited,
      initialZoom: initialZoom,
      autoStartSensors: true,
    );
  }

  test(
      'ConcertStageViewModel initializes with default skin and matching profile',
      () {
    final vm = createViewModel();
    expect(vm.activeSkin.id, 'skin_classic');
    expect(vm.activeProfile.id, 'flame_classic_orange');
    expect(vm.isIgnited, isTrue);
    expect(vm.isLidOpen, isTrue);
    expect(vm.zoom, LighterZoom.full);
    expect(vm.tilt, Offset.zero);
    vm.dispose();
  });

  test(
      'toggleIgnition toggles state, calls haptic feedback, and opens closed lid',
      () {
    final flipTop = skinRepo.findSkinByIdOrName('flip_top')!;
    final vm = createViewModel(initialSkin: flipTop, isIgnited: false);
    vm.setLidOpen(false);
    expect(vm.isLidOpen, isFalse);

    vm.toggleIgnition();
    expect(vm.isIgnited, isTrue);
    expect(vm.isLidOpen, isTrue);
    expect(hapticService.igniteCount, 1);

    vm.toggleIgnition();
    expect(vm.isIgnited, isFalse);
    expect(hapticService.igniteCount, 2);
    vm.dispose();
  });

  test('reacts to sensor tilt and flick streams', () async {
    final flipTop = skinRepo.findSkinByIdOrName('flip_top')!;
    final vm = createViewModel(initialSkin: flipTop);

    sensorService.emitTilt(const Offset(0.5, -0.3));
    await Future<void>.delayed(Duration.zero);
    expect(vm.tilt, const Offset(0.5, -0.3));

    // Flick close
    sensorService.emitFlick(false);
    await Future<void>.delayed(Duration.zero);
    expect(vm.isLidOpen, isFalse);
    expect(vm.isIgnited, isFalse);
    expect(hapticService.heavyImpactCount, 1);

    // Flick open
    sensorService.emitFlick(true);
    await Future<void>.delayed(Duration.zero);
    expect(vm.isLidOpen, isTrue);
    expect(hapticService.lightImpactCount, 1);
    vm.dispose();
  });

  test('toggleZoom switches zoom and triggers haptic feedback', () {
    final vm = createViewModel();
    expect(vm.zoom, LighterZoom.full);

    vm.toggleZoom();
    expect(vm.zoom, LighterZoom.closeUp);
    expect(hapticService.lightClickCount, 1);

    vm.toggleZoom();
    expect(vm.zoom, LighterZoom.full);
    expect(hapticService.lightClickCount, 2);
    vm.dispose();
  });

  test('custom flame color lifecycle and history persistence', () async {
    final vm = createViewModel();

    await vm.updateCustomColor(const Color(0xFF00E5FF));
    expect(vm.customFlameColor, const Color(0xFF00E5FF));
    expect(vm.isCustomProfileActive, isTrue);
    expect(vm.activeProfile.id, 'flame_custom');

    // Persist second color -> first enters recents
    await vm.updateCustomColor(const Color(0xFFFF1744));
    expect(vm.customFlameColor, const Color(0xFFFF1744));
    expect(vm.recentFlameColors, [const Color(0xFF00E5FF)]);

    // Load preferences
    final vm2 = createViewModel();
    await vm2.loadPreferences();
    expect(vm2.customFlameColor, const Color(0xFFFF1744));
    expect(vm2.recentFlameColors, [const Color(0xFF00E5FF)]);

    vm.dispose();
    vm2.dispose();
  });

  test(
      'ConcertStageViewModel extinguishes flame and triggers haptic on inversion blowout when ignited',
      () async {
    final vm = createViewModel(isIgnited: true);
    int notifyCount = 0;
    vm.addListener(() => notifyCount++);

    sensorService.emitInversion();
    await Future<void>.delayed(Duration.zero);

    expect(vm.isIgnited, isFalse);
    expect(hapticService.heavyImpactCount, 1);
    expect(notifyCount, greaterThanOrEqualTo(1));
    vm.dispose();
  });

  test('ConcertStageViewModel ignores inversion blowout when already unignited',
      () async {
    final vm = createViewModel(isIgnited: false);
    int notifyCount = 0;
    vm.addListener(() => notifyCount++);

    sensorService.emitInversion();
    await Future<void>.delayed(Duration.zero);

    expect(vm.isIgnited, isFalse);
    expect(hapticService.heavyImpactCount, 0);
    expect(notifyCount, 0);
    vm.dispose();
  });

  test(
      'selecting skin, flame profile, zoom level, and camera toggling call repository save methods',
      () async {
    final vm = createViewModel();
    final flipTop = skinRepo.findSkinByIdOrName('flip_top')!;
    final naphtha = profileRepo.findProfileByIdOrName('naphtha')!;

    vm.selectSkin(flipTop);
    expect(preferencesRepo.savedSkinId, flipTop.id);

    vm.selectProfile(naphtha);
    expect(preferencesRepo.savedProfileId, naphtha.id);

    vm.setZoom(LighterZoom.closeUp);
    expect(preferencesRepo.savedZoom, 'closeUp');

    vm.toggleZoom();
    expect(preferencesRepo.savedZoom, 'full');

    await vm.toggleCameraBackground();
    expect(preferencesRepo.savedCameraEnabled, isTrue);

    await vm.toggleCameraBackground();
    expect(preferencesRepo.savedCameraEnabled, isFalse);

    vm.dispose();
  });

  test(
      'loadPreferences correctly restores saved skin, profile, zoom, and camera enabled flag',
      () async {
    preferencesRepo.savedSkinId = 'skin_flip_top';
    preferencesRepo.savedProfileId = 'flame_naphtha';
    preferencesRepo.savedZoom = 'closeUp';
    preferencesRepo.savedCameraEnabled = true;

    final vm = createViewModel();
    await vm.loadPreferences();

    expect(vm.activeSkin.id, 'skin_flip_top');
    expect(vm.activeProfile.id, 'flame_naphtha');
    expect(vm.zoom, LighterZoom.closeUp);
    expect(vm.isCameraBackgroundEnabled, isTrue);
    vm.dispose();
  });

  test(
      'explicit initialSkin and initialProfile override saved preferences on loadPreferences',
      () async {
    preferencesRepo.savedSkinId = 'skin_flip_top';
    preferencesRepo.savedProfileId = 'flame_naphtha';

    final classicSkin = skinRepo.getDefaultSkin();
    final classicFlame = profileRepo.getDefaultProfile();
    final vm =
        createViewModel(initialSkin: classicSkin, initialProfile: classicFlame);
    await vm.loadPreferences();

    expect(vm.activeSkin.id, classicSkin.id);
    expect(vm.activeProfile.id, classicFlame.id);
    vm.dispose();
  });

  test(
      'loadPreferences restores flame_custom profile when savedProfileId is flame_custom',
      () async {
    preferencesRepo.savedProfileId = 'flame_custom';
    colorRepo.savedColor = const Color(0xFF00FF00);

    final vm = createViewModel();
    await vm.loadPreferences();

    expect(vm.activeProfile.id, 'flame_custom');
    expect(vm.customFlameColor, const Color(0xFF00FF00));
    expect(vm.activeProfile.mainBodyColor, const Color(0xFF00FF00));
    vm.dispose();
  });

  group('Acoustic Sound Effects Integration', () {
    test('toggleIgnition triggers classic ignite for Classic lighter when unmuted', () {
      final vm = createViewModel(isIgnited: false);

      vm.toggleIgnition();
      expect(vm.isIgnited, isTrue);
      expect(audioService.classicIgniteCount, 1);
      expect(audioService.flipTopIgniteCount, 0);
      expect(audioService.flameExtinguishCount, 0);

      // Turning off triggers flame extinguish
      vm.toggleIgnition();
      expect(vm.isIgnited, isFalse);
      expect(audioService.flameExtinguishCount, 1);
      vm.dispose();
    });

    test('toggleIgnition triggers flipTop ignite for Flip-Top lighter when unmuted',
        () {
      final flipTop = skinRepo.findSkinByIdOrName('flip_top')!;
      final vm = createViewModel(initialSkin: flipTop, isIgnited: false);

      vm.toggleIgnition();
      expect(vm.isIgnited, isTrue);
      expect(audioService.flipTopIgniteCount, 1);
      expect(audioService.classicIgniteCount, 0);
      expect(audioService.flameExtinguishCount, 0);

      // Turning off triggers flame extinguish
      vm.toggleIgnition();
      expect(vm.isIgnited, isFalse);
      expect(audioService.flameExtinguishCount, 1);
      vm.dispose();
    });

    test(
        'toggleIgnition triggers piezo click for Utility Wand lighter when unmuted',
        () {
      final wand = skinRepo.findSkinByIdOrName('wand')!;
      final vm = createViewModel(initialSkin: wand, isIgnited: false);

      vm.toggleIgnition();
      expect(vm.isIgnited, isTrue);
      expect(audioService.piezoClickCount, 1);
      expect(audioService.classicIgniteCount, 0);
      expect(audioService.flipTopIgniteCount, 0);
      expect(audioService.flameExtinguishCount, 0);

      // Turning off triggers flame extinguish
      vm.toggleIgnition();
      expect(vm.isIgnited, isFalse);
      expect(audioService.flameExtinguishCount, 1);
      vm.dispose();
    });

    test('toggleIgnition triggers candle ignite for Wax Candle when unmuted', () {
      final candle = skinRepo.findSkinByIdOrName('candle')!;
      final vm = createViewModel(initialSkin: candle, isIgnited: false);

      expect(vm.activeProfile.id, 'flame_naphtha');
      vm.toggleIgnition();
      expect(vm.isIgnited, isTrue);
      expect(audioService.candleIgniteCount, 1);
      expect(audioService.classicIgniteCount, 0);
      expect(audioService.flipTopIgniteCount, 0);
      expect(audioService.piezoClickCount, 0);
      expect(audioService.flameExtinguishCount, 0);

      // Turning off triggers flame extinguish
      vm.toggleIgnition();
      expect(vm.isIgnited, isFalse);
      expect(audioService.flameExtinguishCount, 1);
      vm.dispose();
    });

    test('toggleLid invokes playFlipTopOpen and playFlipTopClose', () {
      final flipTop = skinRepo.findSkinByIdOrName('flip_top')!;
      final vm = createViewModel(initialSkin: flipTop, isIgnited: false);
      expect(vm.isLidOpen, isTrue);

      // Close lid
      vm.toggleLid();
      expect(vm.isLidOpen, isFalse);
      expect(audioService.flipTopCloseCount, 1);
      expect(audioService.flipTopOpenCount, 0);

      // Open lid
      vm.toggleLid();
      expect(vm.isLidOpen, isTrue);
      expect(audioService.flipTopOpenCount, 1);
      expect(audioService.flipTopCloseCount, 1);

      vm.dispose();
    });

    test(
        'toggleSound toggles isSoundEnabled, updates audioService mute state, and persists preference',
        () {
      final vm = createViewModel();
      expect(vm.isSoundEnabled, isTrue);
      expect(audioService.isMuted, isFalse);

      bool notified = false;
      vm.addListener(() => notified = true);

      vm.toggleSound();
      expect(vm.isSoundEnabled, isFalse);
      expect(audioService.isMuted, isTrue);
      expect(preferencesRepo.savedSoundEnabled, isFalse);
      expect(notified, isTrue);

      notified = false;
      vm.toggleSound();
      expect(vm.isSoundEnabled, isTrue);
      expect(audioService.isMuted, isFalse);
      expect(preferencesRepo.savedSoundEnabled, isTrue);
      expect(notified, isTrue);

      vm.dispose();
    });

    test('when muted, audio methods do not emit sound playback', () {
      final vm = createViewModel(isIgnited: false);
      vm.toggleSound();
      expect(vm.isSoundEnabled, isFalse);

      vm.toggleIgnition();
      expect(audioService.playedSounds, isEmpty);
      expect(audioService.classicIgniteCount, 0);
      expect(audioService.flipTopIgniteCount, 0);

      vm.dispose();
    });

    test('loadPreferences restores saved sound enabled preference', () async {
      preferencesRepo.savedSoundEnabled = false;

      final vm = createViewModel();
      await vm.loadPreferences();

      expect(vm.isSoundEnabled, isFalse);
      expect(audioService.isMuted, isTrue);
      vm.dispose();
    });

    test('handleInversionBlowout triggers playFlameExtinguish', () {
      final vm = createViewModel(isIgnited: true);

      vm.handleInversionBlowout();
      expect(vm.isIgnited, isFalse);
      expect(audioService.flameExtinguishCount, 1);
      vm.dispose();
    });
  });

  group('Microphone Breath Blowout Integration', () {
    test(
        'toggleMicBlowout(true) when granted enables, persists, and starts listening if ignited',
        () async {
      final vm = createViewModel(
        isIgnited: true,
        microphonePermissionRequester: () async => PermissionStatus.granted,
      );

      final success = await vm.toggleMicBlowout(true);

      expect(success, isTrue);
      expect(vm.isMicBlowoutEnabled, isTrue);
      expect(preferencesRepo.savedMicBlowoutEnabled, isTrue);
      expect(breathService.isListening, isTrue);
      expect(breathService.startListeningCallCount, 1);
      vm.dispose();
    });

    test('toggleMicBlowout(true) when denied returns false and does not enable',
        () async {
      final vm = createViewModel(
        isIgnited: true,
        microphonePermissionRequester: () async => PermissionStatus.denied,
      );

      final success = await vm.toggleMicBlowout(true);

      expect(success, isFalse);
      expect(vm.isMicBlowoutEnabled, isFalse);
      expect(preferencesRepo.savedMicBlowoutEnabled, isFalse);
      expect(breathService.isListening, isFalse);
      vm.dispose();
    });

    test('toggleMicBlowout(false) disables, persists, and stops listening',
        () async {
      final vm = createViewModel(
        isIgnited: true,
        isMicBlowoutEnabled: true,
      );
      expect(breathService.isListening, isTrue);

      final success = await vm.toggleMicBlowout(false);

      expect(success, isFalse);
      expect(vm.isMicBlowoutEnabled, isFalse);
      expect(preferencesRepo.savedMicBlowoutEnabled, isFalse);
      expect(breathService.isListening, isFalse);
      expect(breathService.stopListeningCallCount, 1);
      vm.dispose();
    });

    test(
        'toggleIgnition starts listening when mic blowout enabled and stops on extinguish',
        () {
      final vm = createViewModel(
        isIgnited: false,
        isMicBlowoutEnabled: true,
      );
      expect(breathService.isListening, isFalse);

      // Ignite
      vm.toggleIgnition();
      expect(vm.isIgnited, isTrue);
      expect(breathService.isListening, isTrue);

      // Extinguish
      vm.toggleIgnition();
      expect(vm.isIgnited, isFalse);
      expect(breathService.isListening, isFalse);
      vm.dispose();
    });

    test('toggleIgnition does not start listening when mic blowout disabled',
        () {
      final vm = createViewModel(
        isIgnited: false,
        isMicBlowoutEnabled: false,
      );

      vm.toggleIgnition();
      expect(vm.isIgnited, isTrue);
      expect(breathService.isListening, isFalse);
      expect(breathService.startListeningCallCount, 0);
      vm.dispose();
    });

    test('blowoutStream event extinguishes flame and stops listening',
        () async {
      final vm = createViewModel(
        isIgnited: true,
        isMicBlowoutEnabled: true,
      );
      expect(vm.isIgnited, isTrue);
      expect(breathService.isListening, isTrue);

      breathService.emitBlowout();
      await Future<void>.delayed(Duration.zero);

      expect(vm.isIgnited, isFalse);
      expect(hapticService.heavyImpactCount, 1);
      expect(audioService.flameExtinguishCount, 1);
      expect(breathService.isListening, isFalse);
      vm.dispose();
    });

    test(
        'turbulenceStream events update vm.turbulence while ignited and reset to 0.0 when extinguished',
        () async {
      final vm = createViewModel(
        isIgnited: true,
        isMicBlowoutEnabled: true,
      );
      expect(vm.turbulence, 0.0);

      breathService.emitTurbulence(0.6);
      await Future<void>.delayed(Duration.zero);

      expect(vm.turbulence, greaterThan(0.0));

      vm.extinguishFlame();
      expect(vm.turbulence, 0.0);

      vm.dispose();
    });

    test(
        'setFlickerIntensity persists value and prevents selectProfile from overwriting it',
        () async {
      final vm = createViewModel();
      expect(vm.flickerIntensity, 1.0);

      vm.setFlickerIntensity(1.25);
      expect(vm.flickerIntensity, 1.25);
      expect(preferencesRepo.savedFlickerIntensity, 1.25);

      const otherProfile = FlameProfile(
        id: 'test_profile_override',
        name: 'Test',
        rootBaseColor: Colors.blue,
        innerCoreColor: Colors.white,
        mainBodyColor: Colors.orange,
        outerHaloColor: Colors.red,
        defaultIntensity: 0.8,
      );
      vm.selectProfile(otherProfile);
      expect(vm.flickerIntensity, 1.25);

      vm.dispose();
    });

    test(
        'selectProfile updates flickerIntensity to profile default if user has not customized intensity',
        () {
      final vm = createViewModel();
      const customProfile = FlameProfile(
        id: 'test_profile_default',
        name: 'Test',
        rootBaseColor: Colors.blue,
        innerCoreColor: Colors.white,
        mainBodyColor: Colors.orange,
        outerHaloColor: Colors.red,
        defaultIntensity: 1.3,
      );

      vm.selectProfile(customProfile);
      expect(vm.flickerIntensity, 1.3);

      vm.dispose();
    });

    test('loadPreferences restores saved flicker intensity', () async {
      preferencesRepo.savedFlickerIntensity = 1.35;

      final vm = createViewModel();
      await vm.loadPreferences();

      expect(vm.flickerIntensity, 1.35);
      vm.dispose();
    });

    test(
        'loadPreferences restores saved mic blowout enabled and starts listening if ignited',
        () async {
      preferencesRepo.savedMicBlowoutEnabled = true;

      final vm = createViewModel(isIgnited: true);
      await vm.loadPreferences();

      expect(vm.isMicBlowoutEnabled, isTrue);
      expect(breathService.isListening, isTrue);
      vm.dispose();
    });

    test(
        'handleInversionBlowout still functions seamlessly when mic blowout disabled',
        () {
      final vm = createViewModel(
        isIgnited: true,
        isMicBlowoutEnabled: false,
      );

      vm.handleInversionBlowout();

      expect(vm.isIgnited, isFalse);
      expect(hapticService.heavyImpactCount, 1);
      expect(audioService.flameExtinguishCount, 1);
      vm.dispose();
    });

    test(
        'handleAppLifecycle pauses and resumes breath listening when enabled and ignited',
        () {
      final vm = createViewModel(
        isIgnited: true,
        isMicBlowoutEnabled: true,
      );
      expect(breathService.isListening, isTrue);

      vm.handleAppLifecycle(AppLifecycleState.paused);
      expect(breathService.isListening, isFalse);

      vm.handleAppLifecycle(AppLifecycleState.resumed);
      expect(breathService.isListening, isTrue);
      vm.dispose();
    });

    test(
        'loadPreferences resets isMicBlowoutEnabled to false if startListening returns false',
        () async {
      preferencesRepo.savedMicBlowoutEnabled = true;
      breathService.startListeningResult = false;

      final vm = createViewModel(isIgnited: true);
      await vm.loadPreferences();

      expect(vm.isMicBlowoutEnabled, isFalse);
      expect(preferencesRepo.savedMicBlowoutEnabled, isFalse);
      expect(breathService.isListening, isFalse);
      vm.dispose();
    });
  });

  group('Lifecycle Sensor Suppression & Non-Blocking Preferences', () {
    test(
        'handleAppLifecycle(paused) pauses sensors and suppresses handleLidFlick and handleInversionBlowout until resumed',
        () async {
      final flipTop = skinRepo.findSkinByIdOrName('flip_top')!;
      final vm = createViewModel(initialSkin: flipTop, isIgnited: true);

      vm.handleAppLifecycle(AppLifecycleState.paused);
      expect(sensorService.pauseCount, 1);

      // Emit flick and inversion while paused -> should be ignored
      sensorService.emitFlick(false);
      sensorService.emitInversion();
      await Future<void>.delayed(Duration.zero);

      expect(vm.isLidOpen, isTrue);
      expect(vm.isIgnited, isTrue);
      expect(hapticService.heavyImpactCount, 0);
      expect(audioService.flipTopCloseCount, 0);
      expect(audioService.flameExtinguishCount, 0);

      // Resume -> sensors resume and events work again
      vm.handleAppLifecycle(AppLifecycleState.resumed);
      expect(sensorService.resumeCount, 1);

      sensorService.emitInversion();
      await Future<void>.delayed(Duration.zero);
      expect(vm.isIgnited, isFalse);
      expect(hapticService.heavyImpactCount, 1);

      sensorService.emitFlick(false);
      await Future<void>.delayed(Duration.zero);
      expect(vm.isLidOpen, isFalse);
      expect(audioService.flipTopCloseCount, 1);

      vm.dispose();
    });

    test(
        'calling selectSkin or toggleSound while loadPreferences is in-flight is not overwritten',
        () async {
      final completer = Completer<void>();
      preferencesRepo.readDelay = completer.future;
      preferencesRepo.savedSkinId = 'skin_flip_top';
      preferencesRepo.savedSoundEnabled = true;

      final vm = createViewModel();
      final loadFuture = vm.loadPreferences();

      // User changes skin to wand and mutes sound while loadPreferences is awaiting storage
      final wand = skinRepo.findSkinByIdOrName('wand')!;
      vm.selectSkin(wand);
      vm.toggleSound();
      expect(vm.activeSkin.id, wand.id);
      expect(vm.isSoundEnabled, isFalse);

      completer.complete();
      await loadFuture;

      // User's concurrent edits must remain intact
      expect(vm.activeSkin.id, wand.id);
      expect(vm.isSoundEnabled, isFalse);
      vm.dispose();
    });
  });

  group('Wakelock Keep-Awake Integration', () {
    test(
        'enables wakelock when ignited and disables on extinguish or lid close',
        () {
      final flipTop = skinRepo.findSkinByIdOrName('flip_top')!;
      final vm = createViewModel(initialSkin: flipTop, isIgnited: true);
      expect(wakelockService.isEnabled, isTrue);

      vm.extinguishFlame();
      expect(wakelockService.isEnabled, isFalse);

      vm.toggleIgnition();
      expect(wakelockService.isEnabled, isTrue);

      vm.setLidOpen(false);
      expect(vm.isIgnited, isFalse);
      expect(wakelockService.isEnabled, isFalse);

      vm.dispose();
    });

    test('releases wakelock on pause and restores on resume only if ignited',
        () {
      final vm = createViewModel(isIgnited: true);
      expect(wakelockService.isEnabled, isTrue);

      vm.handleAppLifecycle(AppLifecycleState.paused);
      expect(wakelockService.isEnabled, isFalse);

      vm.handleAppLifecycle(AppLifecycleState.resumed);
      expect(wakelockService.isEnabled, isTrue);

      vm.toggleIgnition();
      expect(wakelockService.isEnabled, isFalse);

      vm.handleAppLifecycle(AppLifecycleState.paused);
      vm.handleAppLifecycle(AppLifecycleState.resumed);
      expect(wakelockService.isEnabled, isFalse);

      vm.dispose();
    });

    test('disables wakelock on dispose', () {
      final vm = createViewModel(isIgnited: true);
      expect(wakelockService.isEnabled, isTrue);

      vm.dispose();
      expect(wakelockService.isEnabled, isFalse);
    });

    test('does not enable wakelock when initialized unlit', () {
      final vm = createViewModel(isIgnited: false);
      expect(wakelockService.isEnabled, isFalse);
      expect(wakelockService.enableCount, 0);
      vm.dispose();
    });

    test(
        'disables wakelock on inactive, hidden, detached, blowout, and inversion',
        () async {
      final vm = createViewModel(
        isIgnited: true,
        isMicBlowoutEnabled: true,
      );
      expect(wakelockService.isEnabled, isTrue);

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.detached,
      ]) {
        vm.handleAppLifecycle(state);
        expect(wakelockService.isEnabled, isFalse);
        vm.handleAppLifecycle(AppLifecycleState.resumed);
        expect(wakelockService.isEnabled, isTrue);
      }

      breathService.emitBlowout();
      await Future<void>.delayed(Duration.zero);
      expect(vm.isIgnited, isFalse);
      expect(wakelockService.isEnabled, isFalse);

      vm.toggleIgnition();
      expect(wakelockService.isEnabled, isTrue);

      sensorService.emitInversion();
      await Future<void>.delayed(Duration.zero);
      expect(vm.isIgnited, isFalse);
      expect(wakelockService.isEnabled, isFalse);

      vm.dispose();
    });
  });
}
