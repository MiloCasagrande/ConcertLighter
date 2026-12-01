// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/data/services/sensor_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SensorFilter Math Tests', () {
    late SensorFilter filter;

    setUp(() {
      filter = SensorFilter(smoothingFactor: 0.2);
    });

    test('converts gravity to hot-air buoyancy (opposite direction)', () {
      // Tilting device left: gravity pulls in negative X direction (-9.8 m/s^2)
      // Buoyancy pushes hot gas in positive X direction (+1.0)
      final rawTilt = filter.computeRawTilt(ax: -9.8, ay: 0.0);
      expect(rawTilt.dx, closeTo(1.0, 0.01));
      expect(rawTilt.dy, closeTo(0.0, 0.01));
    });

    test('clamps tilt within [-1.0, 1.0]', () {
      final rawTilt = filter.computeRawTilt(ax: 25.0, ay: -30.0);
      expect(rawTilt.dx, -1.0);
      expect(rawTilt.dy, -1.0);
    });

    test('upright device gives buoyancy towards top (dx = 0, dy = 1.0)', () {
      final rawTilt = filter.computeRawTilt(ax: 0.0, ay: 9.8);
      expect(rawTilt.dx, closeTo(0.0, 0.01));
      expect(rawTilt.dy, closeTo(1.0, 0.01));
    });

    test('upside down device gives buoyancy towards bottom (dx = 0, dy = -1.0)', () {
      final rawTilt = filter.computeRawTilt(ax: 0.0, ay: -9.8);
      expect(rawTilt.dx, closeTo(0.0, 0.01));
      expect(rawTilt.dy, closeTo(-1.0, 0.01));
    });

    test('isInverted is true when dy < -0.3 and false when upright', () {
      filter.setManualTilt(0.0, 1.0);
      expect(filter.isInverted, isFalse);

      filter.setManualTilt(0.0, -0.2);
      expect(filter.isInverted, isFalse);

      filter.setManualTilt(0.0, -0.31);
      expect(filter.isInverted, isTrue);

      filter.setManualTilt(0.0, -1.0);
      expect(filter.isInverted, isTrue);
    });

    test('inversion extinguish fires after being inverted for >= 500ms and once per episode', () {
      final startTime = DateTime(2026, 1, 1, 12, 0, 0);

      // Initially upright
      filter.update(ax: 0.0, ay: 9.8, timestamp: startTime);
      expect(filter.isInverted, isFalse);
      expect(filter.lastInversionExtinguish, isNull);

      // Turn upside down at t = 100ms: smoothing factor 0.2 means it takes a few updates to reach dy < -0.3
      // With raw dy = -1.0, step 1: 0 + 0.2*(0.2 - 0) wait: initial was dy = 0.2.
      // Let's perform updates with upside down acceleration:
      DateTime currentTime = startTime.add(const Duration(milliseconds: 100));
      for (int i = 0; i < 5; i++) {
        filter.update(ax: 0.0, ay: -9.8, timestamp: currentTime);
      }
      expect(filter.isInverted, isTrue);
      expect(filter.lastInversionExtinguish, isNull);

      // Advance by 300ms (total inverted time ~ 300ms < 500ms)
      currentTime = currentTime.add(const Duration(milliseconds: 300));
      filter.update(ax: 0.0, ay: -9.8, timestamp: currentTime);
      expect(filter.lastInversionExtinguish, isNull);

      // Advance by another 250ms (total inverted time >= 500ms)
      currentTime = currentTime.add(const Duration(milliseconds: 250));
      filter.update(ax: 0.0, ay: -9.8, timestamp: currentTime);
      expect(filter.lastInversionExtinguish, isTrue);

      // Next update while still inverted: should NOT fire again in same episode
      currentTime = currentTime.add(const Duration(milliseconds: 100));
      filter.update(ax: 0.0, ay: -9.8, timestamp: currentTime);
      expect(filter.lastInversionExtinguish, isNull);

      // Return upright
      currentTime = currentTime.add(const Duration(milliseconds: 100));
      for (int i = 0; i < 15; i++) {
        filter.update(ax: 0.0, ay: 9.8, timestamp: currentTime);
      }
      expect(filter.isInverted, isFalse);
      expect(filter.lastInversionExtinguish, isNull);

      // Turn upside down again -> new episode
      currentTime = currentTime.add(const Duration(milliseconds: 100));
      for (int i = 0; i < 10; i++) {
        filter.update(ax: 0.0, ay: -9.8, timestamp: currentTime);
      }
      expect(filter.isInverted, isTrue);
      expect(filter.lastInversionExtinguish, isNull);

      currentTime = currentTime.add(const Duration(milliseconds: 550));
      filter.update(ax: 0.0, ay: -9.8, timestamp: currentTime);
      expect(filter.lastInversionExtinguish, isTrue);
    });

    test('SensorService exposes inversionStream and triggerInversionBlowout', () async {
      final service = SensorService(filter: filter, autoStart: false);
      int inversionEventCount = 0;
      final sub = service.inversionStream.listen((_) {
        inversionEventCount++;
      });

      service.triggerInversionBlowout();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(inversionEventCount, 1);

      await sub.cancel();
      service.dispose();
    });

    test('exponential smoothing smoothly approaches target', () {
      filter.update(ax: -9.8, ay: 0.0); // Step 1 towards dx = 1.0
      expect(filter.currentTilt.dx, closeTo(0.2, 0.01));

      // After multiple updates, it converges
      for (int i = 0; i < 20; i++) {
        filter.update(ax: -9.8, ay: 0.0);
      }
      expect(filter.currentTilt.dx, closeTo(1.0, 0.01));
    });

    test('manual tilt overrides sensor input for simulator', () {
      filter.setManualTilt(0.75, -0.5);
      expect(filter.currentTilt.dx, closeTo(0.75, 0.01));
      expect(filter.currentTilt.dy, closeTo(-0.5, 0.01));
    });

    test('reset clears current tilt and internal state', () {
      filter.setManualTilt(0.75, -0.5);
      expect(filter.currentTilt, isNot(Offset.zero));
      filter.reset();
      expect(filter.currentTilt, Offset.zero);
    });

    test('SensorService resetTilt emits Offset.zero and clears override',
        () async {
      final service = SensorService(filter: filter, autoStart: false);
      service.setManualTilt(0.8, -0.2);
      expect(filter.currentTilt.dx, closeTo(0.8, 0.01));

      Offset? emittedTilt;
      final sub = service.tiltStream.listen((tilt) {
        emittedTilt = tilt;
      });

      service.resetTilt();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(emittedTilt, Offset.zero);
      expect(filter.currentTilt, Offset.zero);

      await sub.cancel();
      service.dispose();
    });
    test('SensorFilter detects sharp lateral acceleration for flick open/close',
        () {
      filter.update(ax: 0.0, ay: 0.0);
      expect(filter.lastFlickOpen, isNull);

      // Snap right (close)
      filter.update(ax: 15.0, ay: 0.0);
      expect(filter.lastFlickOpen, isFalse);

      // Settle
      filter.update(ax: 15.0, ay: 0.0);
      expect(filter.lastFlickOpen, isNull);

      // Snap left (open)
      filter.update(ax: 0.0, ay: 0.0);
      expect(filter.lastFlickOpen, isTrue);
    });

    test('computeRawTilt safely falls back to Offset.zero on NaN or infinite values', () {
      expect(filter.computeRawTilt(ax: double.nan, ay: 0.0), Offset.zero);
      expect(filter.computeRawTilt(ax: 0.0, ay: double.nan), Offset.zero);
      expect(filter.computeRawTilt(ax: double.infinity, ay: 0.0), Offset.zero);
      expect(filter.computeRawTilt(ax: 0.0, ay: -double.infinity), Offset.zero);
      expect(filter.computeRawTilt(ax: double.nan, ay: double.infinity), Offset.zero);
    });

    test('update ignores NaN or infinite accelerometer events and preserves previous valid tilt', () {
      filter.setManualTilt(0.5, 0.5);
      final initialTilt = filter.currentTilt;

      filter.update(ax: double.nan, ay: 9.8);
      expect(filter.currentTilt, initialTilt);

      filter.update(ax: 0.0, ay: double.infinity);
      expect(filter.currentTilt, initialTilt);

      filter.update(ax: -double.infinity, ay: 0.0);
      expect(filter.currentTilt, initialTilt);

      filter.update(ax: double.nan, ay: double.nan);
      expect(filter.currentTilt, initialTilt);
      expect(filter.currentTilt.dx.isNaN, isFalse);
      expect(filter.currentTilt.dy.isNaN, isFalse);
    });

    test('setManualTilt safely ignores or sanitizes NaN and infinite inputs', () {
      filter.setManualTilt(0.5, 0.5);
      final initialTilt = filter.currentTilt;

      filter.setManualTilt(double.nan, 0.2);
      expect(filter.currentTilt, initialTilt);

      filter.setManualTilt(0.2, double.nan);
      expect(filter.currentTilt, initialTilt);

      filter.setManualTilt(double.infinity, 0.2);
      expect(filter.currentTilt, initialTilt);

      filter.setManualTilt(0.2, -double.infinity);
      expect(filter.currentTilt, initialTilt);

      filter.setManualTilt(double.nan, double.infinity);
      expect(filter.currentTilt, initialTilt);
      expect(filter.currentTilt.dx.isNaN, isFalse);
      expect(filter.currentTilt.dy.isNaN, isFalse);
    });
  });
}
