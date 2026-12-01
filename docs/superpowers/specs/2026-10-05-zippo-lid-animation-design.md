# Zippo Lid Animation & Directional Physics Design

## Metadata
- **Date**: 2026-10-05
- **Status**: Approved
- **Target**: ConcertLighter (Flutter Cross-Platform)

---

## 1. Overview & Objectives

In physical Zippo lighters, opening and snapping the lid shut with a quick flick of the wrist is an iconic mechanical interaction. Currently in ConcertLighter, the Zippo lighter skin renders with its lid permanently open in a static product posture.

This specification details the architecture, state machine, physics animation engine, and interaction model to make the Zippo lid fully interactive:
1. **Directional Fling / Rush Snap**: A quick movement in the correct direction (swiping right or snapping the device leftward) snaps the lid shut over the chimney, extinguishing any active flame.
2. **Spring Open**: A quick movement in the opposite direction (swiping left or snapping the device rightward) or clicking on the closed lighter springs the lid open to ~106°, revealing the chimney and flint wheel while remaining unlit.
3. **Multi-Stage Tap Interaction**:
   - Closed: Tapping pops the lid open.
   - Open & Unlit: Tapping the flint wheel or lighter body strikes the flint, emitting sparks and lighting the flame.
   - Open & Lit: Tapping extinguishes the flame (or a quick swipe right snaps the lid shut).
4. **Asset & Vector Support**: Separated photorealistic HD layers for body and lid, paired with an animated vector fallback in `_LighterBodyPainter` for headless testing and non-asset environments.

---

## 2. Architecture & Component Decomposition

```mermaid
flowchart TD
    subgraph UI ["UI Layer"]
        CS[ConcertScreen]
        LBW[LighterBodyWidget]
        ZLW[ZippoLighterWidget / Animated Lid]
        FW[FlameWidget]
        LLO[LighterLightingOverlay]
    end

    subgraph State ["State & Services Layer"]
        LS[LighterState]
        SS[SensorService]
        SF[SensorFilter]
        HS[HapticService]
    end

    CS -->|Gestures: Drag vs Fling| LS
    CS -->|Listens to isLidOpen & isIgnited| LBW
    SS -->|Directional Jerk Impulse| CS
    LBW -->|Drives lidAngle 0°..106°| ZLW
    LS -->|Ignition State| FW
    LS -->|Suppress sparks when closed| LLO
    LS -->|Trigger click / snap| HS
```

### 2.1 State Management (`LighterState`)
- **`isLidOpen`** (`bool`, defaults to `true`):
  - Tracks whether the Zippo's top lid is open.
  - For lighters without lids (e.g., Bic disposable), `isLidOpen` is ignored and always evaluated as `true`.
- **`setLidOpen(bool open)`**:
  - `open == false` (Closing):
    - If `isIgnited == true`, immediately extinguish: `isIgnited = false`.
    - Resets flame tilt to `Offset.zero`.
    - Sets `isLidOpen = false`.
    - Triggers heavy snap haptic feedback (`HapticService.heavyImpact()`).
    - Calls `notifyListeners()`.
  - `open == true` (Opening):
    - Sets `isLidOpen = true`.
    - `isIgnited` remains `false` (realistic Zippo behavior: requires striking wheel to ignite).
    - Triggers light metallic click haptic feedback (`HapticService.lightImpact()`).
    - Calls `notifyListeners()`.
- **`setActiveSkin(LighterSkin skin)`**:
  - When switching skins, `isLidOpen` is reset to `true` to ensure non-Zippo skins are never trapped in a closed state.

---

### 2.2 Gesture & Sensor Detection Engine

#### Touch / Mouse Emulation (`ConcertScreen`)
In `onPanUpdate` and `onPanEnd`:
- **Flame Sway (Slow Drag)**:
  - If $|v_x| < 900\text{ px/s}$ and `isIgnited && isLidOpen`: pan gesture updates `SensorService.setManualTilt(dx, dy)`.
- **Directional Fling (Rush Movement)**:
  - In `onPanEnd(DragEndDetails details)`:
  - Inspect `details.velocity.pixelsPerSecond.dx`.
  - **Fling Right ($v_x \ge 900\text{ px/s}$)**:
    - If `activeSkin.bodyType == LighterBodyType.zippo` and `isLidOpen`:
      - Trigger `setLidOpen(false)`.
  - **Fling Left ($v_x \le -900\text{ px/s}$)**:
    - If `activeSkin.bodyType == LighterBodyType.zippo` and `!isLidOpen`:
      - Trigger `setLidOpen(true)`.

#### Hardware Motion Engine (`SensorFilter` & `SensorService`)
- In physical mobile devices, `SensorFilter` tracks horizontal acceleration derivative $\Delta a_x / \Delta t$.
- When a wrist flick produces a sharp lateral impulse exceeding the snap threshold:
  - Negative horizontal impulse (flick left): triggers `setLidOpen(false)` (inertia flings lid closed).
  - Positive horizontal impulse (flick right): triggers `setLidOpen(true)` (inertia flings lid open).

---

### 2.3 Graphics & Animation Architecture

#### Photorealistic Layer Decomposition
- **`assets/images/lighter_zippo_body.png`**:
  - Contains the lower rectangular case, perforated chimney with draft holes, wick orifice, and spark wheel.
  - The left hinge knuckle is rendered on the upper-left corner of the case.
  - No open lid is attached to the left.
