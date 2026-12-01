// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';
import 'package:concert_lighter/data/services/breath_detection_service.dart';

class _ControllableAudioRecorder extends Fake implements AudioRecorder {
  bool hasPermissionResult = true;
  bool? lastHasPermissionRequestArg;
  int hasPermissionCallCount = 0;
  int startStreamCallCount = 0;
  int stopCallCount = 0;
  bool isDisposed = false;

  Completer<Stream<Uint8List>>? startStreamCompleter;
  final StreamController<Uint8List> audioStreamController =
      StreamController<Uint8List>.broadcast();
  final StreamController<Amplitude> amplitudeController =
      StreamController<Amplitude>.broadcast();

  @override
  Future<bool> hasPermission({bool request = true}) async {
    hasPermissionCallCount++;
    lastHasPermissionRequestArg = request;
    return hasPermissionResult;
  }

  @override
  Future<Stream<Uint8List>> startStream(RecordConfig config) {
    startStreamCallCount++;
    if (startStreamCompleter != null) {
      return startStreamCompleter!.future;
    }
    return Future<Stream<Uint8List>>.value(audioStreamController.stream);
  }

  @override
  Stream<Amplitude> onAmplitudeChanged(Duration interval) {
    return amplitudeController.stream;
  }

  @override
  Future<String?> stop() async {
    stopCallCount++;
    return null;
  }

