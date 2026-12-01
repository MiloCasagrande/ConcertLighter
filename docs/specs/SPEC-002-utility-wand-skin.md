# SPEC-002: Utility Wand Lighter Skin

## 1. Overview & Objectives
Completes the core trio of classic lighters by adding the Utility Wand (candle/grill lighter form factor) to the active skin catalog, delivering on the feature described in `README.md` and `PRODUCT_SPECIFICATION.md`.

## 2. User Stories
- **US-1**: As a user browsing the customizer drawer, I want to see and select the "Utility Wand" alongside Classic and Brushed Flip-Top.
- **US-2**: As a user with the Utility Wand active, I want to see an elongated metallic neck and nozzle extending upwards on my screen.
- **US-3**: As a user, I want to ignite the Utility Wand by pressing the tactile trigger button on its handle.
- **US-4**: As a user switching zoom modes (full body vs. close-up), I want the wand nozzle to frame the flame cleanly without visual distortion.

## 3. Functional Requirements
- **FR-1**: Add `skin_wand` to `StaticLighterSkinRepository` with ID `'skin_wand'`, name `'Utility Wand'`, and `LighterBodyType.utility`.
- **FR-2**: Provide high-DPI asset `assets/images/lighter_wand.png` (~120 KB) with transparent background.
- **FR-3**: Geometric parameters:
  - `bodyAspectRatio: 0.38` (tall and slender).
  - `wickAnchorRatio: Offset(0.50, 0.08)` (centered near top tip).
  - `flameBaseWidth: 0.9` (focused candle flame aperture).
  - `defaultProfileId: 'flame_classic_orange'`.
- **FR-4**: UI and Interaction in `LighterBodyWidget`:
  - When `skin.bodyType == LighterBodyType.utility`, render the wand image fitted within aspect ratio constraints.
  - Position an interactive trigger tap zone over the lower handle button.
  - Tapping trigger invokes `onIgnitionToggled()`, triggering haptic feedback and piezo click audio.
- **FR-5**: Customizer Sheet Integration:
  - Add a "Utility Wand" selection card/chip to the skin carousel in `CustomizerSheet`.
  - Persist selected skin across app launches via `StagePreferencesRepository`.

## 4. Acceptance Criteria
- [ ] Selecting "Utility Wand" in `CustomizerSheet` switches active skin immediately.
- [ ] Flame renders accurately anchored to the wand's nozzle tip across all screen sizes and aspect ratios.
- [ ] Tapping the trigger button toggles ignition on and off.
- [ ] Both `LighterZoom.full` and `LighterZoom.closeUp` display proper proportions.
- [ ] All unit and widget tests pass.
