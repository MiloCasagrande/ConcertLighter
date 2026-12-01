// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:ui';

import 'package:concert_lighter/data/repositories/color_history_repository.dart';
import 'package:concert_lighter/data/services/haptic_service.dart';
import 'package:concert_lighter/data/services/sensor_service.dart';
import 'package:concert_lighter/data/services/wakelock_service.dart';

class FakeColorHistoryRepository implements ColorHistoryRepository {
  Color? savedColor;
  List<Color> recentColors = [];

  @override
  Future<Color?> getSavedCustomColor() async => savedColor;

  @override
  Future<List<Color>> getRecentColors() async => List.of(recentColors);

  @override
  Future<void> saveColorSelection(Color newColor) async {
    if (savedColor != null && savedColor!.toARGB32() != newColor.toARGB32()) {
      recentColors.removeWhere((c) => c.toARGB32() == savedColor!.toARGB32());
      recentColors.insert(0, savedColor!);
      if (recentColors.length > 3) {
        recentColors.removeRange(3, recentColors.length);
      }
    }
    savedColor = newColor;
  }
}

class FakeSensorService extends SensorService {
  final StreamController<Offset> _testTiltController =
      StreamController<Offset>.broadcast();
  final StreamController<bool> _testFlickController =
      StreamController<bool>.broadcast();
  final StreamController<void> _testInversionController =
      StreamController<void>.broadcast();
  int pauseCount = 0;
  int resumeCount = 0;

  FakeSensorService() : super(autoStart: false);

  @override
  Stream<Offset> get tiltStream => _testTiltController.stream;

  @override
  Stream<bool> get lidFlickStream => _testFlickController.stream;

  @override
  Stream<void> get inversionStream => _testInversionController.stream;

  @override
  void pause() {
    pauseCount++;
    super.pause();
  }

  @override
  void resume() {
    resumeCount++;
    super.resume();
  }

  void emitTilt(Offset tilt) => _testTiltController.add(tilt);
  void emitFlick(bool open) => _testFlickController.add(open);
  void emitInversion() => _testInversionController.add(null);

  @override
  void dispose() {
    _testTiltController.close();
    _testFlickController.close();
    _testInversionController.close();
    super.dispose();
  }
}

class FakeHapticService extends HapticService {
  int igniteCount = 0;
  int lightImpactCount = 0;
  int heavyImpactCount = 0;
  int lightClickCount = 0;

  @override
  void igniteFeedback() => igniteCount++;

  @override
  void lightImpact() => lightImpactCount++;

  @override
  void heavyImpact() => heavyImpactCount++;

  @override
  void lightClick() => lightClickCount++;
}

class FakeWakelockService implements WakelockService {
  bool isEnabled = false;
  int enableCount = 0;
  int disableCount = 0;
  final List<bool> history = [];

  @override
  Future<void> setEnabled(bool enabled) async {
    isEnabled = enabled;
    history.add(enabled);
    if (enabled) {
      enableCount++;
    } else {
      disableCount++;
    }
  }
}