  @override
  Future<void> dispose() async {
    isDisposed = true;
    await audioStreamController.close();
    await amplitudeController.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.llfbandit.record/messages'),
      (MethodCall methodCall) async {
        switch (methodCall.method) {
          case 'create':
          case 'dispose':
          case 'stop':
            return null;
          case 'hasPermission':
            return true;
          case 'isRecording':
            return false;
          default:
            return null;
        }
      },
    );
  });

  group('FlutterBreathDetectionService Heuristic Tests', () {
    late FlutterBreathDetectionService service;

    setUp(() {
      service = FlutterBreathDetectionService();
    });

    tearDown(() {
      service.dispose();
    });

    test('emits blowout on single high burst amplitude (> -10 dBFS)', () async {
      final blowouts = <bool>[];
      final sub = service.blowoutStream.listen(blowouts.add);

      service.processAmplitude(Amplitude(current: -9.5, max: -8.0));

      await Future<void>.delayed(Duration.zero);
      expect(blowouts, [true]);

      await sub.cancel();
    });

    test('emits blowout when amplitude > -16 dBFS sustained for 2 ticks', () async {
      final blowouts = <bool>[];
      final sub = service.blowoutStream.listen(blowouts.add);

      // Tick 1: above -16 dBFS, below -10 dBFS
      service.processAmplitude(Amplitude(current: -14.0, max: -13.0));
      await Future<void>.delayed(Duration.zero);
      expect(blowouts, isEmpty);

      // Tick 2: above -16 dBFS sustained
      service.processAmplitude(Amplitude(current: -15.0, max: -14.0));
      await Future<void>.delayed(Duration.zero);
      expect(blowouts, [true]);

      await sub.cancel();
    });

    test('does not emit blowout for low ambient sound', () async {
      final blowouts = <bool>[];
      final sub = service.blowoutStream.listen(blowouts.add);

      service.processAmplitude(Amplitude(current: -30.0, max: -25.0));
      service.processAmplitude(Amplitude(current: -28.0, max: -24.0));
      service.processAmplitude(Amplitude(current: -35.0, max: -30.0));

      await Future<void>.delayed(Duration.zero);
      expect(blowouts, isEmpty);

      await sub.cancel();
    });

    test('emits normalized turbulence for gentle breath puffs without blowout', () async {
      final blowouts = <bool>[];
      final turbulence = <double>[];
      final blowoutSub = service.blowoutStream.listen(blowouts.add);
      final turbSub = service.turbulenceStream.listen(turbulence.add);

      // -23 dBFS is halfway between -30 dBFS and -16 dBFS -> 0.5
      service.processAmplitude(Amplitude(current: -23.0, max: -20.0));
      await Future<void>.delayed(Duration.zero);

      expect(blowouts, isEmpty);
      expect(turbulence, [closeTo(0.5, 0.001)]);

      await blowoutSub.cancel();
      await turbSub.cancel();
    });

    test('stopListening emits 0.0 on turbulenceStream', () async {
      final turbulence = <double>[];
      final turbSub = service.turbulenceStream.listen(turbulence.add);

      service.processAmplitude(Amplitude(current: -20.0, max: -18.0));
      await Future<void>.delayed(Duration.zero);
      expect(turbulence.isNotEmpty, isTrue);

      await service.stopListening();
      await Future<void>.delayed(Duration.zero);
      expect(turbulence.last, 0.0);

      await turbSub.cancel();
    });

    test('resets consecutive tick counter if tick drops below -16 dBFS', () async {
      final blowouts = <bool>[];
      final sub = service.blowoutStream.listen(blowouts.add);

      // Tick 1: high
      service.processAmplitude(Amplitude(current: -14.0, max: -13.0));
      await Future<void>.delayed(Duration.zero);
      expect(blowouts, isEmpty);

      // Tick 2: drops low
      service.processAmplitude(Amplitude(current: -25.0, max: -20.0));
      await Future<void>.delayed(Duration.zero);
      expect(blowouts, isEmpty);

      // Tick 3: high again (only 1 tick now, so shouldn't fire)
      service.processAmplitude(Amplitude(current: -14.0, max: -13.0));
      await Future<void>.delayed(Duration.zero);
      expect(blowouts, isEmpty);

      await sub.cancel();
    });

    test('debounces blowout events within 1 second', () async {
      final blowouts = <bool>[];
      final sub = service.blowoutStream.listen(blowouts.add);

      // First burst fires
      service.processAmplitude(Amplitude(current: -5.0, max: -4.0));
      await Future<void>.delayed(Duration.zero);
      expect(blowouts.length, 1);

      // Immediate second burst should be debounced
      service.processAmplitude(Amplitude(current: -5.0, max: -4.0));
      await Future<void>.delayed(Duration.zero);
      expect(blowouts.length, 1);

      await sub.cancel();
    });

    test('startListening returns false when permission is denied or throws', () async {
      // Mock permission denied
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (MethodCall methodCall) async {
          if (methodCall.method == 'hasPermission') return false;
          return null;
        },
      );

      final result = await service.startListening();
      expect(result, isFalse);
      expect(service.isListening, isFalse);

      // Restore mock
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (MethodCall methodCall) async {
          switch (methodCall.method) {
            case 'create':
            case 'dispose':
            case 'stop':
              return null;
            case 'hasPermission':
              return true;
            case 'isRecording':
              return false;
            default:
              return null;
          }
        },
      );
    });

    test('stopListening resets isListening state', () async {
      await service.stopListening();
      expect(service.isListening, isFalse);
    });

    test('startListening invokes hasPermission with request: false on method channel', () async {
      Map<Object?, Object?>? capturedArgs;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (MethodCall methodCall) async {
          if (methodCall.method == 'hasPermission') {
            capturedArgs = methodCall.arguments as Map<Object?, Object?>?;
            return false;
          }
          return null;
        },
      );

      final result = await service.startListening();
      expect(result, isFalse);
      expect(capturedArgs, isNotNull);
      expect(capturedArgs!['request'], isFalse);

      // Restore mock
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (MethodCall methodCall) async {
          switch (methodCall.method) {
            case 'create':
            case 'dispose':
            case 'stop':
              return null;
            case 'hasPermission':
              return true;
            case 'isRecording':
              return false;
            default:
              return null;
          }
        },
      );
    });

    test('calling stopListening while startListening is awaiting startStream cancels recording and stops recorder', () async {
      final fakeRecorder = _ControllableAudioRecorder();
      fakeRecorder.startStreamCompleter = Completer<Stream<Uint8List>>();
      final controlledService = FlutterBreathDetectionService(recorder: fakeRecorder);

      final startFuture = controlledService.startListening();
      await Future<void>.delayed(Duration.zero);

      expect(fakeRecorder.hasPermissionCallCount, 1);
      expect(fakeRecorder.lastHasPermissionRequestArg, isFalse);
      expect(fakeRecorder.startStreamCallCount, 1);
      expect(controlledService.isListening, isFalse);

      // Cancel while startStream is still in-flight
      await controlledService.stopListening();
      expect(controlledService.isListening, isFalse);

      // Now complete startStream
      fakeRecorder.startStreamCompleter!
          .complete(fakeRecorder.audioStreamController.stream);
      final started = await startFuture;

      expect(started, isFalse);
      expect(controlledService.isListening, isFalse);
      expect(fakeRecorder.stopCallCount, greaterThanOrEqualTo(1));

      controlledService.dispose();
      await fakeRecorder.dispose();
    });

    test('concurrent startListening calls coalesce into a single stream startup', () async {
      final fakeRecorder = _ControllableAudioRecorder();
      fakeRecorder.startStreamCompleter = Completer<Stream<Uint8List>>();
      final controlledService = FlutterBreathDetectionService(recorder: fakeRecorder);

      final future1 = controlledService.startListening();
      final future2 = controlledService.startListening();

      await Future<void>.delayed(Duration.zero);
      expect(fakeRecorder.hasPermissionCallCount, 1);
      expect(fakeRecorder.startStreamCallCount, 1);

      fakeRecorder.startStreamCompleter!
          .complete(fakeRecorder.audioStreamController.stream);

      final results = await Future.wait([future1, future2]);
      expect(results, [true, true]);
      expect(controlledService.isListening, isTrue);
      expect(fakeRecorder.startStreamCallCount, 1);

      await controlledService.stopListening();
      expect(controlledService.isListening, isFalse);
      controlledService.dispose();
      await fakeRecorder.dispose();
    });
  });
}
