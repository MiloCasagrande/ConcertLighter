# Plan 012: Consolidate Test Helpers, Expand Test Coverage, and Clean Up Repo Tooling & Lints

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md` — unless a reviewer dispatched you and told you they
> maintain the index.
>
> **Drift check (run first)**: `git diff --stat abae4d4..HEAD -- .gitignore analysis_options.yaml android/app/src/main/AndroidManifest.xml scripts/update-dependencies.sh scripts/generate_audio_assets.py lib/data/services/color_storage_service.dart test/lighter_body_test.dart`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P2
- **Effort**: S
- **Risk**: LOW
- **Depends on**: plans/009-fix-stage-layout-sparks-and-rebuilds.md, plans/010-harden-breath-and-audio-services.md, plans/011-lifecycle-preferences-and-permission-guards.md
- **Category**: tests / dx / security / tech-debt
- **Planned at**: commit `abae4d4`, 2026-11-04

## Why this matters

Several test-suite gaps and repository hygiene issues slow down development and risk silent regressions:
1. **Missing Utility Wand & `ColorStorageService` Tests**: `test/lighter_body_test.dart` duplicates identical Bic and Zippo widget tests twice (`renders Classic skin` vs `renders Photoreal HD Bic skin`) while `skin_wand` (`LighterBodyType.utility`) has zero widget tests in `test/lighter_body_test.dart` or `test/concert_screen_test.dart`. Meanwhile, `SharedPreferencesColorStorageService` (`lib/data/services/color_storage_service.dart`) has no unit tests for its `recent_flame_colors` serialization or malformed integer filtering.
2. **Duplicated Test Doubles**: `_FakeColorHistoryRepository`, `_FakeSensorService`, and `_FakeHapticService` are copy-pasted across 4 test files (`test/concert_stage_view_model_test.dart`, `test/concert_stage_view_model_camera_test.dart`, `test/concert_screen_camera_test.dart`, `test/concert_screen_mic_test.dart`).
3. **Tracked Generated Files & Incomplete Audio Generator Script**: `.flutter-plugins-dependencies` (which contains machine-specific `~/.pub-cache` paths and a header stating *"do not edit or check into version control"*) and `coverage/lcov.info` are tracked in git, and `scripts/update-dependencies.sh` stages `.flutter-plugins-dependencies`. Additionally, `scripts/generate_audio_assets.py` omits `piezo_click.mp3`.
4. **Lint & Android Hardening**: `analysis_options.yaml` omits `unawaited_futures` and `cancel_subscriptions`, and `android/app/src/main/AndroidManifest.xml` omits `android:allowBackup="false"`.

## Current state

- `test/lighter_body_test.dart` (lines 8–97) — duplicates Bic and Zippo tests and omits `skin_wand`.
- `lib/data/services/color_storage_service.dart` (lines 10–41) — `SharedPreferencesColorStorageService` with untested `int.tryParse` filtering on `recent_flame_colors`.
- `scripts/update-dependencies.sh` (lines 9, 30, 42) — checks and stages `.flutter-plugins-dependencies`.
- `scripts/generate_audio_assets.py` (lines 475–483):
  ```python
  SOUNDS = {
      'bic_ignite': build_bic_ignite,
      'zippo_ignite': build_zippo_ignite,
      'flint_strike': build_flint_strike,
      'flame_ignite': build_flame_ignite,
      'zippo_open': build_zippo_open,
      'zippo_close': build_zippo_close,
      'flame_extinguish': build_flame_extinguish,
  }
  ```
- `analysis_options.yaml` (lines 8–11):
  ```yaml
  linter:
    rules:
      prefer_const_constructors: true
      prefer_const_declarations: true
  ```
- `android/app/src/main/AndroidManifest.xml` (lines 6–9):
  ```xml
      <application
          android:label="concert_lighter"
          android:name="${applicationName}"
          android:icon="@mipmap/ic_launcher">
  ```

## Commands you will need

| Purpose | Command | Expected on success |
|---------|---------|---------------------|
| Analyze | `dart analyze` | `No issues found!` |
| All Tests | `flutter test` | All tests pass |

## Scope

**In scope** (the only files you should modify):
- `.gitignore`
- `.flutter-plugins-dependencies` (remove from git index via `git rm --cached`)
- `coverage/lcov.info` (remove from git index via `git rm --cached`)
- `analysis_options.yaml`
- `android/app/src/main/AndroidManifest.xml`
- `scripts/update-dependencies.sh`
- `scripts/generate_audio_assets.py`
- `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart` (remove dead `loadCustomColorPreferences` alias and wrap any unawaited futures if flagged by `unawaited_futures`)
- `test/test_helpers/fake_stage_services.dart` (create)
- `test/data/color_storage_service_test.dart` (create)
- `test/lighter_body_test.dart`
- `test/concert_screen_test.dart`
- `test/concert_stage_view_model_test.dart`
- `test/concert_stage_view_model_camera_test.dart`
- `test/concert_screen_camera_test.dart`
- `test/concert_screen_mic_test.dart`
- `test/customizer_custom_color_test.dart`
- `plans/README.md`

**Out of scope** (do NOT touch):
- `assets/shaders/flame.frag`
- `docs/` and `README.md` (covered by Plan 013)

## Git workflow

- Branch: `chore/012-tests-dx-and-lint-hardening`
- Commit per logical step; message style: conventional commits (`test: ...`, `chore: ...`).
- Do NOT push unless instructed.

## Steps

### Step 1: Add `color_storage_service_test.dart`, Utility Wand widget tests, and consolidate shared test fakes

1. Create `test/data/color_storage_service_test.dart`:
   - Test `readCustomColorArgb` and `writeCustomColorArgb` with `SharedPreferences.setMockInitialValues`.
   - Test `readRecentColorArgbs` and `writeRecentColorArgbs`, including resilience when `recent_flame_colors` contains malformed non-integer strings (e.g. `['4294901760', 'corrupt', '4278255360']`).
2. In `test/lighter_body_test.dart` and `test/concert_screen_test.dart`:
   - Replace the duplicated `renders Photoreal HD Bic skin` / `renders Photoreal HD Zippo skin` tests in `test/lighter_body_test.dart` with widget tests for `skin_wand` (`LighterBodyType.utility`), verifying image rendering and tap-to-ignite behavior.
   - Add a widget test in `test/concert_screen_test.dart` verifying that selecting `skin_wand` renders the Utility Wand on `ConcertScreen` in both normal and close-up zoom modes.
3. Create `test/test_helpers/fake_stage_services.dart` exporting shared `FakeColorHistoryRepository`, `FakeSensorService`, and `FakeHapticService`, and replace the private duplicate classes in `test/concert_stage_view_model_test.dart`, `test/concert_stage_view_model_camera_test.dart`, `test/concert_screen_camera_test.dart`, and `test/concert_screen_mic_test.dart`.
4. Remove the dead one-line alias `loadCustomColorPreferences()` from `ConcertStageViewModel` (`lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart:380`) and update the callers in `test/concert_stage_view_model_test.dart` and `test/customizer_custom_color_test.dart` to call `loadPreferences()`.

**Verify**: `dart analyze && flutter test` → `No issues found!` and all tests pass.

### Step 2: Untrack generated files, update `scripts/`, enable async lints, and set `android:allowBackup="false"`

1. In `.gitignore`:
   - Add `.flutter-plugins` and `.flutter-plugins-dependencies` under `# Dart & Flutter`, and add `coverage/`.
   - Run `git rm --cached .flutter-plugins-dependencies coverage/lcov.info` so git stops tracking them while keeping local files intact.
