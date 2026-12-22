// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import '../../../../data/repositories/color_history_repository.dart';
import '../../../../data/repositories/flame_profile_repository.dart';
import '../../../../data/repositories/lighter_skin_repository.dart';
import '../../../../data/repositories/stage_preferences_repository.dart';
import '../../../../data/services/audio_service.dart';
import '../../../../data/services/breath_detection_service.dart';
import '../../../../data/services/camera_service.dart';
import '../../../../data/services/haptic_service.dart';
import '../../../../data/services/sensor_service.dart';
import '../../../../data/services/wakelock_service.dart';
import '../../../../domain/models/flame_profile.dart';
import '../../../../domain/models/lighter_skin.dart';
import '../../../../domain/models/lighter_zoom.dart';

class ConcertStageViewModel extends ChangeNotifier {
  final LighterSkinRepository _skinRepository;
  final FlameProfileRepository _profileRepository;
  final ColorHistoryRepository _colorHistoryRepository;
  final StagePreferencesRepository? _preferencesRepository;
  final SensorService _sensorService;
  final HapticService _hapticService;
  final CameraService _cameraService;
  final AudioService? _audioService;
  final BreathDetectionService? _breathService;
  final WakelockService? _wakelockService;
  final Future<ph.PermissionStatus> Function() _requestMicrophonePermission;
  final bool _ownsCameraService;
  final bool _ownsSensorService;
  final bool _hasExplicitInitialSkin;
  final bool _hasExplicitInitialProfile;

  StreamSubscription<Offset>? _tiltSub;
  StreamSubscription<bool>? _flickSub;
  StreamSubscription<void>? _inversionSub;
  StreamSubscription<CameraServiceStatus>? _cameraStatusSub;
  StreamSubscription<bool>? _blowoutSub;
  StreamSubscription<double>? _turbulenceSub;

  Offset _tilt = Offset.zero;
  Offset get tilt => _tilt;

  double _turbulence = 0.0;
  double get turbulence => _turbulence;
  double _breathTurbulence = 0.0;

  late LighterSkin _activeSkin;
  LighterSkin get activeSkin => _activeSkin;
  List<LighterSkin> get allSkins => _skinRepository.getAllSkins();

  late FlameProfile _activeProfile;
  FlameProfile get activeProfile => _activeProfile;
  List<FlameProfile> get allProfiles => _profileRepository.getAllProfiles();

  bool _isIgnited;
  bool get isIgnited => _isIgnited;

  bool _isLidOpen = true;
  bool get isLidOpen => _isLidOpen;

  LighterZoom _zoom;
  LighterZoom get zoom => _zoom;

  double _flickerIntensity;
  double get flickerIntensity => _flickerIntensity;

  Color _customFlameColor = const Color(0xFFE040FB);
  Color get customFlameColor => _customFlameColor;

  List<Color> _recentFlameColors = const [];
  List<Color> get recentFlameColors => List.unmodifiable(_recentFlameColors);

  bool get isCustomProfileActive => _activeProfile.id == 'flame_custom';

  bool _isCameraBackgroundEnabled = false;
  bool get isCameraBackgroundEnabled => _isCameraBackgroundEnabled;
  CameraServiceStatus get cameraStatus => _cameraService.status;
  CameraController? get cameraController => _cameraService.controller;

  bool _fallbackSoundEnabled = true;
  bool get isSoundEnabled =>
      _audioService != null ? !_audioService.isMuted : _fallbackSoundEnabled;

  bool _isMicBlowoutEnabled = false;
  bool get isMicBlowoutEnabled => _isMicBlowoutEnabled;

  bool _isAppPaused = false;
  final Set<String> _userModifiedFields = {};

