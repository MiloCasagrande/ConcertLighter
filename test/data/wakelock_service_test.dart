// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';

import 'package:concert_lighter/data/services/wakelock_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FlutterWakelockService', () {
    test('delegates enable and disable calls and coalesces duplicates',
        () async {
      final calls = <bool>[];
      final service = FlutterWakelockService(
        toggler: (enable) async => calls.add(enable),
      );

      await service.setEnabled(true);
      await service.setEnabled(true);
      await service.setEnabled(false);
      await service.setEnabled(false);
      await service.setEnabled(true);

      expect(calls, [true, false, true]);
    });

    test('retries same target after a transient platform error', () async {
      var attempts = 0;
      final service = FlutterWakelockService(
        toggler: (enable) async {
          attempts++;
          if (attempts == 1) {
            throw Exception('transient NoActivityException');
          }
        },
      );

      await expectLater(service.setEnabled(true), completes);
      expect(attempts, 1);

      // Second call must retry because the first attempt threw
      await expectLater(service.setEnabled(true), completes);
      expect(attempts, 2);

      // Third call coalesces because the second succeeded
      await expectLater(service.setEnabled(true), completes);
      expect(attempts, 2);
    });

    test('serializes overlapping calls and converges to final desired state',
        () async {
      final firstCompleter = Completer<void>();
      final calls = <bool>[];
      final service = FlutterWakelockService(
        toggler: (enable) async {
          calls.add(enable);
          if (calls.length == 1) {
            await firstCompleter.future;
          }
        },
      );

      final f1 = service.setEnabled(true);
      final f2 = service.setEnabled(false);
      final f3 = service.setEnabled(true);
      final f4 = service.setEnabled(false);

      expect(calls, [true]);

      firstCompleter.complete();
      await Future.wait([f1, f2, f3, f4]);

      // Intermediate true/false transitions coalesced; final state is false
      expect(calls, [true, false]);
    });
  });
}
