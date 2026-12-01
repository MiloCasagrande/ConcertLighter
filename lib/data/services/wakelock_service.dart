// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:wakelock_plus/wakelock_plus.dart';

/// Platform abstraction for keeping the device screen awake during concert use.
abstract class WakelockService {
  Future<void> setEnabled(bool enabled);
}

/// Production [WakelockService] backed by `wakelock_plus`.
///
/// Serializes and coalesces transitions to avoid out-of-order platform calls,
/// retries after transient platform errors, and swallows channel exceptions so
/// headless or unsupported targets never crash.
class FlutterWakelockService implements WakelockService {
  final Future<void> Function(bool enable) _toggle;
  bool? _appliedEnabled;
  bool? _desiredEnabled;
  Future<void>? _inFlight;

  FlutterWakelockService({Future<void> Function(bool enable)? toggler})
      : _toggle = toggler ?? ((enable) => WakelockPlus.toggle(enable: enable));

  @override
  Future<void> setEnabled(bool enabled) {
    _desiredEnabled = enabled;
    if (_inFlight != null) return _inFlight!;
    if (_desiredEnabled == _appliedEnabled) return Future<void>.value();
    final future = _drain();
    _inFlight = future;
    return future.whenComplete(() {
      if (identical(_inFlight, future)) {
        _inFlight = null;
      }
    });
  }

  Future<void> _drain() async {
    while (_desiredEnabled != null && _desiredEnabled != _appliedEnabled) {
      final target = _desiredEnabled!;
      try {
        await _toggle(target);
        _appliedEnabled = target;
      } catch (_) {
        // Leave _appliedEnabled unchanged so future calls can retry,
        // but stop looping on the same failing target.
        if (_desiredEnabled == target) break;
      }
    }
  }
}