  ConcertStageViewModel({
    required LighterSkinRepository skinRepository,
    required FlameProfileRepository profileRepository,
    required ColorHistoryRepository colorHistoryRepository,
    StagePreferencesRepository? preferencesRepository,
    required SensorService sensorService,
    required HapticService hapticService,
    CameraService? cameraService,
    AudioService? audioService,
    BreathDetectionService? breathService,
    WakelockService? wakelockService,
    Future<ph.PermissionStatus> Function()? microphonePermissionRequester,
    bool ownsSensorService = false,
    LighterSkin? initialSkin,
    FlameProfile? initialProfile,
    bool isIgnited = true,
    double flickerIntensity = 1.0,
    LighterZoom initialZoom = LighterZoom.full,
    bool autoStartSensors = true,
    bool isMicBlowoutEnabled = false,
  })  : _skinRepository = skinRepository,
        _profileRepository = profileRepository,
        _colorHistoryRepository = colorHistoryRepository,
        _preferencesRepository = preferencesRepository,
        _sensorService = sensorService,
        _hapticService = hapticService,
        _cameraService = cameraService ?? FlutterCameraService(),
        _audioService = audioService,
        _breathService = breathService,
        _wakelockService = wakelockService,
        _requestMicrophonePermission = microphonePermissionRequester ??
            (() => ph.Permission.microphone.request()),
        _ownsCameraService = cameraService == null,
        _ownsSensorService = ownsSensorService,
        _hasExplicitInitialSkin = initialSkin != null,
        _hasExplicitInitialProfile = initialProfile != null,
        _isIgnited = isIgnited,
        _isMicBlowoutEnabled = isMicBlowoutEnabled,
        _flickerIntensity = flickerIntensity,
        _zoom = initialZoom {
    _activeSkin = initialSkin ?? _skinRepository.getDefaultSkin();
    _activeProfile = initialProfile ??
        _profileRepository.getProfileForId(_activeSkin.defaultProfileId);
    if (autoStartSensors) {
      _bindSensors();
    }
    _cameraStatusSub = _cameraService.statusStream.listen((_) {
      notifyListeners();
    });
    _blowoutSub = _breathService?.blowoutStream.listen((blowout) {
      if (blowout) {
        extinguishFlame();
      }
    });
    _turbulenceSub = _breathService?.turbulenceStream.listen((bTurb) {
      if (!_isIgnited || _isAppPaused) {
        _breathTurbulence = 0.0;
        return;
      }
      _breathTurbulence = bTurb;
      final double windTurb =
          (_sensorService.currentJerk / 8.0).clamp(0.0, 1.0);
      final double target = math.max(windTurb, _breathTurbulence);
      final double prev = _turbulence;
      _turbulence = _turbulence * 0.7 + target * 0.3;
      if ((_turbulence - prev).abs() > 0.02) {
        notifyListeners();
      }
    });
    if (_isMicBlowoutEnabled && _isIgnited) {
      unawaited(_breathService?.startListening());
    }
    _syncWakelock();
  }

  void _syncWakelock() {
    final shouldKeepAwake = _isIgnited && !_isAppPaused;
    unawaited(_wakelockService?.setEnabled(shouldKeepAwake));
  }

  void _bindSensors() {
    _tiltSub = _sensorService.tiltStream.listen((newTilt) {
      _tilt = newTilt;
      if (_isIgnited && !_isAppPaused) {
        final double windTurb =
            (_sensorService.currentJerk / 8.0).clamp(0.0, 1.0);
        final double target = math.max(windTurb, _breathTurbulence);
        _turbulence = _turbulence * 0.7 + target * 0.3;
      }
      notifyListeners();
    });
    _flickSub = _sensorService.lidFlickStream.listen((flickOpen) {
      handleLidFlick(flickOpen);
    });
    _inversionSub = _sensorService.inversionStream.listen((_) {
      handleInversionBlowout();
    });
  }

  void toggleIgnition() {
    if (!_isLidOpen) setLidOpen(true);
    _hapticService.igniteFeedback();
    _resetTilt();
    _isIgnited = !_isIgnited;
    if (_isIgnited) {
      if (_isMicBlowoutEnabled) {
        _breathService?.startListening();
      }
      // ponytail: Single atomic playback call differentiates Classic, Flip-Top, Utility, and Candle acoustics.
      _audioService?.playIgniteForBodyType(_activeSkin.bodyType);
    } else {
      _turbulence = 0.0;
      _breathTurbulence = 0.0;
      _breathService?.stopListening();
      _audioService?.playFlameExtinguish();
    }
    _syncWakelock();
    notifyListeners();
  }