- **`assets/images/lighter_zippo_lid.png`**:
  - Contains the upper metallic cap with matching brushed chrome texture, beveled edges, and hollow inner cavity.
  - Pivot point is anchored at the bottom-left hinge corner $(x_{\text{hinge}}, y_{\text{hinge}})$.

#### Animation Controller & Physics Curves
- **`AnimationController`** (`_lidController`):
  - Duration: $160\text{ ms}$ for closing, $200\text{ ms}$ for opening.
  - Closed Angle: $0.0\text{ rad}$ ($0^\circ$, lid sits flush atop the case).
  - Open Angle: $1.85\text{ rad}$ ($\approx 106^\circ$, lid rests tilted down against the side cam stop).
  - **Closing Curve**: `Curves.easeInCubic` with a micro-bounce impact at the end.
  - **Opening Curve**: `Curves.easeOutBack` providing authentic spring-loaded cam pop.

#### Vector Fallback Renderer (`_LighterBodyPainter`)
- To ensure full support in test environments, headless execution, and fallback mode without raster assets:
- `_paintZippo(Canvas canvas, Size size, double lidAngle)`:
  - Draws lower case body `RRect`.
  - Draws chimney and vents.
  - Transforms canvas around hinge pivot `Offset(w * 0.12, h * 0.40)`.
  - Applies `canvas.rotate(-lidAngle)` to rotate the lid geometry.
  - Draws brushed steel lid path.

---

## 3. Interaction State Machine

```mermaid
stateDiagram-v2
    [*] --> OpenUnlit: App Start (Default)
    
    OpenUnlit --> OpenLit: Tap Spark Wheel / Body (Strikes Flint)
    OpenUnlit --> Closed: Fast Swipe Right (v_x >= 900 px/s)
    
    OpenLit --> OpenUnlit: Tap Spark Wheel / Body (Extinguish)
    OpenLit --> Closed: Fast Swipe Right (Snuffs flame instantly)
    
    Closed --> OpenUnlit: Tap Anywhere on Lighter
    Closed --> OpenUnlit: Fast Swipe Left (v_x <= -900 px/s)
    
    OpenLit --> OpenLit: Slow Drag (v_x < 900 px/s) -> Tilt Flame
```

---

## 4. Edge Cases, Shortcomings & Mitigations

1. **Flame Bleed-Through on Closing**:
   - *Problem*: If the flame remains visible while the lid is swinging shut, the flame may visibly clip through the solid metal lid.
   - *Mitigation*: The flame opacity is instantly zeroed out as soon as the closing animation initiates (angle $< 80^\circ$), extinguishing the flame before the lid reaches the chimney.
2. **Sparks Emission When Closed**:
   - *Problem*: Tapping the lighter when closed could trigger the sparks particle overlay.
   - *Mitigation*: `LighterLightingOverlay` checks `widget.isLidOpen`. If `!isLidOpen`, spark particle generation is completely suppressed; only the mechanical lid open action is performed.
3. **Tilt Drag Accidental Closing**:
   - *Problem*: A user dragging across the screen to sway the flame could accidentally trigger the lid close if their finger lifts abruptly.
   - *Mitigation*: Velocity threshold is set to a strict $900\text{ px/s}$, requiring an explicit, deliberate fling gesture to close or open.
4. **App Bar Ignite Button While Closed**:
   - *Problem*: What happens if the user taps the top ignite button while the lid is closed?
   - *Mitigation*: Tapping the ignite button while closed smoothly springs open the lid and strikes the lighter, igniting the flame in a single fluid sequence.
5. **Skin Switching Invariance**:
   - *Problem*: Switching to Bic while Zippo is closed could leave Bic in an invalid state.
   - *Mitigation*: `LighterState.setActiveSkin` automatically sets `isLidOpen = true`.

---

## 5. Verification & Test Plan

### 5.1 Unit Tests (`test/models_test.dart`)
- Test `isLidOpen` defaults to `true`.
- Test `setLidOpen(false)` sets `isLidOpen = false` and extinguishes flame if lit.
- Test `setLidOpen(true)` sets `isLidOpen = true` and keeps flame unlit.
- Test `setActiveSkin()` resets `isLidOpen = true`.

### 5.2 Widget Tests (`test/lighter_body_test.dart`)
- Test `LighterBodyWidget` renders in open state (`isLidOpen: true`) without errors.
- Test `LighterBodyWidget` renders in closed state (`isLidOpen: false`) without errors.
- Test tap on closed Zippo invokes lid open callback without triggering spark overlay.

### 5.3 Integration Tests (`test/concert_screen_test.dart`)
- Test fast fling right ($v_x > 900$) closes the Zippo lid and extinguishes active flame.
- Test fast fling left ($v_x < -900$) opens the closed Zippo lid.
- Test tap on closed Zippo opens it without igniting.
- Test subsequent tap on open Zippo ignites flame.
- Test slow drag ($v_x < 900$) tilts the flame without closing lid.

### 5.4 Visual Chrome CDP Verification
- Automated headless Chrome script capturing screenshots across the interaction lifecycle:
  1. `zippo_initial_open.png`
  2. `zippo_fling_closed.png` (lid closed over chimney, flame snuffed)
  3. `zippo_click_opened.png` (lid spring opened unlit)
  4. `zippo_struck_reignited.png` (sparks fired, flame lit)
