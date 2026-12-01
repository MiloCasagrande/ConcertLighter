// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';

class SensorFilter {
  final double smoothingFactor;
  Offset _currentTilt = Offset.zero;
  Offset? _previousAccel;
  double _jerk = 0.0;

  // In SensorFilter:
  // If horizontal impulse (dax / dt) exceeds snap threshold:
  // Negative impulse (flick left): open lid
  // Positive impulse (flick right): close lid

  SensorFilter({this.smoothingFactor = 0.15});

  Offset get currentTilt => _currentTilt;
  double get jerk => _jerk;

  bool? _lastFlickOpen;
  bool? get lastFlickOpen => _lastFlickOpen;

  Offset computeRawTilt({required double ax, required double ay}) {
    if (!ax.isFinite || !ay.isFinite) return Offset.zero;

    // Buoyancy vector points opposite to gravity.
    // Upright phone (ay ≈ 9.8): buoyancy points toward screen top (dy = +1.0)
    // Upside down phone (ay ≈ -9.8): buoyancy points toward screen bottom (dy = -1.0)
    // Leaning left (ax ≈ -9.8): buoyancy leans right (dx = +1.0)
    // Leaning right (ax ≈ 9.8): buoyancy leans left (dx = -1.0)
    final double normX = -(ax / 9.8).clamp(-1.0, 1.0);
    final double normY = (ay / 9.8).clamp(-1.0, 1.0);
    return Offset(normX, normY);
  }

  bool get isInverted => _currentTilt.dy < -0.3;

  DateTime? _inversionStartTime;
  bool _inversionFired = false;
  bool? _lastInversionExtinguish;
  bool? get lastInversionExtinguish => _lastInversionExtinguish;

  void update({required double ax, required double ay, DateTime? timestamp}) {
    // ponytail: early return on non-finite readings to avoid poisoning filter state with NaN
    if (!ax.isFinite || !ay.isFinite) return;

    final raw = computeRawTilt(ax: ax, ay: ay);

    // Calculate jerk (change in acceleration magnitude) for swing wind simulation
    final currentAccel = Offset(ax, ay);
    final previous = _previousAccel ?? currentAccel;
    _jerk = (currentAccel - previous).distance;

    // Check horizontal impulse for flick detection
    final dax = currentAccel.dx - previous.dx;
    if (dax < -12.0) {
      _lastFlickOpen = true;
    } else if (dax > 12.0) {
      _lastFlickOpen = false;
    } else {
      _lastFlickOpen = null;
    }

    _previousAccel = currentAccel;

    // Exponential low-pass filter: s_t = s_{t-1} + alpha * (x_t - s_{t-1})
    _currentTilt = Offset(
      _currentTilt.dx + (raw.dx - _currentTilt.dx) * smoothingFactor,
      _currentTilt.dy + (raw.dy - _currentTilt.dy) * smoothingFactor,
    );

    // Check inversion extinguish condition (inverted continuously for >= 500ms)
    final now = timestamp ?? DateTime.now();
    _lastInversionExtinguish = null;
    if (isInverted) {
      _inversionStartTime ??= now;
      if (!_inversionFired &&
          now.difference(_inversionStartTime!).inMilliseconds >= 500) {
        _lastInversionExtinguish = true;
        _inversionFired = true;
      }
    } else {
      _inversionStartTime = null;
      _inversionFired = false;
    }
  }

  void setManualTilt(double x, double y) {
    if (!x.isFinite || !y.isFinite) return;
    _currentTilt = Offset(x.clamp(-1.0, 1.0), y.clamp(-1.0, 1.0));
  }

  void reset() {
    _currentTilt = Offset.zero;
    _previousAccel = null;
    _jerk = 0.0;
    _inversionStartTime = null;
    _inversionFired = false;
    _lastInversionExtinguish = null;
  }
}

class SensorService {
  final SensorFilter _filter;
  final StreamController<Offset> _tiltController =
      StreamController<Offset>.broadcast();
  final StreamController<bool> _lidFlickController =
      StreamController<bool>.broadcast();
  final StreamController<void> _inversionController =
      StreamController<void>.broadcast();
  StreamSubscription<AccelerometerEvent>? _subscription;
  bool _manualOverride = false;
  Offset _lastEmittedTilt = Offset.zero;

  SensorService({SensorFilter? filter, bool autoStart = true})
      : _filter = filter ?? SensorFilter() {
    if (autoStart) {
      _initSensorStream();
    }
  }

  Stream<Offset> get tiltStream => _tiltController.stream;
  Stream<bool> get lidFlickStream => _lidFlickController.stream;
  Stream<void> get inversionStream => _inversionController.stream;
  Offset get currentTilt => _filter.currentTilt;
  double get currentJerk => _filter.jerk;

  void triggerInversionBlowout() => _inversionController.add(null);

  void _initSensorStream() {
    try {
      _subscription = accelerometerEventStream().listen(
        (AccelerometerEvent event) {
          if (!_manualOverride) {
            if (!event.x.isFinite || !event.y.isFinite) return;
            _filter.update(ax: event.x, ay: event.y);
            if ((_filter.currentTilt - _lastEmittedTilt).distanceSquared >
                1e-6) {
              _lastEmittedTilt = _filter.currentTilt;
              _tiltController.add(_filter.currentTilt);
            }
            if (_filter.lastFlickOpen != null) {
              _lidFlickController.add(_filter.lastFlickOpen!);
            }
            if (_filter.lastInversionExtinguish == true) {
              _inversionController.add(null);
            }
          }
        },
        onError: (_) {
          // Hardware sensors not available (e.g. desktop/web simulator)
          // Silent fallback to manual/gesture tilt
        },
        cancelOnError: false,
      );
    } catch (_) {
      // Sensors not supported on this platform
    }
  }

  void setManualTilt(double x, double y) {
    _manualOverride = true;
    _filter.setManualTilt(x, y);
    _lastEmittedTilt = _filter.currentTilt;
    _tiltController.add(_filter.currentTilt);
  }

  void releaseManualOverride() {
    _manualOverride = false;
  }

  void resetTilt() {
    _manualOverride = false;
    _filter.reset();
    _lastEmittedTilt = _filter.currentTilt;
    _tiltController.add(Offset.zero);
  }

  void pause() {
    if (_subscription != null && !_subscription!.isPaused) {
      _subscription!.pause();
    }
    _filter.reset();
  }

  void resume() {
    if (_subscription != null && _subscription!.isPaused) {
      _subscription!.resume();
    }
  }

  void dispose() {
    _subscription?.cancel();
    _tiltController.close();
    _lidFlickController.close();
    _inversionController.close();
  }
}