  void extinguishFlame() {
    if (!_isIgnited) return;
    _isIgnited = false;
    _turbulence = 0.0;
    _breathTurbulence = 0.0;
    _hapticService.heavyImpact();
    _audioService?.playFlameExtinguish();
    _resetTilt();
    _breathService?.stopListening();
    _syncWakelock();
    notifyListeners();
  }

  void setManualTilt(double x, double y) {
    if (!_isIgnited) return;
    _sensorService.setManualTilt(x, y);
    _tilt = _sensorService.currentTilt;
    notifyListeners();
  }

  void releaseManualTilt() {
    _sensorService.releaseManualOverride();
  }

  void handleLidFlick(bool flickOpen) {
    if (_isAppPaused) return;
    if (_activeSkin.bodyType != LighterBodyType.flipTop) return;
    if (flickOpen && !_isLidOpen) {
      setLidOpen(true);
      _hapticService.lightImpact();
    } else if (!flickOpen && _isLidOpen) {
      setLidOpen(false);
      _hapticService.heavyImpact();
      _resetTilt();
    }
  }

  void handleInversionBlowout() {
    if (_isAppPaused) return;
    extinguishFlame();
  }

  void handleFlingVelocity(double vx) {
    if (_activeSkin.bodyType != LighterBodyType.flipTop) return;
    if (vx >= 900.0 && _isLidOpen) {
      setLidOpen(false);
      _hapticService.heavyImpact();
      _resetTilt();
    } else if (vx <= -900.0 && !_isLidOpen) {
      setLidOpen(true);
      _hapticService.lightImpact();
    }
  }

  void _resetTilt() {
    _sensorService.resetTilt();
    _tilt = Offset.zero;
  }

  void toggleZoom() {
    _userModifiedFields.add('zoom');
    _zoom = _zoom == LighterZoom.full ? LighterZoom.closeUp : LighterZoom.full;
    _hapticService.lightClick();
    _preferencesRepository?.saveZoom(_zoom.name);
    notifyListeners();
  }

  void setZoom(LighterZoom zoom) {
    _userModifiedFields.add('zoom');
    if (_zoom == zoom) return;
    _zoom = zoom;
    _preferencesRepository?.saveZoom(_zoom.name);
    notifyListeners();
  }

  void toggleSound() {
    _userModifiedFields.add('sound');
    if (_audioService != null) {
      _audioService.isMuted = !_audioService.isMuted;
      _preferencesRepository?.saveSoundEnabled(!_audioService.isMuted);
    } else {
      _fallbackSoundEnabled = !_fallbackSoundEnabled;
      _preferencesRepository?.saveSoundEnabled(_fallbackSoundEnabled);
    }
    notifyListeners();
  }

  void toggleLid() {
    if (_activeSkin.bodyType != LighterBodyType.flipTop) return;
    setLidOpen(!_isLidOpen);
  }

  void setLidOpen(bool open) {
    if (_activeSkin.bodyType != LighterBodyType.flipTop) return;
    if (_isLidOpen == open) return;
    _isLidOpen = open;
    if (open) {
      _audioService?.playFlipTopOpen();
    } else {
      _audioService?.playFlipTopClose();
      if (_isIgnited) {
        _isIgnited = false;
        _turbulence = 0.0;
        _breathTurbulence = 0.0;
        _breathService?.stopListening();
        _audioService?.playFlameExtinguish();
        _syncWakelock();
      }
    }
    notifyListeners();
  }

  void selectSkin(LighterSkin skin) {
    _userModifiedFields.add('skin');
    final oldDefaultId = _activeSkin.defaultProfileId;
    _activeSkin = skin;
    _isLidOpen = true;
    if (_activeProfile.id == oldDefaultId) {
      _activeProfile =
          _profileRepository.getProfileForId(skin.defaultProfileId);
    }
    _preferencesRepository?.saveSkinId(skin.id);
    notifyListeners();
  }

