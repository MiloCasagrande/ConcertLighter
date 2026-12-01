# ADR-002: Utility Wand Lighter Skin Architecture

## Status
Accepted

## Date
2026-10-30

## Context
`LighterBodyType.utility` was defined in early domain models (`lib/domain/models/lighter_skin.dart`), and "Utility Wand" was promised in `README.md` and `PRODUCT_SPECIFICATION.md`. However, only Classic and Flip-Top were implemented. Users expect a utility candle-lighter option with its iconic long metallic neck, ergonomic grip, and trigger button.

We need a design that:
1. Integrates cleanly into `StaticLighterSkinRepository` without breaking existing Classic or Flip-Top layouts.
2. Supports the distinct vertical proportions of a wand lighter (narrow body, elongated neck, offset nozzle tip).
3. Adapts the flame anchor and nozzle base width to the narrow wand tip.
4. Provides an intuitive trigger-button spark interaction rather than Classic's flint wheel or Flip-Top's hinged lid.

## Decision
1. **Asset & Aspect Ratio**:
   - Add `assets/images/lighter_wand.png` (high-DPI transparent PNG, ~120 KB) depicting a matte casing, long metallic neck, nozzle guard, and visible ignition trigger.
   - Set `bodyAspectRatio: 0.38` (elongated wand silhouette).
   - Set `wickAnchorRatio: Offset(0.50, 0.08)` (nozzle tip positioned at top-center of nozzle tube).
   - Set `flameBaseWidth: 0.9` (narrower gas aperture than Classic's 1.0 and Flip-Top's 2.2).
2. **Skin Entity**:
   - Register `skin_wand` in `StaticLighterSkinRepository.defaultSkins`:
     ```dart
     const LighterSkin(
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
3. **Trigger Interaction Model**:
   - In `LighterBodyWidget`: For `LighterBodyType.utility`, render an interactive trigger hit zone over the handle button. Tapping or pulling down on the trigger triggers ignition, haptic click, and the `piezo_click.mp3` audio cue.
   - For accessibility and parity, tapping anywhere near the spark area or the top-left flame button also ignites the lighter.
4. **Zoom & Flame Profiles**:
   - Fully compatible with `LighterZoom.full` and `LighterZoom.closeUp` (in close-up mode, the neck and nozzle frame the bottom screen while the flame dominates the center).
   - Supports all preset and custom flame palettes.

## Alternatives Considered

### 1. Procedural Vector CustomPainter for Wand Body
- **Pros**: Dynamic color tinting of the plastic handle.
- **Cons**: High rendering complexity to match realistic metallic highlights and ergonomic grip textures; inconsistent with photorealistic Classic and Flip-Top raster assets.
- **Rejected**: High-DPI raster asset matches the established aesthetic bar.

## Consequences

### Positive
- Delivers the promised skin from the product specification.
- Broadens interactive variety (trigger click vs. wheel swipe vs. lid flick).
- Reuses existing `LighterSkin` model properties without architectural breaking changes.

### Negative / Trade-offs
- Adds `assets/images/lighter_wand.png` (~120 KB) to assets.
