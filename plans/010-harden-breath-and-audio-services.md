# Plan 010: Harden Breath Detection Concurrency, Permission Safety, and Audio Playback Pool

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md` — unless a reviewer dispatched you and told you they
> maintain the index.
>
> **Drift check (run first)**: `git diff --stat abae4d4..HEAD -- lib/data/services/breath_detection_service.dart lib/data/services/audio_service.dart lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P1
- **Effort**: S
- **Risk**: LOW
- **Depends on**: none
- **Category**: bug / security / tech-debt
- **Planned at**: commit `abae4d4`, 2026-11-04

## Why this matters

Three service-layer defects affect privacy compliance, hardware resource cleanup, and acoustic realism:
1. **Unsolicited Microphone Prompt Risk (ADR-003 violation)**: `FlutterBreathDetectionService.startListening()` calls `await _recorder.hasPermission()` with no arguments. In `package:record`, `hasPermission({bool request = true})` defaults to `request: true`, which triggers an OS permission dialog if permission is not granted. Because `startListening()` is called during `loadPreferences()` when `stage_mic_blowout_enabled` is `true` (e.g. restored from backup or browser `localStorage`), it can trigger an unsolicited microphone permission prompt on cold launch.
2. **Orphaned Microphone Stream Race Condition**: `FlutterBreathDetectionService.startListening()` checks `if (_isListening) return true;` at the top, but only sets `_isListening = true` after two `await` suspension points (`hasPermission` and `startStream`). If `stopListening()` is called while `startListening()` is awaiting (e.g. rapid extinguish or app backgrounding), `stopListening()` sees `_isListening == false` and returns immediately; `startListening()` then finishes and leaves the microphone streaming indefinitely.
3. **Truncated Zippo Lid Audio & Dead Methods**: `FlutterAudioService` uses a single `AudioPlayer` and calls `await _player.stop()` before every `play()`. When igniting a closed Zippo (`playZippoOpen` + `playZippoIgnite`) or closing an ignited Zippo (`playZippoClose` + `playFlameExtinguish`), the second sound immediately stops and cuts off the first sound. Additionally, `playFlintStrike()` and `playFlameIgnite()` (and their MP3 assets) are dead code superseded by composite ignition cues, and `ConcertStageViewModel.toggleIgnition()` duplicates `playIgniteForBodyType`.

## Current state

- `lib/data/services/breath_detection_service.dart` (lines 38–82):
  ```dart
  // lib/data/services/breath_detection_service.dart:38-55
    @override
    Future<bool> startListening() async {
      if (_isListening) return true;
      try {
        final hasPerm = await _recorder.hasPermission();
        if (!hasPerm) return false;

        final stream = await _recorder.startStream(
          const RecordConfig(
            encoder: AudioEncoder.pcm16bits,
            sampleRate: 16000,
            numChannels: 1,
          ),
        );

        _isListening = true;
        _consecutiveHighTicks = 0;
  ```
- `lib/data/services/audio_service.dart` (lines 4–87):
  ```dart
  // lib/data/services/audio_service.dart:22-45
  class FlutterAudioService implements AudioService {
    final AudioPlayer _player;
    bool _isMuted = false;
    bool _isDisposed = false;

    FlutterAudioService({AudioPlayer? player})
        : _player = player ?? AudioPlayer() {
      _initAudioContext();
    }
    ...
    Future<void> _playAsset(String fileName) async {
      if (_isMuted || _isDisposed) return;
      try {
        await _player.stop();
        await _player.play(AssetSource('audio/$fileName'));
      } catch (_) {
        // Gracefully ignore missing audio hardware or platform channel errors
      }
    }
  ```
- `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart` (lines 163–173):
  ```dart
  // lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart:163-173
        switch (_activeSkin.bodyType) {
          case LighterBodyType.zippo:
            _audioService?.playZippoIgnite();
            break;
          case LighterBodyType.utility:
            _audioService?.playPiezoClick();
            break;
          case LighterBodyType.bic:
            _audioService?.playBicIgnite();
            break;
        }
  ```
- Relevant ADR constraint (`docs/decisions/ADR-003-opt-in-microphone-blowout-detection.md:20`):
  > "Microphone permission is NEVER requested on app launch. The user must explicitly enable 'Blow to Extinguish' in the CustomizerSheet."

## Commands you will need

| Purpose | Command | Expected on success |
|---------|---------|---------------------|
| Analyze | `dart analyze` | `No issues found!` |
| Service Unit Tests | `flutter test test/data/breath_detection_service_test.dart test/data/audio_service_test.dart` | All tests pass |
| All Tests | `flutter test` | All tests pass |

## Scope

**In scope** (the only files you should modify):
- `lib/data/services/breath_detection_service.dart`
- `lib/data/services/audio_service.dart`
- `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart`
- `pubspec.yaml`
- `assets/audio/flint_strike.mp3` (delete)
- `assets/audio/flame_ignite.mp3` (delete)
- `test/test_helpers/fake_audio_service.dart`
- `test/data/breath_detection_service_test.dart`
- `test/data/audio_service_test.dart`
- `plans/README.md`

**Out of scope** (do NOT touch):
- `scripts/generate_audio_assets.py` (covered by Plan 012)
- `lib/data/services/camera_service.dart` (covered by Plan 011)

## Git workflow

- Branch: `fix/010-breath-and-audio-service-hardening`
- Commit per logical step; message style: conventional commits (`fix: ...`, `refactor: ...`).
- Do NOT push unless instructed.

## Steps

### Step 1: Serialize `FlutterBreathDetectionService` start/stop transitions and pass `request: false` to `hasPermission`