  void selectProfile(FlameProfile profile) {
    _userModifiedFields.add('profile');
    _activeProfile = profile;
    if (!_userModifiedFields.contains('intensity')) {
      _flickerIntensity = profile.defaultIntensity;
    }
    _preferencesRepository?.saveProfileId(profile.id);
    notifyListeners();
  }

  void setFlickerIntensity(double intensity) {
    _userModifiedFields.add('intensity');
    _flickerIntensity = intensity.clamp(0.2, 2.0);
    _preferencesRepository?.saveFlickerIntensity(_flickerIntensity);
    notifyListeners();
  }

  Future<void> loadPreferences() async {
    final saved = await _colorHistoryRepository.getSavedCustomColor();
    final recents = await _colorHistoryRepository.getRecentColors();
    final prefsRepo = _preferencesRepository;

    String? savedSkinId;
    String? savedProfileId;
    String? savedZoom;
    bool? savedCamera;
    bool? savedSound;
    bool? savedMicBlowout;
    double? savedFlickerIntensity;

    if (prefsRepo != null) {
      if (!_hasExplicitInitialSkin) {
        savedSkinId = await prefsRepo.getSavedSkinId();
      }
      if (!_hasExplicitInitialProfile) {
        savedProfileId = await prefsRepo.getSavedProfileId();
      }
      savedZoom = await prefsRepo.getSavedZoom();
      savedCamera = await prefsRepo.getSavedCameraEnabled();
      savedSound = await prefsRepo.getSavedSoundEnabled();
      savedMicBlowout = await prefsRepo.getSavedMicBlowoutEnabled();
      savedFlickerIntensity = await prefsRepo.getSavedFlickerIntensity();
    }

    if (!_userModifiedFields.contains('profile')) {
      if (saved != null) _customFlameColor = saved;
      _recentFlameColors = recents;
    }

    if (prefsRepo != null) {
      if (!_hasExplicitInitialSkin &&
          !_userModifiedFields.contains('skin') &&
          savedSkinId != null) {
        final skin = _skinRepository.findSkinByIdOrName(savedSkinId);
        if (skin != null) {
          _activeSkin = skin;
          if (!_hasExplicitInitialProfile &&
              !_userModifiedFields.contains('profile')) {
            _activeProfile =
                _profileRepository.getProfileForId(skin.defaultProfileId);
          }
        }
      }

      if (!_hasExplicitInitialProfile &&
          !_userModifiedFields.contains('profile') &&
          savedProfileId != null) {
        if (savedProfileId == 'flame_custom') {
          _activeProfile = FlameProfile.fromCustomColor(_customFlameColor);
        } else {
          final profile =
              _profileRepository.findProfileByIdOrName(savedProfileId);
          if (profile != null) {
            _activeProfile = profile;
          }
        }
      }

      if (!_userModifiedFields.contains('zoom') && savedZoom != null) {
        for (final z in LighterZoom.values) {
          if (z.name == savedZoom) {
            _zoom = z;
            break;
          }
        }
      }

      if (!_userModifiedFields.contains('sound') && savedSound != null) {
        if (_audioService != null) {
          _audioService.isMuted = !savedSound;
        }
        _fallbackSoundEnabled = savedSound;
      }

      if (!_userModifiedFields.contains('mic') &&
          savedMicBlowout != null &&
          savedMicBlowout != _isMicBlowoutEnabled) {
        _isMicBlowoutEnabled = savedMicBlowout;
      }

      if (!_userModifiedFields.contains('camera') &&
          savedCamera != null &&
          !savedCamera) {
        _isCameraBackgroundEnabled = false;
      }

      if (!_userModifiedFields.contains('intensity') &&
          savedFlickerIntensity != null) {
        _flickerIntensity = savedFlickerIntensity.clamp(0.2, 2.0);
      }
    }

    notifyListeners();

    if (prefsRepo != null) {
      if (savedCamera == true &&
          !_userModifiedFields.contains('camera') &&
          !_isCameraBackgroundEnabled) {
        await _cameraService.initialize();
        if (!_userModifiedFields.contains('camera')) {
          _isCameraBackgroundEnabled = true;
          notifyListeners();
        }
      }

      if (_isMicBlowoutEnabled &&
          _isIgnited &&
          !_userModifiedFields.contains('mic') &&
          _breathService != null) {
        final started = await _breathService.startListening();
        if (!started && !_userModifiedFields.contains('mic')) {
          _isMicBlowoutEnabled = false;
          await prefsRepo.saveMicBlowoutEnabled(false);
          notifyListeners();
        }
      }
    }
  }

