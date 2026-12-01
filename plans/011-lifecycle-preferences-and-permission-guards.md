# Plan 011: Harden Lifecycle Sensor Pause, Non-Blocking Preference Loading, and Permission Dialogs

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md` — unless a reviewer dispatched you and told you they
> maintain the index.
>
> **Drift check (run first)**: `git diff --stat abae4d4..HEAD -- lib/data/services/sensor_service.dart lib/data/services/camera_service.dart lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart lib/ui/features/concert_stage/views/concert_screen.dart`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P1
- **Effort**: M
- **Risk**: LOW
- **Depends on**: plans/009-fix-stage-layout-sparks-and-rebuilds.md, plans/010-harden-breath-and-audio-services.md
- **Category**: bug / perf
- **Planned at**: commit `abae4d4`, 2026-11-04

## Why this matters

Four lifecycle and initialization bugs affect background behavior, startup responsiveness, and permission recovery:
1. **Pocket Audio & Haptics in Background**: `ConcertStageViewModel.handleAppLifecycle` pauses the camera and microphone when the app is backgrounded (`paused`/`inactive`), but leaves `SensorService`'s accelerometer stream active at 50–100 Hz. Moving the phone in a pocket while backgrounded triggers `handleLidFlick()` and `handleInversionBlowout()`, playing Zippo open/close sounds and firing heavy haptic impacts from the background.
2. **`loadPreferences()` Blocks on Camera & Clobbers User Taps**: `loadPreferences()` runs 8 sequential `await` calls and awaits `_cameraService.initialize()` at line 356 *before* loading `savedSound` and `savedMicBlowout` or calling `notifyListeners()`. Worse, if a user interacts with the lighter (e.g. changes skin, profile, sound, or zoom) while `loadPreferences()` is awaiting async storage or camera startup, `loadPreferences()` overwrites the user's manual selection.
3. **OS Permission Prompt Aborts Camera Init via `AppLifecycleState.inactive`**: When `toggleCameraBackground()` requests camera permission, the OS dialog causes Flutter to emit `AppLifecycleState.inactive`. `handleAppLifecycle()` immediately calls `unawaited(_cameraService.stop())`, which sets `_status = CameraServiceStatus.disabled` while `initialize()` is still awaiting `_requestPermission()`, aborting initialization and swallowing `permanentlyDenied` before `CameraPermissionDialog` can be shown.
4. **Silent Microphone Permission Denial**: When microphone permission is denied or permanently denied upon tapping `mic_toggle_button` or the Customizer toggle, `toggleMicBlowout(true)` returns `false` silently with no user feedback or "Open Settings" recovery dialog.

## Current state

- `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart` (lines 305–461):
  ```dart
  // lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart:354-377
      final savedCamera = await _stagePrefsRepo?.getSavedCameraEnabled();
      if (savedCamera != null && savedCamera && !_isCameraBackgroundEnabled) {
        final initialized = await _cameraService.initialize();
        _isCameraBackgroundEnabled = initialized;
      }

      final savedSound = await _stagePrefsRepo?.getSavedSoundEnabled();
      ...
      final savedMicBlowout = await _stagePrefsRepo?.getSavedMicBlowoutEnabled();
      if (savedMicBlowout != null) {
        _isMicBlowoutEnabled = savedMicBlowout;
        if (_isMicBlowoutEnabled && _isIgnited) {
          unawaited(_breathService?.startListening());
        }
      }

      notifyListeners();
  ```
  ```dart
  // lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart:444-461
    void handleAppLifecycle(AppLifecycleState state) {
      if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.inactive) {
        if (_isCameraBackgroundEnabled) {
          unawaited(_cameraService.stop());
        }
        if (_breathService?.isListening ?? false) {
          unawaited(_breathService?.stopListening());
        }
      } else if (state == AppLifecycleState.resumed) {
        if (_isCameraBackgroundEnabled) {
          unawaited(_cameraService.initialize());
        }
        if (_isMicBlowoutEnabled && _isIgnited) {
          unawaited(_breathService?.startListening());
        }
      }
    }
  ```
- `lib/data/services/camera_service.dart` (lines 108–126, 197–206):
  ```dart
  // lib/data/services/camera_service.dart:114-126
      _setStatus(CameraServiceStatus.initializing);
      final permStatus = await _requestPermission();
      if (_status == CameraServiceStatus.disabled) return false;

      if (permStatus.isPermanentlyDenied) {
        _setStatus(CameraServiceStatus.permanentlyDenied);
        return false;
      }
  ```

## Commands you will need

| Purpose | Command | Expected on success |
|---------|---------|---------------------|
| Analyze | `dart analyze` | `No issues found!` |
| ViewModel & Screen Tests | `flutter test test/concert_stage_view_model_test.dart test/concert_stage_view_model_camera_test.dart test/concert_screen_camera_test.dart test/concert_screen_mic_test.dart` | All tests pass |
| All Tests | `flutter test` | All tests pass |

## Scope

**In scope** (the only files you should modify):
- `lib/data/services/sensor_service.dart`
- `lib/data/services/camera_service.dart`
- `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart`
- `lib/ui/features/concert_stage/views/concert_screen.dart`
- `lib/ui/features/customizer/views/customizer_sheet.dart`
- `test/concert_stage_view_model_test.dart`
- `test/concert_stage_view_model_camera_test.dart`
- `test/concert_screen_mic_test.dart`
- `plans/README.md`

**Out of scope** (do NOT touch):
- `lib/data/services/breath_detection_service.dart` (modified in Plan 010)
- `lib/data/services/audio_service.dart` (modified in Plan 010)

## Git workflow

- Branch: `fix/011-lifecycle-prefs-and-permission-guards`
- Commit per logical step; message style: conventional commits (`fix: ...`).
- Do NOT push unless instructed.

## Steps

### Step 1: Pause and resume `SensorService` subscriptions across app lifecycle transitions

1. In `lib/data/services/sensor_service.dart`:
   - Add `void pause()` and `void resume()` methods to `SensorService`:
     - `pause()` pauses `_subscription` (if non-null and not already paused) and calls `_filter.reset()`.
     - `resume()` resumes `_subscription` (if non-null and paused).
2. In `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart`:
   - Track `bool _isAppPaused = false;`.
   - In `handleAppLifecycle(AppLifecycleState state)`:
     - On `AppLifecycleState.paused`, `AppLifecycleState.inactive`, or `AppLifecycleState.hidden`: set `_isAppPaused = true`, call `_sensorService.pause()`, and stop breath listening if active.
     - For `_cameraService`: only call `unawaited(_cameraService.stop())` if `_cameraService.status != CameraServiceStatus.initializing` (or on `AppLifecycleState.paused`/`hidden`), so an OS permission dialog triggering `AppLifecycleState.inactive` does not abort an in-flight `initialize()` call.
     - On `AppLifecycleState.resumed`: set `_isAppPaused = false`, call `_sensorService.resume()`, re-initialize camera if `_isCameraBackgroundEnabled && _cameraService.status == CameraServiceStatus.disabled`, and start breath listening if `_isMicBlowoutEnabled && _isIgnited`.
   - In `handleInversionBlowout()` and `handleLidFlick(bool open)`, return early if `_isAppPaused` is `true`.

**Verify**: `dart analyze && flutter test test/concert_stage_view_model_test.dart test/concert_stage_view_model_camera_test.dart` → `No issues found!` and all tests pass.

### Step 2: Make `loadPreferences()` non-blocking on camera init and guard against overwriting concurrent user edits

1. In `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart`:
   - Track a `final Set<String> _userModifiedFields = {};` (recording `'skin'`, `'profile'`, `'zoom'`, `'camera'`, `'sound'`, `'mic'` in `selectSkin`, `selectProfile`, `updateCustomColor`, `setZoom`, `toggleCameraBackground`, `toggleSound`, `toggleMicBlowout`).
   - In `loadPreferences()`:
     - Read all `SharedPreferences` values from `_colorHistoryRepo` and `_stagePrefsRepo` first (without awaiting `_cameraService.initialize()` in the middle).
     - Apply each loaded value only if its key is not in `_userModifiedFields`.
     - Call `notifyListeners()` immediately once lightweight preferences are applied.
     - Afterwards, if `savedCamera == true && !_userModifiedFields.contains('camera') && !_isCameraBackgroundEnabled`: await `_cameraService.initialize()`, update `_isCameraBackgroundEnabled`, and call `notifyListeners()`.
     - If `_isMicBlowoutEnabled && _isIgnited`, await `_breathService?.startListening()`; if it returns `false` (e.g. OS permission was revoked outside the app), set `_isMicBlowoutEnabled = false`, persist `saveMicBlowoutEnabled(false)`, and call `notifyListeners()`.
2. In `lib/data/services/camera_service.dart`:
   - Track `Future<void>? _disposeFuture;` in `FlutterCameraService.stop()` so `initialize()` awaits any in-flight `controller.dispose()` before constructing a new `CameraController`.

**Verify**: `dart analyze && flutter test test/concert_stage_view_model_test.dart test/concert_stage_view_model_camera_test.dart` → `No issues found!` and all tests pass.

### Step 3: Surface microphone permission denial feedback in `ConcertScreen` and `CustomizerSheet`

1. In `lib/ui/features/concert_stage/views/concert_screen.dart` and `lib/ui/features/customizer/views/customizer_sheet.dart`:
   - When the user enables microphone blowout (via the top-bar `mic_toggle_button` in `ConcertScreen` or the `SwitchListTile` in `CustomizerSheet`) and `await vm.toggleMicBlowout(true)` returns `false` while `context.mounted`:
     - Show a `SnackBar` (key: `const Key('mic_permission_snackbar')`) with text `'Microphone permission is required for Blow to Extinguish.'` and a `SnackBarAction(label: 'Settings', onPressed: vm.openCameraSettings)`.

**Verify**: `dart analyze && flutter test test/concert_screen_mic_test.dart` → `No issues found!` and all tests pass.

## Test plan

- `test/concert_stage_view_model_test.dart`:
  - Test that `handleAppLifecycle(AppLifecycleState.paused)` suppresses `handleLidFlick` and `handleInversionBlowout` until `AppLifecycleState.resumed`.
  - Test that calling `selectSkin` or `toggleSound` while `loadPreferences()` is in-flight is not overwritten when `loadPreferences()` completes.
  - Test that if `savedMicBlowout == true` on launch but `breathService.startListening()` returns `false`, `isMicBlowoutEnabled` resets to `false`.
- `test/concert_stage_view_model_camera_test.dart`:
  - Test that `AppLifecycleState.inactive` while `CameraServiceStatus.initializing` does not abort `initialize()` or suppress `permanentlyDenied`.
- `test/concert_screen_mic_test.dart`:
  - Test that tapping `mic_toggle_button` when permission is denied shows the `mic_permission_snackbar` with a `'Settings'` action.
- Verification: `flutter test` → all pass.

## Done criteria

- [ ] `dart analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with all existing + new tests passing
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `plans/README.md` status row for Plan 011 updated to `DONE`

## STOP conditions

- The code at the locations in "Current state" doesn't match the excerpts.
- Any existing test in `test/concert_stage_view_model_camera_test.dart` or `test/concert_screen_camera_test.dart` fails after updating `handleAppLifecycle`.
- A step's verification fails twice after a reasonable fix attempt.

## Maintenance notes

- `ConcertStageViewModel.openCameraSettings()` delegates to `openAppSettings()` from `permission_handler`, which opens the OS app-level settings screen for both camera and microphone permissions.
