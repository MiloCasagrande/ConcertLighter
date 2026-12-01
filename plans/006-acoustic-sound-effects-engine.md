# Plan 006: Acoustic Sound Effects Engine

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat 77589bd..HEAD -- pubspec.yaml lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart lib/main.dart`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P2
- **Effort**: M
- **Risk**: LOW
- **Depends on**: plans/004-persist-skin-and-stage-preferences.md
- **Category**: feature
- **Planned at**: commit `77589bd`, 2026-10-30

## Why this matters

ConcertLighter has high visual and motion fidelity (GLSL shaders, accelerometer inertia, and haptic feedback), but lacks acoustic feedback. Real lighters have distinct, iconic auditory identities: the metallic chime of a Zippo lid opening, the coarse friction of a Bic flint wheel, the hiss and whoosh of gas ignition, and the subtle continuous flutter of the flame. Introducing low-latency sound effects elevates user immersion and physical realism.

## Current state

- No audio package in `pubspec.yaml`.
- `ConcertStageViewModel` coordinates haptics via `HapticService`, but has no audio service.
- `StagePreferencesRepository` stores skin, profile, zoom, and camera settings, but not audio mute state.
- `CustomizerSheet` offers controls for skins, flames, zoom, and camera, but lacks a sound effects toggle.

## Commands you will need

| Purpose   | Command                  | Expected on success |
|-----------|--------------------------|---------------------|
| Analyze   | `dart analyze`           | `No issues found!`  |
| Test      | `flutter test`           | All tests pass      |

## Scope

**In scope**:
- `pubspec.yaml` (add `audioplayers: ^6.1.0` and `assets/audio/` asset entries)
- `assets/audio/` (bundle lightweight audio assets: `flint_strike.mp3`, `zippo_open.mp3`, `zippo_close.mp3`, `piezo_click.mp3`, `flame_ignite.mp3`, `flame_extinguish.mp3`)
- `lib/data/services/audio_service.dart` (create abstract `AudioService` and `FlutterAudioService`)
- `lib/data/repositories/stage_preferences_repository.dart` (add `getSavedSoundEnabled` and `saveSoundEnabled`)
- `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart` (inject `AudioService` and coordinate triggers)
- `lib/ui/features/customizer/views/customizer_sheet.dart` (add Sound FX toggle)
- `lib/main.dart` (register `AudioService` in provider graph)
- `test/test_helpers/fake_audio_service.dart` (create fake for testing)
- `test/data/audio_service_test.dart` (unit test service contracts)
- `test/concert_stage_view_model_test.dart` (verify audio events triggered on state changes)

**Out of scope**:
- Microphone recording
- Shaders or particle engines

## Git workflow

- Branch: `feat/acoustic-sound-engine`
- Commit style: `feat: implement low-latency acoustic sound effects engine with user mute preference`

## Steps

### Step 1: Add dependency, audio assets, and `AudioService` interface

1. In `pubspec.yaml`:
   - Add `audioplayers: ^6.1.0` under dependencies.
   - Add asset paths under `flutter.assets`:
     ```yaml
     - assets/audio/flint_strike.mp3
     - assets/audio/zippo_open.mp3
     - assets/audio/zippo_close.mp3
     - assets/audio/piezo_click.mp3
     - assets/audio/flame_ignite.mp3
     - assets/audio/flame_extinguish.mp3
     ```
2. Place compressed audio clips into `assets/audio/` (<30 KB each).
3. Create `lib/data/services/audio_service.dart`:
   - Abstract `AudioService` with methods:
     - `bool get isMuted;`
     - `set isMuted(bool value);`
     - `Future<void> playFlintStrike();`
     - `Future<void> playZippoOpen();`
     - `Future<void> playZippoClose();`
     - `Future<void> playPiezoClick();`
     - `Future<void> playFlameIgnite();`
     - `Future<void> playFlameExtinguish();`
     - `void dispose();`
   - Implement `FlutterAudioService` using `AudioPlayer` with `PlayerMode.lowLatency`.
4. Create `test/test_helpers/fake_audio_service.dart`.

**Verify**: `flutter pub get && dart analyze` → `No issues found!`.

### Step 2: Add sound preference to `StagePreferencesRepository`

1. In `lib/data/repositories/stage_preferences_repository.dart`:
   - Add `Future<bool?> getSavedSoundEnabled();` and `Future<void> saveSoundEnabled(bool enabled);`.
   - Implement in `DefaultStagePreferencesRepository` using key `'stage_sound_enabled'`.
2. Update `test/data/stage_preferences_repository_test.dart` to verify persistence.

**Verify**: `flutter test test/data/stage_preferences_repository_test.dart` → All pass.

### Step 3: Wire `AudioService` in `ConcertStageViewModel` and `main.dart`

1. In `ConcertStageViewModel`:
   - Inject `AudioService? audioService`.
   - Add `bool get isSoundEnabled => !(_audioService?.isMuted ?? false);`
   - Add `void toggleSound()`: toggles mute, saves to preferences repository, and notifies listeners.
   - Trigger `playFlintStrike()` and `playFlameIgnite()` on ignition.
   - Trigger `playZippoOpen()` and `playZippoClose()` on lid state changes.
   - Trigger `playFlameExtinguish()` on blowout.
2. In `lib/ui/features/customizer/views/customizer_sheet.dart`:
   - Add Sound FX toggle switch row under Stage/Settings section.
3. In `lib/main.dart`:
   - Provide `AudioService` via `Provider<AudioService>`.
   - Pass `audioService` to `ConcertStageViewModel`.

**Verify**: `dart analyze` → `No issues found!` and `flutter test` → All pass.

## Test plan

- Test that `toggleIgnition()` invokes `playFlintStrike()` and `playFlameIgnite()` when unmuted.
- Test that `toggleLid()` invokes `playZippoOpen()` and `playZippoClose()`.
- Test that `toggleSound()` mutes the service and persists preference to `StagePreferencesRepository`.
- Test that when muted, no audio methods emit sound playback.
- Verification command: `flutter test` → All tests pass.

## Done criteria

- [ ] `audioplayers` integrated with zero latency issues.
- [ ] Flint strike, Zippo clink, and flame whoosh sounds play on corresponding gestures.
- [ ] Sound mute toggle in customizer sheet functions and persists across launches.
- [ ] `dart analyze` returns 0 issues.
- [ ] `flutter test` passes 100%.
- [ ] `plans/README.md` status row updated to DONE.

## STOP conditions

- If audio playback causes UI thread jank or frame drops during flame animation.
- If audio fails to load or play on Flutter Web.
