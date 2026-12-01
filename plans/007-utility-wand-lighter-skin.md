# Plan 007: Utility Wand Lighter Skin

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat 77589bd..HEAD -- lib/domain/models/lighter_skin.dart lib/data/repositories/lighter_skin_repository.dart lib/ui/features/concert_stage/views/lighter_body_widget.dart`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P2
- **Effort**: S
- **Risk**: LOW
- **Depends on**: plans/003-purge-dead-assets-and-code.md
- **Category**: feature
- **Planned at**: commit `77589bd`, 2026-10-30

## Why this matters

The Utility Wand is a staple of concert lighters, offering an extended candle-lighter neck and trigger button. While `LighterBodyType.utility` was defined in domain models and promised in `README.md`, only Bic and Zippo are bundled. Adding the Utility Wand completes the lighter catalog, introduces a trigger-based interaction model, and enriches visual variety.

## Current state

- `lib/domain/models/lighter_skin.dart:3` defines `enum LighterBodyType { bic, zippo, utility }`.
- `lib/data/repositories/lighter_skin_repository.dart:18-35` defines `defaultSkins` containing only `skin_bic_black` and `skin_zippo_photoreal`.
- `lib/ui/features/concert_stage/views/lighter_body_widget.dart:30-45` only handles rendering for Bic and Zippo.

## Commands you will need

| Purpose   | Command                  | Expected on success |
|-----------|--------------------------|---------------------|
| Analyze   | `dart analyze`           | `No issues found!`  |
| Test      | `flutter test`           | All tests pass      |

## Scope

**In scope**:
- `assets/images/lighter_wand.png` (bundle high-DPI transparent asset)
- `pubspec.yaml` (declare asset)
- `lib/data/repositories/lighter_skin_repository.dart` (register `skin_wand`)
- `lib/ui/features/concert_stage/views/lighter_body_widget.dart` (render wand body and trigger hit zone)
- `test/data/lighter_skin_repository_test.dart`
- `test/lighter_body_test.dart`

**Out of scope**:
- Shaders or particle systems
- Sound engine (Plan 006 provides sound)

## Git workflow

- Branch: `feat/utility-wand-skin`
- Commit style: `feat: implement utility wand skin with elongated neck and spark trigger`

## Steps

### Step 1: Add asset and register `skin_wand`

1. Add `assets/images/lighter_wand.png` (~120 KB) with clean transparent background.
2. In `pubspec.yaml`, add `- assets/images/lighter_wand.png`.
3. In `lib/data/repositories/lighter_skin_repository.dart`:
   - Add `skin_wand` to `defaultSkins`:
     ```dart
     static const LighterSkin wandSkin = LighterSkin(
       id: 'skin_wand',
       name: 'Utility Wand',
       bodyType: LighterBodyType.utility,
       wickAnchorRatio: Offset(0.50, 0.08),
       imageAssetPath: 'assets/images/lighter_wand.png',
       flameBaseWidth: 0.9,
       bodyAspectRatio: 0.38,
       defaultProfileId: 'flame_classic_orange',
     );
     ```

**Verify**: `flutter pub get && dart analyze` → `No issues found!`.

### Step 2: Implement Wand rendering and trigger touch in `LighterBodyWidget`

1. In `lib/ui/features/concert_stage/views/lighter_body_widget.dart`:
   - Add case for `LighterBodyType.utility`.
   - Render wand image fitted within bounds.
   - Position an interactive trigger tap detector over the button region.
   - Triggering invokes `onIgnitionToggled()`.
2. Ensure both `LighterZoom.full` and `LighterZoom.closeUp` position the wand nozzle and flame accurately.

**Verify**: `dart analyze` → `No issues found!` and `flutter test` → All pass.

## Test plan

- Test that `StaticLighterSkinRepository` returns 3 skins including `skin_wand`.
- Test that selecting `skin_wand` updates view model `activeSkin`.
- Test that tapping the trigger area in `LighterBodyWidget` calls `onIgnitionToggled`.
- Verification command: `flutter test` → All tests pass.

## Done criteria

- [ ] `skin_wand` selectable in Customizer.
- [ ] Wand image and flame alignment pixel-perfect.
- [ ] Trigger button tap toggles flame.
- [ ] `dart analyze` returns 0 issues.
- [ ] `flutter test` passes 100%.
- [ ] `plans/README.md` status row updated to DONE.

## STOP conditions

- If flame anchor ratio misaligns during zoom transitions.
