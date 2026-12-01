# Plan 002: Guard against NaN and Infinity in sensor filter and manual tilt

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat f49ccdb..HEAD -- lib/data/services/sensor_service.dart test/sensor_filter_test.dart`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P1
- **Effort**: S
- **Risk**: LOW
- **Depends on**: none
- **Category**: bug
- **Planned at**: commit `f49ccdb`, 2026-10-30

## Why this matters

In Dart, invoking `double.nan.clamp(-1.0, 1.0)` returns `NaN`. If hardware sensor errors, emulator resets, or floating-point glitches pass `NaN` or `Infinity` into `SensorFilter.update(...)` or `SensorFilter.setManualTilt(...)`, the filter's internal state `_currentTilt` permanently gets poisoned with `NaN`. Because the exponential moving average formula `s_t = s_{t-1} + alpha * (x_t - s_{t-1})` contains `_currentTilt`, it can never recover even after valid sensor readings resume. This `NaN` tilt is then streamed to `FlamePainter`, which sets `shader!.setFloat(3, tilt.dx)` and `shader!.setFloat(4, tilt.dy)`. Passing `NaN` uniform floats into OpenGL/Metal fragment shaders causes undefined behavior, black rendering, or GPU pipeline crashes.

## Current state

- `lib/data/services/sensor_service.dart:24-33` — `computeRawTilt` performs `.clamp(-1.0, 1.0)` directly on `ax` and `ay`:
  ```dart
  // lib/data/services/sensor_service.dart:30-31
  final double normX = -(ax / 9.8).clamp(-1.0, 1.0);
  final double normY = (ay / 9.8).clamp(-1.0, 1.0);
  ```
- `lib/data/services/sensor_service.dart:42-67` — `update` calculates jerk and exponential low-pass filtering without verifying `ax.isFinite` and `ay.isFinite`.
- `lib/data/services/sensor_service.dart:84-86` — `setManualTilt` clamps without verifying finiteness:
  ```dart
  // lib/data/services/sensor_service.dart:84-86
  void setManualTilt(double x, double y) {
    _currentTilt = Offset(x.clamp(-1.0, 1.0), y.clamp(-1.0, 1.0));
  }
  ```

## Commands you will need

| Purpose   | Command                  | Expected on success |
|-----------|--------------------------|---------------------|
| Analyze   | `dart analyze`           | `No issues found!`  |
| Test      | `flutter test`           | All tests pass      |

## Scope

**In scope**:
- `lib/data/services/sensor_service.dart`
- `test/sensor_filter_test.dart`

**Out of scope**:
- Shaders or UI widgets
- Camera service

## Git workflow

- Branch: `fix/guard-nan-sensor-values`
- Commit style: `fix: sanitize non-finite accelerometer and tilt values in SensorFilter`

## Steps

### Step 1: Add failing unit tests for NaN and Infinity inputs in `test/sensor_filter_test.dart`

1. In `test/sensor_filter_test.dart`:
   - Add a test: `'computeRawTilt safely falls back to Offset.zero on NaN or infinite values'`.
   - Add a test: `'update ignores NaN or infinite accelerometer events and preserves previous valid tilt'`.
   - Add a test: `'setManualTilt safely ignores or sanitizes NaN and infinite inputs'`.

**Verify**: `flutter test test/sensor_filter_test.dart` → Tests fail as expected.

### Step 2: Implement validation and fallback in `SensorFilter` and `SensorService`

1. In `lib/data/services/sensor_service.dart`:
   - In `computeRawTilt({required double ax, required double ay})`:
     Check `if (!ax.isFinite || !ay.isFinite) return _currentTilt;` (or `Offset.zero`).
   - In `update({required double ax, required double ay, DateTime? timestamp})`:
     Check `if (!ax.isFinite || !ay.isFinite) return;` at the very beginning of the method. If invalid values arrive from the platform stream, early-return immediately to prevent corrupting `_currentTilt`, `_previousAccel`, and `_jerk`.
   - In `setManualTilt(double x, double y)`:
     Check `if (!x.isFinite || !y.isFinite) return;`.
   - In `SensorService._initSensorStream`:
     Ensure `event.x.isFinite && event.y.isFinite` is checked before passing to `_filter.update`.

**Verify**: `dart analyze` → `No issues found!` and `flutter test test/sensor_filter_test.dart` → All pass.

## Test plan

- Test `SensorFilter.computeRawTilt` with `double.nan`, `double.infinity`, `-double.infinity`.
- Test `SensorFilter.update` with `double.nan` after initializing with valid tilt `(0.5, 0.5)` — verify tilt remains `(0.5, 0.5)` and does not become `NaN`.
- Test `SensorFilter.setManualTilt` with `double.nan` — verify tilt does not become `NaN`.
- Verification command: `flutter test` → All tests pass.

## Done criteria

- [ ] `dart analyze` returns 0 issues.
- [ ] `flutter test test/sensor_filter_test.dart` passes.
- [ ] Non-finite accelerometer readings (`NaN`, `+Infinity`, `-Infinity`) never corrupt `_currentTilt`.
- [ ] `plans/README.md` status row updated to DONE.

## STOP conditions

- If valid physical tilt vectors are altered or low-pass smoothing responsiveness degrades.
- If existing sensor tests in `test/sensor_filter_test.dart` fail.

## Maintenance notes

- Any additional physical sensors (e.g. gyroscope, magnetometer) added in future features should follow this defensive pattern of validating `val.isFinite` at the service boundary.
