# Plan 003: Purge dead image assets, unused use-case stub, and duplicate test suites

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat f49ccdb..HEAD -- pubspec.yaml lib/domain/models/lighter_skin.dart lib/domain/use_cases/generate_custom_flame_profile.dart test/color_history_service_test.dart test/lighter_state_custom_color_test.dart`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P2
- **Effort**: S
- **Risk**: LOW
- **Depends on**: none
- **Category**: tech-debt
- **Planned at**: commit `f49ccdb`, 2026-10-30

## Why this matters

The repository currently bundles ~1.56 MB of unreferenced raster assets (`assets/images/lighter_zippo.png` at 814 KB and `assets/images/lighter_zippo_closed.png` at 748 KB). `lighter_zippo.png` is an obsolete monolithic asset replaced when Zippo was split into body and lid components. `lighter_zippo_closed.png` was stored in a `closedImageAssetPath` field in `LighterSkin` but is never rendered anywhere in the application. Removing these reduces app download size and asset compilation overhead by ~50%. In addition, `GenerateCustomFlameProfileUseCase` is an unused stub, and legacy test files from before the layered architecture refactor duplicate modern tests under `test/data/` and `test/concert_stage_view_model_test.dart`.

## Current state

- `assets/images/lighter_zippo.png` (814 KB) — unreferenced obsolete asset; declared in `pubspec.yaml:28`.
- `assets/images/lighter_zippo_closed.png` (748 KB) — declared in `pubspec.yaml:31` and stored in `LighterSkin.closedImageAssetPath` (`lib/domain/models/lighter_skin.dart:15, 31, 64`), but never rendered in `LighterBodyWidget` or anywhere else.
- `lib/domain/use_cases/generate_custom_flame_profile.dart` — dead code; 0 references across `lib/` and `test/`.
- `test/color_history_service_test.dart` and `test/lighter_state_custom_color_test.dart` — redundant legacy test files using old naming conventions; all cases are already covered by `test/data/color_history_repository_test.dart` and `test/concert_stage_view_model_test.dart`.

## Commands you will need

| Purpose   | Command                  | Expected on success |
|-----------|--------------------------|---------------------|
| Analyze   | `dart analyze`           | `No issues found!`  |
| Test      | `flutter test`           | All tests pass      |

## Scope

**In scope**:
- `pubspec.yaml`
- `assets/images/lighter_zippo.png` (delete)
- `assets/images/lighter_zippo_closed.png` (delete)
- `lib/domain/models/lighter_skin.dart`
- `lib/domain/use_cases/generate_custom_flame_profile.dart` (delete)
- `test/color_history_service_test.dart` (delete)
- `test/lighter_state_custom_color_test.dart` (delete)

**Out of scope**:
- Active assets: `assets/images/lighter_bic.png`, `assets/images/lighter_zippo_body.png`, `assets/images/lighter_zippo_lid.png`
- Core domain models or repositories

## Git workflow

- Branch: `chore/purge-dead-assets-and-code`
- Commit style: `chore: purge unreferenced assets, unused use case, and duplicate tests`

## Steps

### Step 1: Remove unreferenced images and update `pubspec.yaml` and `lighter_skin.dart`

1. Delete `assets/images/lighter_zippo.png` and `assets/images/lighter_zippo_closed.png`.
2. In `pubspec.yaml`:
   - Remove `- assets/images/lighter_zippo.png`
   - Remove `- assets/images/lighter_zippo_closed.png`
3. In `lib/domain/models/lighter_skin.dart`:
   - Remove `final String? closedImageAssetPath;`
   - Remove `this.closedImageAssetPath,` parameter from constructor
   - Remove `closedImageAssetPath: 'assets/images/lighter_zippo_closed.png',` from `skin_zippo_photoreal`.

**Verify**: `flutter pub get` and `dart analyze` → `No issues found!`.

### Step 2: Delete dead `GenerateCustomFlameProfileUseCase`

1. Delete `lib/domain/use_cases/generate_custom_flame_profile.dart`.
2. Check if the directory `lib/domain/use_cases/` is now empty; if so, remove it.

**Verify**: `dart analyze` → `No issues found!`.

### Step 3: Remove duplicate legacy test suites

1. Confirm that all test coverage for `DefaultColorHistoryRepository` exists in `test/data/color_history_repository_test.dart`.
2. Confirm that all test coverage for `ConcertStageViewModel` custom color exists in `test/concert_stage_view_model_test.dart`.
3. Delete `test/color_history_service_test.dart` and `test/lighter_state_custom_color_test.dart`.

**Verify**: `flutter test` → All tests pass with 0 failures.

## Test plan

- Run `flutter test` to ensure that removing `closedImageAssetPath` and the obsolete use case did not break any widget or model tests.
- Verify `git status` shows clean deletions and no unresolved imports.

## Done criteria

- [ ] `assets/images/lighter_zippo.png` and `assets/images/lighter_zippo_closed.png` are deleted from disk and removed from `pubspec.yaml`.
- [ ] `closedImageAssetPath` is removed from `LighterSkin`.
- [ ] `lib/domain/use_cases/generate_custom_flame_profile.dart` is deleted.
- [ ] `test/color_history_service_test.dart` and `test/lighter_state_custom_color_test.dart` are deleted.
- [ ] `dart analyze` exits with 0 issues.
- [ ] `flutter test` passes.
- [ ] App assets payload is reduced by ~1.56 MB.
- [ ] `plans/README.md` status row updated to DONE.

## STOP conditions

- If any active widget or test relies on `closedImageAssetPath`.
- If `pub get` fails to locate referenced assets.
