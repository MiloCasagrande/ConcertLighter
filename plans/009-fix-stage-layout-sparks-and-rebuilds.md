# Plan 009: Fix Stage Layout State Equality, Spark Origins, and Scoped UI Rebuilds

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md` — unless a reviewer dispatched you and told you they
> maintain the index.
>
> **Drift check (run first)**: `git diff --stat abae4d4..HEAD -- lib/ui/features/concert_stage/views/concert_screen.dart lib/ui/features/concert_stage/views/lighter_body_widget.dart lib/ui/core/lighter_lighting_overlay.dart lib/ui/core/ambient_glow_widget.dart lib/data/services/sensor_service.dart`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P1
- **Effort**: S
- **Risk**: LOW
- **Depends on**: none
- **Category**: bug / perf / tech-debt
- **Planned at**: commit `abae4d4`, 2026-11-04

## Why this matters

Currently, four UI/rendering defects degrade visual responsiveness and waste CPU/GPU cycles:
1. `_StageLayoutState.operator ==` in `ConcertScreen` compares `profile.id == other.profile.id`, while `FlameProfile.fromCustomColor` always assigns the constant `id: 'flame_custom'`. When the custom profile is already selected and the user picks a new custom color in `CustomizerSheet`, the outer `Selector` treats the state as unchanged and suppresses rebuilding `FlameWidget`, `LighterBodyWidget`, and the top-bar ignite button (leaving them stuck on the old custom color). Meanwhile, `flickerIntensity` is included in `_StageLayoutState` even though it is never used in the outer builder.
2. `SensorService` emits raw accelerometer micro-noise at 50–100 Hz with no deadband, and `ConcertScreen`'s three inner `Selector`s (`FlameWidget`, `LighterBodyWidget`, `_StageAmbientGlow`) select `vm.tilt` unconditionally even when `isIgnited == false`, rebuilding the entire lighter widget subtree 50–100 times/sec when extinguished or stationary.
3. `LighterLightingOverlay` constructs `_SparksPainter(sparks: List.unmodifiable(_sparks), ...)` on every 60–120 FPS frame, causing `_SparksPainter.shouldRepaint` (`oldDelegate.sparks != sparks`) to return `true` on every frame because `List.unmodifiable` allocates a new wrapper instance without value equality. Additionally, `LighterBodyWidget._handleTap()` triggers flint sparks even when tapping an ignited lighter to extinguish it, and `triggerSparks()` spawns Utility Wand sparks at `(0.65, 0.20)` in empty air instead of at its nozzle (`0.50, 0.08`).
4. `_StageAmbientGlow` subclasses `AmbientGlowWidget` with dummy transparent colors, overrides `Object.runtimeType => AmbientGlowWidget`, and copy-pastes `AmbientGlowWidget.build`, while `ConcertScreen` has an identical `else if (utility)` / `else` sizing branch and a hardcoded `const lidOpacity = 1.0` with dead opacity branches in `LighterBodyWidget`.

## Current state

- `lib/ui/features/concert_stage/views/concert_screen.dart` — main stage view, `_StageLayoutState` selector model (lines 140–150, 430–476), redundant `utility`/`bic` sizing branch (lines 184–194), hardcoded `const lidOpacity = 1.0` (line 262), and `_StageAmbientGlow` (lines 479–532):
  ```dart
  // lib/ui/features/concert_stage/views/concert_screen.dart:184-194
                  } else if (skin.bodyType == LighterBodyType.utility) {
                    bodyWidth = isCloseUp ? 190.0 : 140.0;
                    bodyHeight = isCloseUp ? 420.0 : 280.0;
                    lighterTop =
                        isCloseUp ? screenHeight * 0.56 : screenHeight * 0.44;
                  } else {
                    bodyWidth = isCloseUp ? 190.0 : 140.0;
                    bodyHeight = isCloseUp ? 420.0 : 280.0;
                    lighterTop =
                        isCloseUp ? screenHeight * 0.56 : screenHeight * 0.44;
                  }
  ```
  ```dart
  // lib/ui/features/concert_stage/views/concert_screen.dart:452-475
    @override
    bool operator ==(Object other) =>
        identical(this, other) ||
        other is _StageLayoutState &&
            skin.id == other.skin.id &&
            profile.id == other.profile.id &&
            isIgnited == other.isIgnited &&
            isLidOpen == other.isLidOpen &&
            isCameraBackgroundEnabled == other.isCameraBackgroundEnabled &&
            isMicBlowoutEnabled == other.isMicBlowoutEnabled &&
            isSoundEnabled == other.isSoundEnabled &&
            flickerIntensity == other.flickerIntensity;
  ```
- `lib/ui/features/concert_stage/views/lighter_body_widget.dart` — renders lighter body images and handles tap/vertical drag (lines 68–126):
  ```dart
  // lib/ui/features/concert_stage/views/lighter_body_widget.dart:71-78
    void _handleTap() {
      if (widget.skin.hasLid && !widget.isLidOpen) {
        widget.onFlickLid?.call();
      } else {
        _overlayKey.currentState?.triggerSparks();
        widget.onFlickWheel?.call();
      }
    }
  ```
- `lib/ui/core/lighter_lighting_overlay.dart` — 2.5D lighting overlay and spark particle painter (lines 86–109, 180–224):
  ```dart
  // lib/ui/core/lighter_lighting_overlay.dart:87-91
    void triggerSparks() {
      _sparks.clear();
      final originX = widget.skin.bodyType == LighterBodyType.zippo ? 0.72 : 0.65;
      final originY = widget.skin.bodyType == LighterBodyType.zippo ? 0.30 : 0.20;
  ```
- `lib/ui/core/ambient_glow_widget.dart` — stage ambient radial glow widget (lines 1–42).
- `lib/data/services/sensor_service.dart` — accelerometer filter and `SensorService` stream emitter (lines 130–155).

## Commands you will need

| Purpose | Command | Expected on success |
|---------|---------|---------------------|
| Analyze | `dart analyze` | `No issues found!` |
| Unit & Widget Tests | `flutter test` | All tests pass |
| Targeted Tests | `flutter test test/concert_screen_test.dart test/lighter_body_test.dart test/sensor_filter_test.dart` | All tests pass |

## Scope

**In scope** (the only files you should modify):
- `lib/ui/features/concert_stage/views/concert_screen.dart`
- `lib/ui/features/concert_stage/views/lighter_body_widget.dart`
- `lib/ui/core/lighter_lighting_overlay.dart`
- `lib/ui/core/ambient_glow_widget.dart`
- `lib/data/services/sensor_service.dart`
- `test/concert_screen_test.dart`
- `test/lighter_body_test.dart`
- `plans/README.md`

**Out of scope** (do NOT touch):
- `assets/shaders/flame.frag`
- `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart` (covered by Plans 010, 011, and 014)

## Git workflow

- Branch: `fix/009-stage-layout-sparks-and-rebuilds`
- Commit per logical step; message style: conventional commits (`fix: ...`, `perf: ...`, `refactor: ...`).
- Do NOT push unless instructed.

## Steps

### Step 1: Fix `_StageLayoutState` custom color equality, remove unused `flickerIntensity`, and clean up `_StageAmbientGlow` and dead `lidOpacity`

1. In `lib/ui/core/ambient_glow_widget.dart`:
   - Add `key: const Key('ambient_glow_container')` to the `Container` at line 22 so `AmbientGlowWidget` directly owns the key used by widget tests.
2. In `lib/ui/features/concert_stage/views/concert_screen.dart`:
   - Collapse the duplicate `else if (skin.bodyType == LighterBodyType.utility)` and `else` sizing blocks (lines 184–194) into a single `else` block.
   - Remove `const lidOpacity = 1.0;` (line 262) and stop passing `lidOpacity` to `LighterBodyWidget` (line 306).
   - Remove `flickerIntensity` from `_StageLayoutState` (constructor, field, `Selector` mapping at line 149, `operator ==`, and `hashCode`).
   - In `_StageLayoutState.operator ==` and `hashCode`, include `profile.mainBodyColor`, `profile.rootBaseColor`, `profile.innerCoreColor`, and `profile.outerHaloColor` alongside `profile.id` so updating a custom color via `FlameProfile.fromCustomColor` triggers a rebuild of `FlameWidget`, `LighterBodyWidget`, and the top-bar ignite button.
   - Replace `_StageAmbientGlow extends AmbientGlowWidget` (and its `Type get runtimeType => AmbientGlowWidget` override) with a clean `StatelessWidget` that wraps `Selector<ConcertStageViewModel, ({FlameProfile profile, bool isIgnited, Offset tilt})>` and returns `AmbientGlowWidget(profile: glowState.profile, isIgnited: glowState.isIgnited, tilt: glowState.tilt)`.
3. In `lib/ui/features/concert_stage/views/lighter_body_widget.dart`:
   - Remove the unused `lidOpacity` field and constructor parameter (lines 15, 25), and simplify `_buildPhotorealSkin()` (lines 87–124) to render the open or closed image directly for `skin.hasLid` (`Image.asset(widget.isLidOpen ? widget.skin.assetPath! : widget.skin.closedAssetPath!, ...)`).

**Verify**: `dart analyze && flutter test test/concert_screen_test.dart test/lighter_body_test.dart` → `No issues found!` and all tests pass.

### Step 2: Guard flint sparks on extinguish, fix Utility Wand spark origin, and eliminate per-frame `_SparksPainter` allocations

1. In `lib/ui/features/concert_stage/views/lighter_body_widget.dart`:
   - In `_handleTap()` (lines 71–78), only call `_overlayKey.currentState?.triggerSparks()` when `!widget.isIgnited` (so tapping an already-ignited lighter to extinguish it does not emit sparks).
2. In `lib/ui/core/lighter_lighting_overlay.dart`:
   - In `triggerSparks()` (lines 87–91), compute `originX` and `originY` per `LighterBodyType`:
     - `LighterBodyType.zippo`: `originX = 0.72`, `originY = 0.30`
     - `LighterBodyType.utility`: `originX = widget.skin.wickAnchorRatio.dx` (`0.50`), `originY = widget.skin.wickAnchorRatio.dy` (`0.08`)
     - `LighterBodyType.bic`: `originX = 0.65`, `originY = 0.20`
   - In `initState()` (lines 55–66), remove `setState` from `_sparkController.addListener` (since `AnimatedBuilder` already listens to `_sparkController`), update particles in the listener, and add a status listener on `_sparkController` to call `_sparks.clear()` when `status == AnimationStatus.completed`.
   - Pass `_sparks` directly (without `List.unmodifiable(_sparks)`) to `_SparksPainter`, and in `_SparksPainter.shouldRepaint`, return `oldDelegate.sparkProgress != sparkProgress || (_sparks.isNotEmpty && oldDelegate.sparks.isNotEmpty)`. Only include the `CustomPaint` child in the `Stack` when `_sparks.isNotEmpty && _sparkController.isAnimating`.

**Verify**: `dart analyze && flutter test test/lighter_body_test.dart` → `No issues found!` and all tests pass.

### Step 3: Gate stage `tilt` selectors on `isIgnited` and add accelerometer deadband in `SensorService`

1. In `lib/data/services/sensor_service.dart`:
   - Track `Offset _lastEmittedTilt = Offset.zero;` in `SensorService`.
   - In `_initSensorStream()` (line 137), only emit `_tiltController.add(_filter.currentTilt)` when `(_filter.currentTilt - _lastEmittedTilt).distanceSquared > 1e-6`, updating `_lastEmittedTilt = _filter.currentTilt`. Also update `_lastEmittedTilt = _filter.currentTilt` in `setManualTilt()` and `resetToSensors()`.
2. In `lib/ui/features/concert_stage/views/concert_screen.dart`:
   - In the three inner `Selector`s for `FlameWidget` (line 272), `LighterBodyWidget` (line 295), and `_StageAmbientGlow` (line 503), select `tilt: m.isIgnited ? m.tilt : Offset.zero` so accelerometer events do not rebuild stage widgets while the lighter is extinguished.

**Verify**: `dart analyze && flutter test` → `No issues found!` and all tests pass.

## Test plan

- In `test/concert_screen_test.dart`:
  - Add a widget test verifying that calling `vm.updateCustomColor(const Color(0xFF00FF00))` followed by `vm.updateCustomColor(const Color(0xFFFF00FF))` updates `FlameWidget.profile.mainBodyColor` on `ConcertScreen` on both calls.
  - Add a widget test verifying that sensor tilt updates while `vm.isIgnited == false` do not rebuild `LighterBodyWidget`.
- In `test/lighter_body_test.dart`:
  - Add a widget test verifying that tapping `LighterBodyWidget` when `isIgnited: false` triggers sparks, whereas tapping when `isIgnited: true` invokes `onFlickWheel` without triggering sparks.
- Verification: `flutter test` → all pass.

## Done criteria

- [ ] `dart analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with all existing + new tests passing
- [ ] `grep -rn "runtimeType => AmbientGlowWidget" lib/` returns no matches
- [ ] `grep -rn "lidOpacity" lib/` returns no matches
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `plans/README.md` status row for Plan 009 updated to `DONE`

## STOP conditions

- The code at the locations in "Current state" doesn't match the excerpts.
- Removing `runtimeType => AmbientGlowWidget` breaks `find.byType(AmbientGlowWidget)` in `test/concert_screen_test.dart` (ensure `_StageAmbientGlow` returns a real `AmbientGlowWidget` instance).
- A step's verification fails twice after a reasonable fix attempt.

## Maintenance notes

- `_StageLayoutState` intentionally compares all 4 color channels of `FlameProfile` alongside `profile.id` because custom colors share the `'flame_custom'` ID.
- Plan 014 will later add `flickerSpeed` and `windJerk` uniforms to `FlameWidget`/`FlamePainter`; keep the inner `Selector` for `FlameWidget` clean so Plan 014 can extend its record type directly.
