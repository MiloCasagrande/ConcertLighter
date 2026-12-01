# Plan 005: Update README and specifications to match current architecture

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat f49ccdb..HEAD -- README.md docs/PRODUCT_SPECIFICATION.md`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P3
- **Effort**: S
- **Risk**: LOW
- **Depends on**: plans/003-purge-dead-assets-and-code.md
- **Category**: docs
- **Planned at**: commit `f49ccdb`, 2026-10-30

## Why this matters

The project recently completed major refactoring into a clean layered MVVM architecture (`lib/data/`, `lib/domain/`, `lib/ui/`) and added a live video pass-through camera background feature. However, `README.md` and `docs/PRODUCT_SPECIFICATION.md` still document pre-refactor directory paths (`lib/models/`, `lib/services/`, `lib/widgets/`), state that no camera permissions are ever requested, omit the camera pass-through feature, and describe "Utility Wand" as an active skin when only Bic and Zippo are bundled. Updating the documentation ensures new developers and AI assistants have an accurate map of the project.

## Current state

- `README.md:132-150` — describes obsolete directories:
  ```
  lib/
  ├── main.dart
  ├── models/
  ├── services/
  ├── widgets/
  └── screens/
  ```
- `README.md:118-128` — table of controls omits the camera background toggle and double-tap zoom gestures.
- `docs/PRODUCT_SPECIFICATION.md:37` — states: `"Permissions: No sensitive permissions (Location, Camera, etc.). Use only the accelerometer/gyroscope."`, which contradicts the user-facing camera background feature.

## Commands you will need

| Purpose   | Command                  | Expected on success |
|-----------|--------------------------|---------------------|
| Check git | `git status`             | clean working tree  |
| Markdown  | `markdownlint README.md` | (if installed)      |

## Scope

**In scope**:
- `README.md`
- `docs/PRODUCT_SPECIFICATION.md`

**Out of scope**:
- Any Dart code in `lib/` or `test/`
- Shaders or assets

## Git workflow

- Branch: `docs/update-readme-and-specs`
- Commit style: `docs: update project structure, gestures, and permission specs in README and docs`

## Steps

### Step 1: Update `README.md` project tree and feature list

1. In `README.md`:
   - Replace the outdated `lib/` tree with the current layered architecture:
     ```
     lib/
     ├── main.dart                      # App entry point, dependency injection & provider graph
     ├── data/
     │   ├── repositories/              # Skin, profile, and color history repository implementations
     │   └── services/                  # Accelerometer filter, haptics, color storage, and camera service
     ├── domain/
     │   ├── models/                    # Immutable domain entities (LighterSkin, FlameProfile, LighterZoom)
     └── ui/
         ├── core/                      # Flame GLSL painter/widget, ambient glow, lighting overlay
         └── features/
             ├── concert_stage/         # Main stage view, lighter body, camera background & view model
             └── customizer/            # Frosted drawer, radial color dial, adaptive dialogs
     ```
   - In "Features", add the Pass-Through Camera Stage background with dark vignette contrast overlay.
   - In "In-App Controls & Gestures", add:
     - **Zoom Toggle**: Double-tap screen or use View chips in customizer.
     - **Camera Background**: Tap the video camera button in top action bar or toggle in customizer.
   - Mention the dependency upgrade automation script `scripts/update-dependencies.sh`.

### Step 2: Update `docs/PRODUCT_SPECIFICATION.md`

1. In `docs/PRODUCT_SPECIFICATION.md`:
   - Update Section 1 / Features to document the optional camera pass-through feature.
   - In "Technical Constraints / Permissions", update the camera permission description to clarify that camera access is optional and used solely for the local live venue pass-through background with zero network transmission.

## Test plan

- Review markdown rendering and verify all links and documented file paths exist in the repository.

## Done criteria

- [ ] `README.md` accurately reflects the layered architecture in `lib/`.
- [ ] All active gestures and camera background controls are documented.
- [ ] `PRODUCT_SPECIFICATION.md` accurately documents optional camera permission.
- [ ] `plans/README.md` status row updated to DONE.

## STOP conditions

- If documented paths do not match actual repository files.
