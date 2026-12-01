# Plan 013: Synchronize README, Product Specification, Technical Specs, ADRs, and AGENTS.md

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md` — unless a reviewer dispatched you and told you they
> maintain the index.
>
> **Drift check (run first)**: `git diff --stat abae4d4..HEAD -- README.md docs/PRODUCT_SPECIFICATION.md docs/specs/SPEC-001-acoustic-sound-engine.md docs/specs/SPEC-003-microphone-breath-blowout.md docs/decisions/ADR-001-acoustic-sound-effects-engine.md docs/decisions/ADR-003-opt-in-microphone-blowout-detection.md`
> If any in-scope file changed since this plan was written, compare the
> "Current state" excerpts against the live code before proceeding; on a
> mismatch, treat it as a STOP condition.

## Status

- **Priority**: P3
- **Effort**: S
- **Risk**: LOW
- **Depends on**: plans/010-harden-breath-and-audio-services.md, plans/012-consolidate-test-helpers-and-repo-hygiene.md
- **Category**: docs / dx
- **Planned at**: commit `abae4d4`, 2026-11-04

## Why this matters

After shipping Plans 006–008 (Acoustic Sound Effects Engine, Utility Wand skin, 8 chemical fuel profiles, and opt-in Microphone Breath Blowout with top-bar quick toggles), the documentation and specs have drifted from the codebase:
1. `README.md` still lists only 2 skins (**Classic Bic** and **Brushed Zippo**, omitting **Utility Wand**), lists 5 outdated flame profile names (**Classic Concert**, **Electric Blue**, etc. instead of the 8 chemical fuel profiles **Butane**, **Naphtha**, **Boric Acid**, **Strontium**, **Copper**, **Potassium**, **Magnesium**, **Sodium**), omits the top-bar Sound and Microphone quick-action buttons from the In-App Controls table, omits `audio_service.dart` and `breath_detection_service.dart` from the Project Structure tree, and instructs running `flutter run -d macos` / `flutter run -d ios` without noting that `flutter create --platforms=ios,macos .` is needed to scaffold local Apple runners.
2. `docs/PRODUCT_SPECIFICATION.md` omits the Utility Wand skin, acoustic Foley sound effects, and opt-in microphone breath blowout.
3. `docs/specs/SPEC-001-acoustic-sound-engine.md`, `docs/specs/SPEC-003-microphone-breath-blowout.md`, `docs/decisions/ADR-001-acoustic-sound-effects-engine.md`, and `docs/decisions/ADR-003-opt-in-microphone-blowout-detection.md` reference unimplemented methods (`startFlameFlutterLoop`, `playFlintStrike`, `playFlameIgnite`) and older package versions/heuristics (`record: ^5.1.2` vs `^7.1.2`, `permission_handler: ^11.3.1` vs `^13.0.2`).
4. The repository lacks a root `AGENTS.md` file to orient coding agents on the architecture, commands, and settled ADRs.

## Current state

- `README.md` (lines 11–18, 130–168):
  ```markdown
  - **2 Iconic Lighter Skins** — Switch between a **Classic Bic** (matte resin body with metallic hood and red flint wheel) and a **Brushed Zippo** (chrome hinged case with windguard chimney and flip-open lid).
  - **5 Flame Color Profiles & Custom Color Wheel** — Choose from **Classic Concert**, **Electric Blue**, **Emerald Green**, **Synthwave Purple**, **Solar White**, or dial in any custom hue with an interactive HSV color wheel and recent color history.
  ```
- `docs/PRODUCT_SPECIFICATION.md` (lines 20–43) — lists only 2 skins and omits audio and microphone blowout.
- `docs/specs/SPEC-001-acoustic-sound-engine.md` (lines 14–44) and `docs/decisions/ADR-001-acoustic-sound-effects-engine.md` (lines 23–32) — reference `flame_flutter` loop and `playFlintStrike`/`playFlameIgnite`.
- `docs/specs/SPEC-003-microphone-breath-blowout.md` (lines 23–31) and `docs/decisions/ADR-003-opt-in-microphone-blowout-detection.md` (lines 23–29) — reference `permission_handler: ^11.3.1`, `record: ^5.1.2`, and 50ms window / `-12` dBFS heuristic.

## Commands you will need

| Purpose | Command | Expected on success |
|---------|---------|---------------------|
| Analyze | `dart analyze` | `No issues found!` |
| Tests | `flutter test` | All tests pass |

## Scope

**In scope** (the only files you should modify):
- `README.md`
- `AGENTS.md` (create)
- `docs/PRODUCT_SPECIFICATION.md`
- `docs/specs/SPEC-001-acoustic-sound-engine.md`
- `docs/specs/SPEC-003-microphone-breath-blowout.md`
- `docs/decisions/ADR-001-acoustic-sound-effects-engine.md`
- `docs/decisions/ADR-003-opt-in-microphone-blowout-detection.md`
- `plans/README.md`

**Out of scope** (do NOT touch):
- Any Dart source or test files under `lib/` or `test/`.

## Git workflow

- Branch: `docs/013-sync-readme-specs-and-agents-md`
- Commit per logical step; message style: conventional commits (`docs: ...`).
- Do NOT push unless instructed.

## Steps

### Step 1: Update `README.md` and `docs/PRODUCT_SPECIFICATION.md`

1. In `README.md`:
   - Update Features (lines 9–18) to list **3 Iconic Lighter Skins** (**Classic Bic**, **Brushed Zippo**, and **Utility Wand**), **8 Chemical Flame Profiles & Custom Color Wheel** (**Butane**, **Naphtha**, **Boric Acid**, **Strontium**, **Copper**, **Potassium**, **Magnesium**, **Sodium**), **Synthesized Foley Sound Effects** (skin-specific Bic flint+gas, Zippo flint+whoosh, Zippo lid open/close, Utility Wand piezo click, and flame extinguish puff with quick mute toggle), and **Privacy-First Blow to Extinguish** (opt-in real-time microphone amplitude detection active only while ignited).
   - Under Running the App (lines 91–125), add a brief note under iOS / macOS that if `ios/Runner.xcodeproj` or `macos/` is not present locally, run `flutter create --platforms=ios,macos .` first.
   - Update the In-App Controls table (lines 130–139) to include **Blow into microphone** (when Blow to Extinguish is enabled), **Top-left Mic icon**, and **Top-left Sound icon**.
   - Update the Project Structure tree (lines 142–168) to include `assets/images/`, `assets/audio/`, `audio_service.dart`, `breath_detection_service.dart`, `stage_preferences_repository.dart`, `test/data/`, and `test/test_helpers/`.
2. In `docs/PRODUCT_SPECIFICATION.md`:
   - Add **Utility Wand** under Lighter Skins, add **5. Synthesized Acoustic Sound Effects** and **6. Opt-In Microphone Breath Blowout** under Key Features, and update **Permissions** under Technical Constraints to document the optional `RECORD_AUDIO` permission (strictly opt-in, in-memory only while ignited, zero storage/network).

**Verify**: `dart analyze` → `No issues found!`.

### Step 2: Reconcile `SPEC-001`, `SPEC-003`, `ADR-001`, `ADR-003`, and create `AGENTS.md`

1. In `docs/specs/SPEC-001-acoustic-sound-engine.md` and `docs/decisions/ADR-001-acoustic-sound-effects-engine.md`:
   - Update the `AudioService` contract and asset list to match the shipped implementation: `playBicIgnite()`, `playZippoIgnite()`, `playIgniteForBodyType(LighterBodyType)`, `playZippoOpen()`, `playZippoClose()`, `playPiezoClick()`, `playFlameExtinguish()`, and a round-robin `AudioPlayer` pool (`bic_ignite.mp3`, `zippo_ignite.mp3`, `zippo_open.mp3`, `zippo_close.mp3`, `piezo_click.mp3`, `flame_extinguish.mp3`), noting that continuous `flame_flutter` looping was omitted to preserve battery and avoid loop-seam artifacts.
2. In `docs/specs/SPEC-003-microphone-breath-blowout.md` and `docs/decisions/ADR-003-opt-in-microphone-blowout-detection.md`:
   - Update package versions to `permission_handler: ^13.0.2` and `record: ^7.1.2`.
   - Update the breath heuristic description to match `FlutterBreathDetectionService`: 60ms amplitude polling (`onAmplitudeChanged(Duration(milliseconds: 60))`), triggering blowout on either a single high burst (`> -10.0` dBFS) or 2 consecutive ticks (`120ms`) above `-16.0` dBFS, calling `vm.extinguishFlame()`, and passing `request: false` inside `FlutterBreathDetectionService.startListening()`.
3. Create `AGENTS.md` at the repository root summarizing:
   - Project overview & MVVM layer architecture (`lib/domain/`, `lib/data/`, `lib/ui/`).
   - Essential commands (`flutter pub get`, `dart analyze`, `flutter test`).
   - Settled architectural invariants (ADRs 001–003: 2.5D GLSL fragment shader + `ShaderMask(BlendMode.srcATop)` lighting instead of 3D mesh engines; synthesized Foley one-shot cues via `AudioService`; strictly opt-in in-memory microphone blowout detection active only while ignited).

**Verify**: `dart analyze && flutter test` → `No issues found!` and all tests pass.

## Test plan

- Documentation-only plan; run `dart analyze` and `flutter test` to verify zero regressions.

## Done criteria

- [ ] `dart analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with all tests passing
- [ ] `AGENTS.md` exists at the repository root
- [ ] `grep -rn "startFlameFlutterLoop" docs/` returns no matches
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `plans/README.md` status row for Plan 013 updated to `DONE`

## STOP conditions

- Any file in `lib/` or `test/` is modified during this documentation plan.
- A verification command fails.

## Maintenance notes

- Keep `AGENTS.md` concise (<100 lines) so future agents can read it in a single pass at session start.
