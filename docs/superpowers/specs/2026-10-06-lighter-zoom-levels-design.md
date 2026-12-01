# Design Specification: Lighter Zoom Levels & Macro Flame Framing

**Date:** 2026-10-06  
**Status:** Approved  
**Topic:** Interactive Lighter Zoom Framing (Full vs. Close-Up Macro View)

---

## 1. Overview & Objectives

ConcertLighter currently renders the lighter body in a bottom-anchored, full-body view where the entire body (casing, base, hood/chimney) is visible on screen. This specification defines a multi-level zoom framing feature:

1. **Full View (`LighterZoom.full`)**: The default base presentation showing the entire lighter body and flame assembly anchored to the bottom.
2. **Close-Up Macro View (`LighterZoom.closeUp`)**: An enlarged macro focus where the lighter is scaled by approximately $2.4\times$ and pushed downward so only the **top $\approx 25\%$** (nozzle, spark wheel, and chrome hood for Classic Bic; chimney, wick, flint wheel, and open lid for Zippo) is visible in the lower portion of the screen, with the flame enlarged to occupy the upper $\approx 65–70\%$ of the stage.
3. **Control Mechanisms**:
   - **Options / Settings Drawer (`CustomizerSheet`)**: A dedicated **"View"** section with `Full` and `Close-Up` options.
   - **On-Screen Double Tap**: Double-tapping the stage smoothly toggles between `Full` and `Close-Up` with tactile haptic feedback.
4. **Visual Quality & Performance**:
   - Ultra-sharp high-DPI rendering using mipmapped texture filtering (`FilterQuality.medium`) for raster assets.
   - Per-pixel native Retina resolution rendering for the procedural GLSL flame fragment shader.
   - Smooth 60 FPS animation ($\approx 300\text{ ms}$, `Curves.easeInOutCubic`) between zoom levels with zero coordinate drift between the wick anchor and flame origin.

---

## 2. Architecture & Data Model

### 2.1 Zoom Level Representation
In `lib/models/lighter_state.dart`, define the `LighterZoom` enum:

```dart
enum LighterZoom {
  full,     // 1.0x: Entire lighter visible, anchored to bottom
  closeUp,  // ~2.4x: Close-up macro focus, showing top ~1/4 of body with enlarged flame
}
```

### 2.2 `LighterState` Additions
Add zoom state management to `LighterState`:

- **Field**:
  ```dart
  LighterZoom _zoom = LighterZoom.full;
  LighterZoom get zoom => _zoom;
  ```
- **Constructor Support**:
  ```dart
  LighterState({
    LighterSkin? initialSkin,
    FlameProfile? initialProfile,
    bool initialIgnited = true,
    bool initialLidOpen = true,
    LighterZoom initialZoom = LighterZoom.full,
  }) : _zoom = initialZoom, ...
  ```
- **Methods**:
  ```dart
  void setZoom(LighterZoom zoom) {
    if (_zoom == zoom) return;
    _zoom = zoom;
    notifyListeners();
  }

  void toggleZoom() {
    setZoom(_zoom == LighterZoom.full ? LighterZoom.closeUp : LighterZoom.full);
  }
  ```
- **Invariance**:
  - `zoom` is independent of `activeSkin` and `activeProfile`; switching lighter types or fuels preserves the user's current zoom level.

---

## 3. UI & Layout Implementation

### 3.1 ConcertScreen Stage Mathematics & Animation
In `lib/screens/concert_screen.dart`, manage an `AnimationController _zoomController` with duration 300ms and curve `Curves.easeInOutCubic`.

When `state.zoom` changes:
- `LighterZoom.closeUp` $\rightarrow$ `_zoomController.forward()`
- `LighterZoom.full` $\rightarrow$ `_zoomController.reverse()`

Let $t \in [0.0, 1.0]$ be the animated value of `_zoomController`.

#### Geometry Formulation:
1. **Scale Factor**:
   $$\text{scale}(t) = \text{lerp}(1.0,\, 2.40,\, t)$$
2. **Body Dimensions**:
   $$\text{bodyWidth}(t) = \text{bodyWidth}_{\text{base}} \times \text{scale}(t)$$
   $$\text{bodyHeight}(t) = \text{bodyHeight}_{\text{base}} \times \text{scale}(t)$$
3. **Vertical Offset (Showing Top 25%)**:
   In `Full` view ($t = 0$), `bodyBottom = 0`.
   In `Close-Up` view ($t = 1$), only the top $25\%$ of the lighter is visible above the stage bottom, so $75\%$ of the body height is shifted below $0$:
   $$\text{bodyBottom}(t) = -\text{bodyHeight}(t) \times 0.75 \times t$$
