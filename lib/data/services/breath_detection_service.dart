// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

abstract class BreathDetectionService {
  Stream<bool> get blowoutStream;
  Stream<double> get turbulenceStream;
  bool get isListening;
  Future<bool> startListening();
  Future<void> stopListening();
  void dispose();
}

class FlutterBreathDetectionService implements BreathDetectionService {
  static const double _turbulenceFloorDb = -30.0;
  static const double _sustainedThresholdDb = -16.0;

  final AudioRecorder _recorder;
  final bool _ownsRecorder;
  final StreamController<bool> _blowoutController =
      StreamController<bool>.broadcast();
  final StreamController<double> _turbulenceController =
      StreamController<double>.broadcast();

  StreamSubscription<Amplitude>? _amplitudeSub;
  StreamSubscription<List<int>>? _audioStreamSub;

  Future<bool>? _startingFuture;
  int _listenGeneration = 0;
  bool _shouldListen = false;
  bool _isListening = false;
  int _consecutiveHighTicks = 0;
  DateTime? _lastBlowoutTime;

  FlutterBreathDetectionService({
    AudioRecorder? recorder,
  })  : _recorder = recorder ?? AudioRecorder(),
        _ownsRecorder = recorder == null;

  @override
  Stream<bool> get blowoutStream => _blowoutController.stream;

  @override
  Stream<double> get turbulenceStream => _turbulenceController.stream;

  @override
  bool get isListening => _isListening;

  @override
  Future<bool> startListening() {
    if (_isListening) return Future<bool>.value(true);
    if (_startingFuture != null) return _startingFuture!;

    final int gen = ++_listenGeneration;
    _shouldListen = true;
    final future = _doStartListening(gen);
    _startingFuture = future;
    future.whenComplete(() {
      if (identical(_startingFuture, future)) {
        _startingFuture = null;
      }
    });
    return future;
  }

  Future<bool> _doStartListening(int gen) async {
    try {
      final hasPerm = await _recorder.hasPermission(request: false);
      if (!hasPerm || !_shouldListen || gen != _listenGeneration) {
        return false;
      }

      // ponytail: In-memory PCM16 stream discards raw buffer to preserve zero disk writes.
      final audioStream = await _recorder.startStream(
        const RecordConfig(encoder: AudioEncoder.pcm16bits),
      );
      if (!_shouldListen || gen != _listenGeneration) {
        final sub = audioStream.listen((_) {});
        await sub.cancel();
        try {
          await _recorder.stop();
        } catch (_) {}
        return false;
      }

      await _audioStreamSub?.cancel();
      await _amplitudeSub?.cancel();

      _audioStreamSub = audioStream.listen((_) {});
      _isListening = true;
      _consecutiveHighTicks = 0;
      _amplitudeSub = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 60))
          .listen(processAmplitude);

      return true;
    } catch (e) {
      _isListening = false;
      return false;
    }
  }

  @override
  Future<void> stopListening() async {
    final wasActive = _isListening || _startingFuture != null;
    _shouldListen = false;
    _listenGeneration++;
    if (!_turbulenceController.isClosed) {
      _turbulenceController.add(0.0);
    }
    if (!wasActive) return;

    _isListening = false;
    _consecutiveHighTicks = 0;

    await _amplitudeSub?.cancel();
    _amplitudeSub = null;
    await _audioStreamSub?.cancel();
    _audioStreamSub = null;

    try {
      await _recorder.stop();
    } catch (_) {}
  }

  @visibleForTesting
  void processAmplitude(Amplitude amp) {
    final currentDb = amp.current;
    final maxDb = amp.max;

    // Breath puff turbulence heuristic:
    // Emits normalized 0.0..1.0 between -30 dBFS floor and -16 dBFS sustained threshold.
    final double db = currentDb;
    final double turb = ((db - _turbulenceFloorDb) /
            (_sustainedThresholdDb - _turbulenceFloorDb))
        .clamp(0.0, 1.0);
    if (!_turbulenceController.isClosed) {
      _turbulenceController.add(turb);
    }

    // Amplitude > -16.0 dBFS sustained for 2 ticks or single burst > -10.0 dBFS.
    final isHighBurst = currentDb > -10.0 || maxDb > -10.0;
    final isSustainedHigh = currentDb > _sustainedThresholdDb;

    if (isSustainedHigh) {
      _consecutiveHighTicks++;
    } else {
      _consecutiveHighTicks = 0;
    }

    if (isHighBurst || _consecutiveHighTicks >= 2) {
      _consecutiveHighTicks = 0;
      final now = DateTime.now();
      if (_lastBlowoutTime == null ||
          now.difference(_lastBlowoutTime!) > const Duration(seconds: 1)) {
        _lastBlowoutTime = now;
        if (!_blowoutController.isClosed) {
          _blowoutController.add(true);
        }
      }
    }
  }

  @override
  void dispose() {
    unawaited(stopListening());
    _blowoutController.close();
    _turbulenceController.close();
    if (_ownsRecorder) {
      _recorder.dispose();
    }
  }
}
