# Plan 014: Wire Swing-Wind Jerk Reactivity, Customizer Flame Intensity Slider, and Breath Turbulence Flicker

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md` — unless a reviewer dispatched you and told you they
> maintain the index.
>
> **Drift check (run first)**: `git diff --stat abae4d4..HEAD -- assets/shaders/flame.frag lib/ui/core/flame_painter.dart lib/ui/core/flame_widget.dart lib/ui/features/customizer/views/customizer_sheet.dart lib/data/repositories/stage_preferences_repository.dart`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P2
- **Effort**: M
- **Risk**: LOW
- **Depends on**: plans/009-fix-stage-layout-sparks-and-rebuilds.md, plans/010-harden-breath-and-audio-services.md, plans/011-lifecycle-preferences-and-permission-guards.md
- **Category**: direction / feature
- **Planned at**: commit `abae4d4`, 2026-11-04

## Why this matters

Several physics and customization capabilities are already partially built into the domain and data layers but are not yet wired to the shader or UI:
1. **Swing-Wind Jerk & Profile Flicker Speed (`DIR-01`)**: `SensorFilter` (`lib/data/services/sensor_service.dart:50-53`) already computes `_jerk = (currentAccel - previous).distance` on every accelerometer tick (`// Calculate jerk (change in acceleration magnitude) for swing wind simulation`), and `FlameProfile` (`lib/domain/models/flame_profile.dart:12`) already defines `flickerSpeed` (`0.9` to `1.4` across the 8 chemical fuels). Wiring `flickerSpeed` and smoothed wind/breath turbulence into `FlamePainter` and `assets/shaders/flame.frag` makes swaying the phone at a concert dynamically flutter the flame.
2. **Flame Intensity Slider in Customizer (`DIR-01`)**: `ConcertStageViewModel.setFlickerIntensity(double)` (`lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart:300-303`) already exists and is unit-tested, but has no UI control in `CustomizerSheet` and is not persisted in `StagePreferencesRepository`.
3. **Sub-Blowout Breath Turbulence Flicker (`DIR-02`)**: `FlutterBreathDetectionService` (`lib/data/services/breath_detection_service.dart:84-108`) samples microphone dBFS every 60ms, but only emits a binary blowout event above `-16.0` dBFS. Emitting a normalized sub-blowout turbulence value (`0.0..1.0` for gentle puffs between `-30.0` dBFS and `-16.0` dBFS) lets the flame visibly dance and gutter when a user blows gently before extinguishing.

## Current state

- `assets/shaders/flame.frag` (lines 4–13, 71–83):
  ```glsl
  uniform vec2 uResolution;
  uniform float uTime;
  uniform vec2 uTilt;          // Normalized tilt vector (-1.0 to 1.0)
  uniform vec3 uRootColor;     // Premixed combustion root base color (soft blue/cyan)
  uniform vec3 uInnerColor;    // Incandescent inner core color (white/pale yellow)
  uniform vec3 uMainColor;     // Main flame body color (vibrant amber/orange)
  uniform vec3 uOuterColor;    // Outer mantle/halo color (warm crimson/halo)
  uniform float uIntensity;    // Flame flicker intensity (0.5 to 1.5)
  uniform float uBaseWidth;    // Base width scale (1.0 for Bic, 2.2 for Zippo)
  ```
  ```glsl
    // Upward convective turbulence:
    float speed = 4.0;
    float turbulenceInfluence = smoothstep(0.02, 0.42, p.y);
    vec2 turbCoord = vec2(p.x * 7.2, p.y * 4.6 - uTime * speed);
    float turbulence = fbm(turbCoord) * turbulenceInfluence;

    // Fluid aerodynamic coordinate warp:
    // Gives the flame silhouette organic licking motion so edges waft and ripple fluidly
    p.x += (turbulence - 0.48 * turbulenceInfluence) * 0.032 * turbulenceInfluence;
  ```
- `lib/ui/core/flame_painter.dart` (lines 64–71):
  ```dart
      // Intensity
      shader!.setFloat(17, intensity);

      // Base Width scale (1.0 for Bic, 2.2 for Zippo)
      shader!.setFloat(18, baseWidth);
  ```