4. **Horizontal Centering**:
   $$\text{bodyLeft}(t) = \frac{\text{stageWidth} - \text{bodyWidth}(t)}{2}$$
5. **Wick Anchor Coordinates**:
   $$\text{bodyTop}(t) = \text{stageHeight} - \text{bodyHeight}(t) - \text{bodyBottom}(t)$$
   $$\text{wickX}(t) = \text{bodyLeft}(t) + \text{bodyWidth}(t) \times \text{skin.wickAnchorRatio.dx}$$
   $$\text{wickY}(t) = \text{bodyTop}(t) + \text{bodyHeight}(t) \times \text{skin.wickAnchorRatio.dy}$$
6. **Flame Dimensions & Placement**:
   $$\text{flameWidth}(t) = \text{flameWidth}_{\text{base}} \times \text{scale}(t)$$
   $$\text{flameHeight}(t) = \text{flameHeight}_{\text{base}} \times \text{scale}(t)$$
   $$\text{flameLeft}(t) = \text{wickX}(t) - \text{flameWidth}(t) \times 0.50$$
   $$\text{flameTop}(t) = \text{wickY}(t) - \text{flameHeight}(t) \times 0.90$$

This guarantees that the flame nozzle remains continuously and mathematically aligned with the wick anchor across all animation frames.

### 3.2 Gesture Disambiguation
In `ConcertScreen`:
- `GestureDetector`:
  - `onDoubleTap`: Calls `state.toggleZoom()` and triggers `HapticService.lightClick()`.
  - `onTap` / child taps: Preserves spark wheel flick, Zippo lid unlit pop, and flame extinguishing.
  - `onPanUpdate`: Preserves manual tilt drag for simulator/desktop.
  - `onPanEnd`: Preserves fast horizontal fling gestures ($|v_x| \ge 900\text{ px/s}$) for Zippo lid snap shut and pop open.

### 3.3 CustomizerSheet Settings Drawer
In `lib/widgets/customizer_sheet.dart`:
- Insert a new section **"View"** immediately before the "Lighter Type" section:
  ```dart
  const Text(
    'View',
    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
  ),
  const SizedBox(height: 12),
  Row(
    children: [
      ChoiceChip(
        label: const Text('Full'),
        selected: state.zoom == LighterZoom.full,
        onSelected: (_) {
          HapticService.lightClick();
          state.setZoom(LighterZoom.full);
        },
      ),
      const SizedBox(width: 8),
      ChoiceChip(
        label: const Text('Close-Up'),
        selected: state.zoom == LighterZoom.closeUp,
        onSelected: (_) {
          HapticService.lightClick();
          state.setZoom(LighterZoom.closeUp);
        },
      ),
    ],
  ),
  const SizedBox(height: 20),
  ```

---

## 4. Graphics Fidelity & Optimization

1. **Mipmapped Filtering**: In `lib/widgets/lighter_body_widget.dart`, set `filterQuality: FilterQuality.medium` on all `Image.asset` widgets (`lighter_bic.png`, `lighter_zippo_body.png`, `lighter_zippo_lid.png`, `lighter_zippo_closed.png`). This enables bilinear mipmapping to prevent shimmering and edge aliasing.
2. **GLSL Fragment Shader**: `FlameWidget` passes the dynamic `Size(flameWidth, flameHeight)` to `FlamePainter`. The shader evaluates mathematical noise and turbulence per fragment at native display density, providing crystal-clear organic flame detail at $2.4\times$ zoom.
3. **Procedural Vector Fallback**: `_LighterBodyPainter` renders cleanly at any scale without rasterization artifacts.

---

## 5. Verification & Testing

### 5.1 Unit Tests (`test/models_test.dart`)
- Test `LighterZoom` values: `LighterZoom.full` and `LighterZoom.closeUp`.
- Test `LighterState` default zoom is `LighterZoom.full`.
- Test `setZoom()` updates zoom and fires listener.
- Test `toggleZoom()` toggles between `full` and `closeUp`.
- Test zoom state persistence when changing `activeSkin` and `activeProfile`.

### 5.2 Widget Tests (`test/customizer_test.dart`)
- Verify "View" section renders in `CustomizerSheet`.
- Verify tapping `Close-Up` updates state to `LighterZoom.closeUp`.
- Verify tapping `Full` updates state to `LighterZoom.full`.

### 5.3 Screen & Gesture Tests (`test/concert_screen_test.dart`)
- Verify double-tap on `ConcertScreen` toggles zoom state.
- Verify body and flame render with expanded dimensions when `state.zoom == LighterZoom.closeUp`.
- Verify spark strike and Zippo lid interaction continue to function in `closeUp` mode.

### 5.4 Regression Suite
- Run `flutter test` across all test files (100% pass rate).
- Run `flutter analyze` (0 errors, 0 warnings).