  Future<void> updateCustomColor(Color color) async {
    _userModifiedFields.add('profile');
    _customFlameColor = color;
    _activeProfile = FlameProfile.fromCustomColor(color);
    notifyListeners();
    await _colorHistoryRepository.saveColorSelection(color);
    _recentFlameColors = await _colorHistoryRepository.getRecentColors();
    unawaited(_preferencesRepository?.saveProfileId('flame_custom'));
    notifyListeners();
  }

  void selectCustomProfile() {
    _userModifiedFields.add('profile');
    _activeProfile = FlameProfile.fromCustomColor(_customFlameColor);
    _preferencesRepository?.saveProfileId('flame_custom');
    notifyListeners();
  }

  Future<void> toggleCameraBackground() async {
    _userModifiedFields.add('camera');
    _isCameraBackgroundEnabled = !_isCameraBackgroundEnabled;
    unawaited(
        _preferencesRepository?.saveCameraEnabled(_isCameraBackgroundEnabled));
    notifyListeners();
    if (_isCameraBackgroundEnabled) {
      await _cameraService.initialize();
    } else {
      await _cameraService.stop();
    }
  }

  Future<bool> toggleMicBlowout(bool enabled) async {
    _userModifiedFields.add('mic');
    if (enabled) {
      final status = await _requestMicrophonePermission();
      if (!status.isGranted && !status.isLimited) {
        _isMicBlowoutEnabled = false;
        notifyListeners();
        return false;
      }
      _isMicBlowoutEnabled = true;
      unawaited(_preferencesRepository?.saveMicBlowoutEnabled(true));
      if (_isIgnited) {
        await _breathService?.startListening();
      }
      notifyListeners();
      return true;
    } else {
      _isMicBlowoutEnabled = false;
      unawaited(_preferencesRepository?.saveMicBlowoutEnabled(false));
      await _breathService?.stopListening();
      notifyListeners();
      return false;
    }
  }

  Future<void> retryCamera() async {
    _userModifiedFields.add('camera');
    if (!_isCameraBackgroundEnabled) {
      _isCameraBackgroundEnabled = true;
      unawaited(_preferencesRepository?.saveCameraEnabled(true));
      notifyListeners();
    }
    await _cameraService.initialize();
  }

  Future<bool> openCameraSettings() => _cameraService.openAppSettings();

  void handleAppLifecycle(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _isAppPaused = true;
      _sensorService.pause();
      if (_isCameraBackgroundEnabled) {
        if (state != AppLifecycleState.inactive ||
            _cameraService.status != CameraServiceStatus.initializing) {
          unawaited(_cameraService.stop());
        }
      }
      if ((_breathService?.isListening ?? false) ||
          (_isMicBlowoutEnabled && _isIgnited)) {
        unawaited(_breathService?.stopListening());
      }
      _syncWakelock();
    } else if (state == AppLifecycleState.resumed) {
      _isAppPaused = false;
      _sensorService.resume();
      if (_isCameraBackgroundEnabled &&
          _cameraService.status == CameraServiceStatus.disabled) {
        unawaited(_cameraService.initialize());
      }
      if (_isMicBlowoutEnabled && _isIgnited) {
        unawaited(_breathService?.startListening());
      }
      _syncWakelock();
    }
  }

  @override
  void dispose() {
    unawaited(_wakelockService?.setEnabled(false));
    _blowoutSub?.cancel();
    _turbulenceSub?.cancel();
    _cameraStatusSub?.cancel();
    if (_ownsCameraService) {
      _cameraService.dispose();
    }
    _tiltSub?.cancel();
    _flickSub?.cancel();
    _inversionSub?.cancel();
    if (_ownsSensorService) {
      _sensorService.dispose();
    }
    super.dispose();
  }
}
