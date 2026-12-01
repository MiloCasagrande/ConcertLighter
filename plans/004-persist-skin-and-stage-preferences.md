# Plan 004: Persist lighter skin, profile, zoom, and camera preferences

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat f49ccdb..HEAD -- lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart lib/main.dart`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P2
- **Effort**: M
- **Risk**: LOW
- **Depends on**: plans/001-scope-tilt-rebuilds.md
- **Category**: tech-debt
- **Planned at**: commit `f49ccdb`, 2026-10-30

## Why this matters

Currently, only custom flame color is persisted in `SharedPreferences`. When a user customizes their lighter on Android or iOS (e.g. switching to the Zippo body, selecting Naphtha or Synthwave flame profile, zooming in to close-up, or enabling camera pass-through), all selections are completely lost when the app process is closed. Reopening the app always resets to the default Bic lighter, classic orange flame, and camera off. Persisting these user preferences across sessions delivers a seamless, personalized experience without requiring repetitive reconfiguration.

## Current state

- `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart:213-228` — only loads and persists custom color and recent colors via `ColorHistoryRepository`:
  ```dart
  Future<void> loadCustomColorPreferences() async {
    final saved = await _colorHistoryRepository.getSavedCustomColor();
    final recents = await _colorHistoryRepository.getRecentColors();
    if (saved != null) _customFlameColor = saved;
    _recentFlameColors = recents;
    notifyListeners();
  }
  ```
- `selectSkin(...)` (line 192), `selectProfile(...)` (line 203), `setZoom(...)` (line 176), and `toggleCameraBackground(...)` (line 235) modify in-memory state and notify listeners, but do not write to persistent storage.
- `lib/main.dart:51-63` parses URL query parameters (`?skin=...`, `?profile=...`) for web overrides, but has no persistent storage fallback for mobile platforms.

## Commands you will need

| Purpose   | Command                  | Expected on success |
|-----------|--------------------------|---------------------|
| Analyze   | `dart analyze`           | `No issues found!`  |
| Test      | `flutter test`           | All tests pass      |

## Scope

**In scope**:
- `lib/data/services/preferences_storage_service.dart` (create)
- `lib/data/repositories/stage_preferences_repository.dart` (create)
- `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart`
- `lib/main.dart`
- `test/data/stage_preferences_repository_test.dart` (create)
- `test/concert_stage_view_model_test.dart`

**Out of scope**:
- Shaders and rendering widgets
- Sensor filtering math

## Git workflow

- Branch: `feat/persist-stage-preferences`
- Commit style: `feat: persist skin, flame profile, zoom, and camera preferences across app restarts`

## Steps

### Step 1: Create `StagePreferencesRepository` and unit tests

1. Create `lib/data/repositories/stage_preferences_repository.dart`:
   - Define interface `StagePreferencesRepository`:
     - `Future<String?> getSavedSkinId();`
     - `Future<void> saveSkinId(String id);`
     - `Future<String?> getSavedProfileId();`
     - `Future<void> saveProfileId(String id);`
     - `Future<String?> getSavedZoom();`
     - `Future<void> saveZoom(String zoomName);`
     - `Future<bool?> getSavedCameraEnabled();`
     - `Future<void> saveCameraEnabled(bool enabled);`
   - Implement `DefaultStagePreferencesRepository` with `SharedPreferences` (or an injected key-value storage service).
2. Create `test/data/stage_preferences_repository_test.dart`:
   - Verify reading and writing all keys with `SharedPreferences.setMockInitialValues({})`.

**Verify**: `dart analyze` → `No issues found!` and `flutter test test/data/stage_preferences_repository_test.dart` → All pass.

### Step 2: Inject `StagePreferencesRepository` into `ConcertStageViewModel`

1. In `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart`:
   - Add optional constructor parameter `StagePreferencesRepository? preferencesRepository`.
   - Update `loadPreferences()` (or expand `loadCustomColorPreferences()`) to restore saved skin, profile, zoom, and camera enabled flag if `initialSkin` / `initialProfile` were not explicitly provided.
   - In `selectSkin(LighterSkin skin)`: call `_preferencesRepository?.saveSkinId(skin.id)`.
   - In `selectProfile(FlameProfile profile)`: call `_preferencesRepository?.saveProfileId(profile.id)`.
   - In `setZoom(LighterZoom zoom)` and `toggleZoom()`: call `_preferencesRepository?.saveZoom(_zoom.name)`.
   - In `toggleCameraBackground()`: call `_preferencesRepository?.saveCameraEnabled(_isCameraBackgroundEnabled)`.

**Verify**: `flutter test test/concert_stage_view_model_test.dart` → All pass.

### Step 3: Wire `DefaultStagePreferencesRepository` in `main.dart`

1. In `lib/main.dart`:
   - Register `Provider<StagePreferencesRepository>` in `MultiProvider`.
   - Pass `preferencesRepository: ctx.read<StagePreferencesRepository>()` to `ConcertStageViewModel`.
   - Maintain query parameter precedence: URL query parameters (`?skin=...`) override saved preferences on Web.

**Verify**: `dart analyze` → `No issues found!` and `flutter test` → All tests pass.

## Test plan

- Test that selecting a skin, flame profile, and zoom level calls the repository's save methods.
- Test that initializing `ConcertStageViewModel` and awaiting `loadPreferences()` correctly restores the saved skin and zoom level.
- Test that explicit `initialSkin` from query parameters overrides any saved preference.
- Verification command: `flutter test` → All tests pass.

## Done criteria

- [ ] `StagePreferencesRepository` implemented and covered by unit tests.
- [ ] Skin, profile, zoom, and camera preferences persist to `SharedPreferences`.
- [ ] Web URL query parameters continue to work with top priority.
- [ ] `dart analyze` reports 0 issues.
- [ ] `flutter test` passes.
- [ ] `plans/README.md` status row updated to DONE.

## STOP conditions

- If `loadPreferences` causes a noticeable frame stutter during app startup.