- `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart` (lines 300–303):
  ```dart
    void setFlickerIntensity(double intensity) {
      _flickerIntensity = intensity.clamp(0.2, 2.0);
      notifyListeners();
    }
  ```

## Commands you will need

| Purpose | Command | Expected on success |
|---------|---------|---------------------|
| Analyze | `dart analyze` | `No issues found!` |
| Targeted Tests | `flutter test test/data/breath_detection_service_test.dart test/concert_stage_view_model_test.dart test/customizer_sheet_test.dart` | All tests pass |
| All Tests | `flutter test` | All tests pass |

## Scope

**In scope** (the only files you should modify):
- `assets/shaders/flame.frag`
- `lib/ui/core/flame_painter.dart`
- `lib/ui/core/flame_widget.dart`
- `lib/data/services/breath_detection_service.dart`
- `lib/data/repositories/stage_preferences_repository.dart`
- `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart`
- `lib/ui/features/concert_stage/views/concert_screen.dart`
- `lib/ui/features/customizer/views/customizer_sheet.dart`
- `test/test_helpers/fake_breath_detection_service.dart`
- `test/data/breath_detection_service_test.dart`
- `test/data/stage_preferences_repository_test.dart`
- `test/concert_stage_view_model_test.dart`
- `test/customizer_sheet_test.dart`
- `plans/README.md`

**Out of scope** (do NOT touch):
- `lib/data/services/audio_service.dart`
- `lib/data/services/camera_service.dart`

## Git workflow

- Branch: `feat/014-wind-turbulence-and-intensity-slider`
- Commit per logical step; message style: conventional commits (`feat: ...`).
- Do NOT push unless instructed.

## Steps

### Step 1: Add `turbulenceStream` to `BreathDetectionService` for sub-blowout breath puffs

1. In `lib/data/services/breath_detection_service.dart`:
   - Add `Stream<double> get turbulenceStream;` to `BreathDetectionService` (emitting values in `0.0..1.0`).
   - In `FlutterBreathDetectionService`:
     - Add `final StreamController<double> _turbulenceController = StreamController<double>.broadcast();` (closed in `dispose()`).
     - Define `static const double _turbulenceFloorDb = -30.0;`.
     - In `processAmplitude(Amplitude amp)`:
       - Compute normalized breath turbulence: `final double turb = ((db - _turbulenceFloorDb) / (_sustainedThresholdDb - _turbulenceFloorDb)).clamp(0.0, 1.0);` and emit `_turbulenceController.add(turb);`.
     - In `stopListening()`, emit `_turbulenceController.add(0.0);`.
2. In `test/test_helpers/fake_breath_detection_service.dart`:
   - Add `_turbulenceController`, `Stream<double> get turbulenceStream`, and `void emitTurbulence(double value)`.

**Verify**: `dart analyze && flutter test test/data/breath_detection_service_test.dart` → `No issues found!` and all tests pass.

### Step 2: Persist `flickerIntensity` and compute combined `turbulence` in `ConcertStageViewModel`

1. In `lib/data/repositories/stage_preferences_repository.dart`:
   - Add `Future<double?> getSavedFlickerIntensity();` and `Future<void> saveFlickerIntensity(double intensity);` using key `static const String flickerIntensityKey = 'stage_flicker_intensity';`.
2. In `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart`:
   - Add `double _turbulence = 0.0;` and `double get turbulence => _turbulence;`.
   - When receiving accelerometer updates in `_bindSensors()` (while `_isIgnited && !_isAppPaused`), compute normalized swing-wind jerk `final double windTurb = (_sensorService.currentJerk / 8.0).clamp(0.0, 1.0);` and smooth `_turbulence` toward `math.max(windTurb, _breathTurbulence)`.
   - Listen to `_breathService?.turbulenceStream` (cancelling the subscription in `dispose()`), updating `_breathTurbulence` and notifying listeners when `(_turbulence - prev).abs() > 0.02`.
   - Reset `_turbulence = 0.0` and `_breathTurbulence = 0.0` in `extinguishFlame()`.
   - In `setFlickerIntensity(double intensity)`, record `'intensity'` in `_userModifiedFields` and persist `_stagePrefsRepo?.saveFlickerIntensity(_flickerIntensity)`. Load `savedFlickerIntensity` in `loadPreferences()` (while also fixing `selectProfile` so it only resets `_flickerIntensity = profile.defaultIntensity` if the user has not customized intensity, or updates the slider to the profile default when switching profiles).