2. In `scripts/update-dependencies.sh`:
   - Remove `.flutter-plugins-dependencies` from lines 9, 30, and 42 so the script only checks and stages `pubspec.yaml` and `pubspec.lock`.
3. In `scripts/generate_audio_assets.py`:
   - Add `build_piezo_click()` (synthesizing a crisp 0.14s piezo-electric snap + soft gas catch) and register `'piezo_click': build_piezo_click` in `SOUNDS`, while removing unused `'flint_strike'` and `'flame_ignite'` from `SOUNDS` to match `pubspec.yaml`.
4. In `analysis_options.yaml`:
   - Add `unawaited_futures: true` and `cancel_subscriptions: true` under `linter.rules`, and wrap any fire-and-forget `Future` calls in `lib/` or `test/` with `unawaited(...)` if reported by `dart analyze`.
5. In `android/app/src/main/AndroidManifest.xml`:
   - Add `android:allowBackup="false"` to the `<application>` tag.

**Verify**: `dart analyze && flutter test` → `No issues found!` and all tests pass.

## Test plan

- `test/data/color_storage_service_test.dart` (new file):
  - Tests empty initial state, round-trip read/write of custom color ARGB, round-trip read/write of recent color ARGBs, and filtering of corrupt non-integer string entries.
- `test/lighter_body_test.dart` and `test/concert_screen_test.dart`:
  - Tests Utility Wand (`skin_wand`) rendering, tap-to-ignite, and close-up layout on `ConcertScreen`.
- Verification: `flutter test` → all pass.

## Done criteria

- [ ] `dart analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with all existing + new tests passing
- [ ] `git ls-files .flutter-plugins-dependencies coverage/lcov.info` returns empty output
- [ ] `grep -rn "loadCustomColorPreferences" lib/ test/` returns no matches
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `plans/README.md` status row for Plan 012 updated to `DONE`

## STOP conditions

- The code at the locations in "Current state" doesn't match the excerpts.
- Enabling `cancel_subscriptions` produces a false positive on a field subscription cancelled via a helper method that cannot be cleanly satisfied without restructuring unrelated code.
- A step's verification fails twice after a reasonable fix attempt.

## Maintenance notes

- Do NOT run `scripts/generate_audio_assets.py` during plan execution unless `ffmpeg` is installed and you intend to regenerate the MP3 binaries; updating the Python source ensures reproducibility when audio assets are next regenerated.
