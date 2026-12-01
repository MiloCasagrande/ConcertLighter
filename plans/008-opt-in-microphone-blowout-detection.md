# Plan 008: Privacy-First Opt-In Microphone Blowout Detection

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat 77589bd..HEAD -- pubspec.yaml lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart lib/ui/features/customizer/views/customizer_sheet.dart`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P3
- **Effort**: M
- **Risk**: LOW
- **Depends on**: plans/004-persist-skin-and-stage-preferences.md
- **Category**: feature
- **Planned at**: commit `77589bd`, 2026-10-30

## Why this matters

Blowing out a lighter flame is a universal, instinctive physical gesture at concerts. Currently, ConcertLighter only detects flame extinguishing when the phone is held upside down (180° inversion). Adding microphone breath puff detection creates a magical, responsive micro-interaction while honoring strict privacy guarantees (opt-in only, local in-memory processing, zero audio storage or network transmission).

## Current state

- Extinguishing relies entirely on `SensorFilter._checkInversionExtinguish` (`sensor_service.dart:69-79`).
- No audio input stream or microphone permission handling in the app.
- `CustomizerSheet` does not have a "Blow to Extinguish" toggle.

## Commands you will need

| Purpose   | Command                  | Expected on success |
|-----------|--------------------------|---------------------|
| Analyze   | `dart analyze`           | `No issues found!`  |
| Test      | `flutter test`           | All tests pass      |

## Scope

**In scope**:
- `pubspec.yaml` (add `record: ^5.1.2` or lightweight audio input stream)
- `android/app/src/main/AndroidManifest.xml` (declare `<uses-permission android:name="android.permission.RECORD_AUDIO" />`)
- `ios/Runner/Info.plist` (declare `NSMicrophoneUsageDescription`)
- `lib/data/services/breath_detection_service.dart` (create service interface and platform implementation)
- `lib/data/repositories/stage_preferences_repository.dart` (persist `stage_mic_blowout_enabled`)
- `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart` (integrate breath detection stream)
- `lib/ui/features/customizer/views/customizer_sheet.dart` (add Blow to Extinguish toggle and permission rationale)
- `lib/main.dart` (register `BreathDetectionService` in provider tree)
- `test/test_helpers/fake_breath_detection_service.dart`
- `test/data/breath_detection_service_test.dart`
- `test/concert_stage_view_model_test.dart`

**Out of scope**:
- Sound playback (handled by Plan 006)
- Flame shaders

## Git workflow

- Branch: `feat/opt-in-microphone-blowout`
- Commit style: `feat: implement privacy-first opt-in microphone breath blowout detection`

## Steps

### Step 1: Add platform declarations and `BreathDetectionService`

1. In `android/app/src/main/AndroidManifest.xml`:
   - Add `<uses-permission android:name="android.permission.RECORD_AUDIO" />`.
2. In `ios/Runner/Info.plist`:
   - Add `<key>NSMicrophoneUsageDescription</key><string>ConcertLighter uses the microphone exclusively in real-time memory to detect blowing on the flame. No audio is ever recorded or transmitted.</string>`.
3. In `pubspec.yaml`:
   - Add `record: ^5.1.2`.
4. Create `lib/data/services/breath_detection_service.dart`:
   - Define `BreathDetectionService`:
     - `Stream<bool> get blowoutStream;`
     - `bool get isListening;`
     - `Future<bool> startListening();`
     - `Future<void> stopListening();`
     - `void dispose();`
   - Implement `FlutterBreathDetectionService`:
     - Listens to amplitude stream `onAmplitudeChanged(Duration(milliseconds: 50))`.
     - Detects sudden breath turbulence: amplitude $> -15$ dBFS sustained for 100–180ms.
     - Emits `true` to `blowoutStream`.
5. Create `test/test_helpers/fake_breath_detection_service.dart`.

**Verify**: `flutter pub get && dart analyze` → `No issues found!`.

### Step 2: Add preference persistence and wire into `ConcertStageViewModel`

1. In `lib/data/repositories/stage_preferences_repository.dart`:
   - Add `getSavedMicBlowoutEnabled()` and `saveMicBlowoutEnabled(bool enabled)` (`stage_mic_blowout_enabled`).
2. In `ConcertStageViewModel`:
   - Inject `BreathDetectionService? breathService`.
   - Add `bool get isMicBlowoutEnabled`.
   - Add `Future<void> toggleMicBlowout(bool enabled)`:
     - If enabled, requests permission via `permission_handler`.
     - If granted, sets state, persists preference, and starts listening if `isIgnited == true`.
   - Update `toggleIgnition()` and `extinguishFlame()`:
     - Automatically start listening on ignition (if enabled).
     - Automatically stop listening immediately on extinguish.
   - Listen to `_breathService.blowoutStream`: on trigger, invoke `extinguishFlame()`.

**Verify**: `flutter test test/concert_stage_view_model_test.dart` → All pass.

### Step 3: Add UI toggle in `CustomizerSheet` and wire in `main.dart`

1. In `lib/ui/features/customizer/views/customizer_sheet.dart`:
   - Add "Blow to Extinguish" SwitchListTile under the Stage/Controls section.
   - Show subtitle explaining local in-memory processing.
2. In `lib/main.dart`:
   - Provide `BreathDetectionService` in `MultiProvider`.

**Verify**: `dart analyze` → `No issues found!` and `flutter test` → All pass.

## Test plan

- Test that `FlutterBreathDetectionService` emits `true` on high amplitude bursts.
- Test that `ConcertStageViewModel` starts listening only when `isIgnited` is true and stops when extinguished.
- Test that receiving an event on `blowoutStream` extinguishes the flame.
- Test that 180° inversion blowout still functions when microphone blowout is disabled.
- Verification command: `flutter test` → All tests pass.

## Done criteria

- [ ] Microphone permission strictly opt-in and requested only on user toggle.
- [ ] Blowing into microphone reliably extinguishes the flame.
- [ ] Inversion blowout continues working.
- [ ] Audio stream active only while ignited.
- [ ] `dart analyze` returns 0 issues.
- [ ] `flutter test` passes 100%.
- [ ] `plans/README.md` status row updated to DONE.

## STOP conditions

- If microphone sampling causes audio glitching or noticeable battery drain.
- If permission is requested on cold startup without user action.