**Verify**: `dart analyze && flutter test test/data/stage_preferences_repository_test.dart test/concert_stage_view_model_test.dart` → `No issues found!` and all tests pass.

### Step 3: Wire `turbulence` and `profile.flickerSpeed` into `FlameWidget`, `FlamePainter`, and `flame.frag`, and add the Flame Intensity slider in `CustomizerSheet`

1. In `assets/shaders/flame.frag`:
   - Add `uniform float uTurbulence;` (index 19, `0.0..1.0` combined swing-wind + breath puff turbulence) and `uniform float uFlickerSpeed;` (index 20, `FlameProfile.flickerSpeed`).
   - Scale convective speed by `uFlickerSpeed`: `float speed = 4.0 * uFlickerSpeed * (1.0 + 0.45 * uTurbulence);`.
   - Modulate aerodynamic warp amplitude gently with `uTurbulence` (`0.032 + 0.028 * uTurbulence`) while keeping `flameTip = min(0.78, 0.60 * uIntensity + 0.06)` bounded so the flame never clips its $420 \times 460\,\text{px}$ canvas.
2. In `lib/ui/core/flame_widget.dart`, `lib/ui/core/flame_painter.dart`, and `lib/ui/features/concert_stage/views/concert_screen.dart`:
   - Add `final double turbulence;` (default `0.0`) to `FlameWidget` and `FlamePainter`.
   - In `FlamePainter.paint`, set `shader!.setFloat(19, turbulence);` and `shader!.setFloat(20, profile.flickerSpeed);` (and incorporate `turbulence` into `_paintFallback` horizontal jitter).
   - In `ConcertScreen`, include `turbulence: m.isIgnited ? m.turbulence : 0.0` in the `FlameWidget` `Selector`.
3. In `lib/ui/features/customizer/views/customizer_sheet.dart`:
   - Add a **FLAME INTENSITY** slider (`Slider` with `key: const Key('flame_intensity_slider')`, `min: 0.5`, `max: 1.4`, `value: vm.flickerIntensity.clamp(0.5, 1.4)`, `onChanged: vm.setFlickerIntensity`) under the Flame Color section so users can dial flame height/intensity interactively.

**Verify**: `dart analyze && flutter test` → `No issues found!` and all tests pass.

## Test plan

- `test/data/breath_detection_service_test.dart`:
  - Test that `processAmplitude` with `-23.0` dBFS emits `0.5` on `turbulenceStream` without emitting a blowout event.
- `test/data/stage_preferences_repository_test.dart`:
  - Test round-trip persistence of `saveFlickerIntensity` / `getSavedFlickerIntensity`.
- `test/concert_stage_view_model_test.dart`:
  - Test that `turbulenceStream` events update `vm.turbulence` while ignited and reset to `0.0` when extinguished.
- `test/customizer_sheet_test.dart`:
  - Test that dragging `find.byKey(const Key('flame_intensity_slider'))` updates `vm.flickerIntensity`.
- Verification: `flutter test` → all pass.

## Done criteria

- [ ] `dart analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with all existing + new tests passing
- [ ] `find.byKey(const Key('flame_intensity_slider'))` is present and tested in `test/customizer_sheet_test.dart`
- [ ] Flame tip in `assets/shaders/flame.frag` remains capped at `min(0.78, ...)` so tall flames never clip the top of the $420 \times 460\,\text{px}$ canvas
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `plans/README.md` status row for Plan 014 updated to `DONE`

## STOP conditions

- The code at the locations in "Current state" doesn't match the excerpts.
- Shader uniform indices in `lib/ui/core/flame_painter.dart` do not match the declaration order in `assets/shaders/flame.frag`.
- A step's verification fails twice after a reasonable fix attempt.

## Maintenance notes

- In Flutter's `FragmentShader` API, `setFloat` indices are strictly positional across scalar floats (`vec2` consumes 2 indices, `vec3` consumes 3 indices). Existing uniforms occupy indices `0..18`; `uTurbulence` is index `19` and `uFlickerSpeed` is index `20`.