1. In `lib/data/services/breath_detection_service.dart`:
   - Add an operation serializing guard: track `Future<bool>? _startingFuture;` and `int _listenGeneration = 0;` (or `bool _shouldListen = false;`).
   - In `startListening()`:
     - If `_isListening` is `true`, return `true`.
     - If `_startingFuture != null`, return `_startingFuture!`.
     - Increment `final int gen = ++_listenGeneration; _shouldListen = true;` and run the startup inside a helper `_doStartListening(gen)` stored in `_startingFuture` (cleared in `whenComplete`).
     - Inside `_doStartListening(gen)`:
       - Call `final hasPerm = await _recorder.hasPermission(request: false);` so `FlutterBreathDetectionService` never prompts the OS directly (permission prompting is owned exclusively by `ConcertStageViewModel.toggleMicBlowout`).
       - If `!hasPerm || !_shouldListen || gen != _listenGeneration`, return `false`.
       - Call `final stream = await _recorder.startStream(...)`.
       - After `await _recorder.startStream(...)`, check `if (!_shouldListen || gen != _listenGeneration)`: if cancelled while awaiting `startStream`, immediately cancel/drain the stream and call `await _recorder.stop()`, returning `false`.
       - Cancel any prior `_audioStreamSub` and `_amplitudeSub` before assigning new subscriptions, then set `_isListening = true` and return `true`.
   - In `stopListening()`:
     - Set `_shouldListen = false; _listenGeneration++;` before checking `if (!_isListening && _startingFuture == null) return;`.
     - Set `_isListening = false; _consecutiveHighTicks = 0;` and cancel `_amplitudeSub`, `_audioStreamSub`, and call `await _recorder.stop()`.
2. In `test/data/breath_detection_service_test.dart`:
   - Verify that `hasPermission` is invoked with `{'request': false}` on the `com.llfbandit.record/messages` method channel.
   - Add a test verifying that calling `stopListening()` while `startListening()` is awaiting `startStream` stops the recorder and leaves `service.isListening == false`.

**Verify**: `dart analyze && flutter test test/data/breath_detection_service_test.dart` → `No issues found!` and all tests pass.

### Step 2: Pool `AudioPlayer` instances in `FlutterAudioService`, remove dead audio methods/assets, and fix `FakeAudioService`

1. In `lib/data/services/audio_service.dart`:
   - Remove `playFlintStrike()` and `playFlameIgnite()` from `AudioService` and `FlutterAudioService`.
   - Update `FlutterAudioService` to maintain a small round-robin pool of `AudioPlayer` instances (defaulting to 3 players, or accepting `List<AudioPlayer>? players` / `AudioPlayer? player` for backward-compatible test injection) so overlapping cues (such as `playZippoOpen()` + `playZippoIgnite()` or `playZippoClose()` + `playFlameExtinguish()`) play on distinct players without calling `stop()` on the currently playing cue.
2. Delete unused `assets/audio/flint_strike.mp3` and `assets/audio/flame_ignite.mp3`, and remove their two entries from `pubspec.yaml` (lines 33 and 39).
3. In `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart`:
   - Replace the 11-line `switch (_activeSkin.bodyType)` block in `toggleIgnition()` (lines 163–173) with `_audioService?.playIgniteForBodyType(_activeSkin.bodyType);`.
4. In `test/test_helpers/fake_audio_service.dart` and `test/data/audio_service_test.dart`:
   - Update `FakeAudioService.playIgniteForBodyType` so `LighterBodyType.utility` calls `playPiezoClick()` (matching `FlutterAudioService.playIgniteForBodyType`).
   - Remove `flintStrikeCount`/`playFlintStrike` and `flameIgniteCount`/`playFlameIgnite` from `FakeAudioService` and `test/data/audio_service_test.dart`.
   - Add an assertion in `test/data/audio_service_test.dart` for `playIgniteForBodyType(LighterBodyType.utility)` verifying `piezoClickCount` increments.

**Verify**: `dart analyze && flutter test` → `No issues found!` and all tests pass.

## Test plan

- `test/data/breath_detection_service_test.dart`:
  - Test that `startListening()` passes `request: false` to `hasPermission`.
  - Test that calling `stopListening()` while `startListening()` is in-flight cancels recording and leaves `isListening == false`.
  - Test that concurrent `startListening()` calls coalesce into a single stream startup.
- `test/data/audio_service_test.dart`:
  - Test that `playIgniteForBodyType(LighterBodyType.utility)` plays `piezo_click` in both `FakeAudioService` and `FlutterAudioService`.
  - Test that back-to-back `playZippoClose()` and `playFlameExtinguish()` calls on `FlutterAudioService` dispatch to separate players in the pool without stopping the first player.
- Verification: `flutter test` → all pass.

## Done criteria

- [ ] `dart analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with all tests passing
- [ ] `grep -rn "playFlintStrike\|playFlameIgnite" lib/ test/` returns no matches
- [ ] `assets/audio/flint_strike.mp3` and `assets/audio/flame_ignite.mp3` are deleted and removed from `pubspec.yaml`
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `plans/README.md` status row for Plan 010 updated to `DONE`

## STOP conditions

- The code at the locations in "Current state" doesn't match the excerpts.
- Any test outside `test/data/audio_service_test.dart` fails due to removing `playFlintStrike` / `playFlameIgnite`.
- A step's verification fails twice after a reasonable fix attempt.

## Maintenance notes

- Keep the optional `AudioPlayer? player` parameter on `FlutterAudioService({AudioPlayer? player, List<AudioPlayer>? players})` so existing unit tests that inject a single mock/fake `AudioPlayer` continue to work without friction, while production defaults to a 3-player round-robin pool.
