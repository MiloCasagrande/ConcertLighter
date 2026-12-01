# Plan 001: Scope tilt updates and isolate UI rebuilds from sensor stream

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat f49ccdb..HEAD -- lib/ui/features/concert_stage/views/concert_screen.dart lib/ui/features/concert_stage/views/camera_background_widget.dart lib/ui/features/customizer/views/customizer_sheet.dart`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P1
- **Effort**: S
- **Risk**: LOW
- **Depends on**: none
- **Category**: perf
- **Planned at**: commit `f49ccdb`, 2026-10-30

## Why this matters

The device accelerometer outputs continuous tilt updates at 60Hz. Currently, `tilt` is included in the root `_StageLayoutState` selector of `ConcertScreen`, which causes the entire `Scaffold`, `SafeArea`, all top-bar `IconButton`s, gesture recognizers, and the `CameraBackgroundWidget` to rebuild 60 times per second. Furthermore, `CustomizerSheet` uses `context.watch<ConcertStageViewModel>()`, which forces its expensive `BackdropFilter` (16px gaussian blur) to re-execute and repaint continuously while open whenever the user moves the phone. Isolating `tilt` so only the flame, ambient glow, and lighter body re-render on sensor events eliminates hundreds of unnecessary widget rebuilds per second, reducing CPU/GPU overhead and preserving battery during concerts.

## Current state

- `lib/ui/features/concert_stage/views/concert_screen.dart` — root stage view; `_StageLayoutState` (lines 140–148) bundles `tilt: m.tilt` into the root selector that wraps the entire screen scaffold:
  ```dart
  // lib/ui/features/concert_stage/views/concert_screen.dart:139-148
  return Selector<ConcertStageViewModel, _StageLayoutState>(
    selector: (_, m) => _StageLayoutState(
      skin: m.activeSkin,
      profile: m.activeProfile,
      isIgnited: m.isIgnited,
      isLidOpen: m.isLidOpen,
      isCameraBackgroundEnabled: m.isCameraBackgroundEnabled,
      flickerIntensity: m.flickerIntensity,
      tilt: m.tilt,
    ),
  ```
- `lib/ui/features/concert_stage/views/camera_background_widget.dart` — video pass-through widget; listens to the entire ViewModel unconditionally on line 41 without a selector:
  ```dart
  // lib/ui/features/concert_stage/views/camera_background_widget.dart:39-44
  if (isEnabled == null || status == null || controller == null) {
    try {
      vm = Provider.of<ConcertStageViewModel>(context, listen: true);
    } catch (_) {}
  }
  ```
- `lib/ui/features/customizer/views/customizer_sheet.dart` — bottom settings drawer; listens to the entire ViewModel on line 78, re-running the 16px `BackdropFilter` on every sensor tick:
  ```dart
  // lib/ui/features/customizer/views/customizer_sheet.dart:77-79
  @override
  Widget build(BuildContext context) {
    final state = context.watch<ConcertStageViewModel>();
  ```

## Commands you will need

| Purpose   | Command                  | Expected on success |
|-----------|--------------------------|---------------------|
| Analyze   | `dart analyze`           | `No issues found!`  |
| Test      | `flutter test`           | All tests pass      |

## Scope

**In scope**:
- `lib/ui/features/concert_stage/views/concert_screen.dart`
- `lib/ui/features/concert_stage/views/camera_background_widget.dart`
- `lib/ui/features/customizer/views/customizer_sheet.dart`
- `test/concert_screen_test.dart`
- `test/camera_background_widget_test.dart`
- `test/customizer_test.dart`

**Out of scope**:
- Shaders in `assets/shaders/`
- Physics and math in `lib/data/services/sensor_service.dart`
- ViewModel business logic in `ConcertStageViewModel`

## Git workflow

- Branch: `perf/scope-tilt-rebuilds` (or directly on working branch if directed)
- Commit style: `perf: scope tilt selectors and isolate customizer from sensor stream`

## Steps

### Step 1: Remove `tilt` from `_StageLayoutState` in `concert_screen.dart` and wrap only tilt-dependent widgets in scoped selectors

1. In `lib/ui/features/concert_stage/views/concert_screen.dart`:
   - Remove `final Offset tilt;` from `_StageLayoutState` and its constructor / `operator ==` / `hashCode`.
   - Update the root `Selector<ConcertStageViewModel, _StageLayoutState>` selector function to no longer read `m.tilt`.
   - For `AmbientGlowWidget`, wrap it in a `Selector<ConcertStageViewModel, ({FlameProfile profile, bool isIgnited, Offset tilt})>` so only it rebuilds when tilt changes.
   - For the flame and lighter assembly inside `AnimatedBuilder`, wrap the `Positioned` `FlameWidget` and `LighterBodyWidget` with a `Selector<ConcertStageViewModel, ({Offset tilt, double intensity})>` (or pass a dedicated tilt selector) so the root `Scaffold`, top action bar, and `CameraBackgroundWidget` do NOT rebuild when the user tilts the phone.

**Verify**: `dart analyze` → `No issues found!` and `flutter test test/concert_screen_test.dart` → All pass.

### Step 2: Use scoped selector in `CameraBackgroundWidget`

1. In `lib/ui/features/concert_stage/views/camera_background_widget.dart`:
   - Instead of `Provider.of<ConcertStageViewModel>(context, listen: true)`, select only the properties the camera widget actually needs: `isCameraBackgroundEnabled`, `cameraStatus`, and `cameraController`.
   - When parameters `isEnabled`, `status`, `controller` are not provided, read them via `context.select<ConcertStageViewModel, ...>` or wrap the body in a `Selector<ConcertStageViewModel, _CameraWidgetState>`.
   - Replace `MediaQuery.of(context).orientation == Orientation.landscape` with `MediaQuery.orientationOf(context) == Orientation.landscape` for selective listening.

**Verify**: `dart analyze` → `No issues found!` and `flutter test test/camera_background_widget_test.dart` → All pass.

### Step 3: Prevent `CustomizerSheet` from rebuilding on tilt

1. In `lib/ui/features/customizer/views/customizer_sheet.dart`:
   - Replace `final state = context.watch<ConcertStageViewModel>();` with a scoped `Selector<ConcertStageViewModel, _CustomizerState>` (or read values using `context.select`).
   - `_CustomizerState` must only select:
     - `zoom`
     - `activeSkin`
     - `allSkins`
     - `activeProfile`
     - `allProfiles`
     - `isCustomProfileActive`
     - `customFlameColor`
     - `isCameraBackgroundEnabled`
   - Explicitly ensure `tilt` and `flickerIntensity` are NOT in `_CustomizerState`.
   - Call methods via `context.read<ConcertStageViewModel>()`.

**Verify**: `dart analyze` → `No issues found!` and `flutter test test/customizer_test.dart` → All pass.

## Test plan

- In `test/concert_screen_test.dart`:
  - Verify that invoking `vm.setManualTilt(0.5, 0.5)` updates the flame position and ambient glow tilt without triggering rebuilds of the top action bar or bottom tip label.
- In `test/customizer_test.dart`:
  - Verify that invoking `vm.setManualTilt(0.8, -0.2)` while `CustomizerSheet` is mounted does not rebuild the sheet or its chips.
- Verification command: `flutter test` → All 143 tests pass.

## Done criteria

- [ ] `dart analyze` exits with 0 issues.
- [ ] `flutter test` exits with all 143+ tests passing.
- [ ] `_StageLayoutState` in `concert_screen.dart` does not contain `tilt`.
- [ ] `CustomizerSheet` does not call `context.watch<ConcertStageViewModel>()`.
- [ ] `CameraBackgroundWidget` does not rebuild on accelerometer tilt events.
- [ ] `plans/README.md` status row updated to DONE.

## STOP conditions

- If `AmbientGlowWidget` or `FlameWidget` ceases to visually tilt in response to `setManualTilt`.
- If widget tests in `test/concert_screen_test.dart` fail due to missing context providers.

## Maintenance notes

- Any future stage widgets added to `ConcertScreen` that need continuous animation or sensor data should be wrapped in their own scoped `Selector` or `ListenableBuilder` to prevent root Scaffold churn.
