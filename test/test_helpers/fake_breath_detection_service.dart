// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:concert_lighter/data/services/breath_detection_service.dart';

class FakeBreathDetectionService implements BreathDetectionService {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  final StreamController<double> _turbulenceController =
      StreamController<double>.broadcast();
  bool _isListening = false;
  int startListeningCallCount = 0;
  int stopListeningCallCount = 0;
  bool startListeningResult = true;

  @override
  Stream<bool> get blowoutStream => _controller.stream;

  @override
  Stream<double> get turbulenceStream => _turbulenceController.stream;

  @override
  bool get isListening => _isListening;

  @override
  Future<bool> startListening() async {
    startListeningCallCount++;
    if (startListeningResult) {
      _isListening = true;
    }
    return startListeningResult;
  }

  @override
  Future<void> stopListening() async {
    stopListeningCallCount++;
    _isListening = false;
    _turbulenceController.add(0.0);
  }

  void emitBlowout() {
    _controller.add(true);
  }

  void emitTurbulence(double value) {
    _turbulenceController.add(value);
  }

  @override
  void dispose() {
    _controller.close();
    _turbulenceController.close();
  }
}
