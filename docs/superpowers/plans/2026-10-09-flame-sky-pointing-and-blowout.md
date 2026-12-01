# Flame Gravity Alignment and Inversion Extinguish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ensure the lighter flame naturally points towards the sky in 2D space as the device rotates, and automatically blows off/extinguishes the flame when the lighter is inverted upside down in portrait mode.

**Architecture:** 
1. In `SensorFilter`, compute screen-relative hot-air buoyancy direction `(buoyancyX, buoyancyY)` where upright device has buoyancy pointing towards screen top `(0, 1)`. Detect inversion state when buoyancy vector points significantly downward (device held upside down: $a_y < -3.0\ \text{m/s}^2$ / inverted angle $> 120^\circ$) sustained over a brief threshold (e.g. 500-700ms) or flicked upside down, emitting an inversion blowout event.
2. In `ConcertStageViewModel`, listen to the inversion event stream: when inverted, extinguish the flame (`isIgnited = false`) and trigger haptic feedback (`blowoutFeedback` or `heavyImpact`).
3. In `FlamePainter` and `flame.frag`, rotate the flame coordinate system around the wick anchor based on the 2D tilt/buoyancy vector angle, allowing the flame convective flow and tip to smoothly point towards the sky across tilt angles, while retaining aerodynamic flutter and wick attachment.
4. Update `AmbientGlowWidget` and `LighterLightingOverlay` to reflect the 2D flame direction.

**Tech Stack:** Flutter, Dart, GLSL Runtime Fragment Shaders (`package:flutter/material.dart`, `dart:ui`).

---

### Task 1: SensorFilter 2D Buoyancy and Inversion Detection

**Files:**
- Modify: `lib/data/services/sensor_service.dart`
- Modify: `test/sensor_filter_test.dart`

**Interfaces:**
- `SensorFilter.computeRawTilt({required double ax, required double ay}) -> Offset`:
  - Upright device (`ax = 0, ay = 9.8`): buoyancy vector points towards device top `Offset(0.0, 1.0)`.
  - Upside down device (`ax = 0, ay = -9.8`): buoyancy vector points towards device bottom `Offset(0.0, -1.0)`.
  - Tilted left 90° (`ax = -9.8, ay = 0`): buoyancy vector points towards device right `Offset(1.0, 0.0)`.
  - Tilted right 90° (`ax = 9.8, ay = 0`): buoyancy vector points towards device left `Offset(-1.0, 0.0)`.
- `SensorFilter.isInverted`: `bool` indicating if the device is currently turned upside down (e.g., buoyancy Y < -0.3).
- `SensorFilter.isInversionExtinguished`: `bool` indicating if the inversion duration has exceeded the blow-off threshold (~500ms).
- `SensorService.inversionStream`: `Stream<void>` emitting when the flame should blow out due to inversion.

- [ ] **Step 1: Write failing tests for 2D buoyancy vector and inversion detection in `test/sensor_filter_test.dart`**
- [ ] **Step 2: Run test to verify it fails**
- [ ] **Step 3: Implement 2D buoyancy vector and inversion timer in `SensorFilter` & `SensorService`**
- [ ] **Step 4: Run test to verify it passes**

---

### Task 2: ConcertStageViewModel Inversion Extinguish Handling

**Files:**
- Modify: `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart`
- Modify: `test/concert_stage_view_model_test.dart`

**Interfaces:**
- `ConcertStageViewModel`:
  - Listens to `SensorService.inversionStream`.
  - When triggered and `isIgnited == true`, sets `_isIgnited = false`, triggers haptic feedback, and calls `notifyListeners()`.
  - Provides method `handleDeviceInverted()` for testability.

- [ ] **Step 1: Write failing test in `test/concert_stage_view_model_test.dart` for inversion blowout**
- [ ] **Step 2: Run test to verify it fails**
- [ ] **Step 3: Implement inversion blowout in `ConcertStageViewModel`**
- [ ] **Step 4: Run test to verify it passes**

---

### Task 3: 2D Flame Orientation in Fragment Shader & FlamePainter

**Files:**
- Modify: `assets/shaders/flame.frag`
- Modify: `lib/ui/core/flame_painter.dart`
- Modify: `test/flame_painter_test.dart`

**Interfaces:**
- `FlamePainter`: passes `tilt.dx` and `tilt.dy` (buoyancy components or angle) to the fragment shader.
- `flame.frag`:
  - Computes rotation angle relative to straight upright based on `uTilt`:
    $$\theta = \operatorname{atan2}(uTilt.x, uTilt.y)$$ (where upright $uTilt=(0,1)$ corresponds to $\theta = 0$).
  - Rotates coordinate space $(p.x, p.y)$ around the flame anchor $(0, 0)$ so the convective column flows towards the buoyant sky direction.
  - Preserves nozzle attachment at $p = (0, 0)$ and clamps/shapes aerodynamic shear.

- [ ] **Step 1: Update `test/flame_painter_test.dart` for 2D tilt uniforms and repaint logic**
- [ ] **Step 2: Run test to verify failure/baseline**
- [ ] **Step 3: Update `flame.frag` and `FlamePainter` to apply 2D buoyancy rotation and flow**
- [ ] **Step 4: Run test to verify it passes**

---

### Task 4: Ambient Glow & Lighting Adaptation and End-to-End Verification

**Files:**
- Modify: `lib/ui/core/ambient_glow_widget.dart`
- Modify: `lib/ui/core/lighter_lighting_overlay.dart`
- Modify: `test/lighter_lighting_test.dart`
- Modify: `test/concert_screen_test.dart`

**Interfaces:**
- `AmbientGlowWidget`: shifts its radial gradient center based on both `tilt.dx` and `tilt.dy`.
- `LighterLightingOverlay`: adjusts specular/glow highlights according to 2D tilt.

- [ ] **Step 1: Write test verifying ambient glow and lighting respond to 2D tilt**
- [ ] **Step 2: Update `AmbientGlowWidget` and `LighterLightingOverlay`**
- [ ] **Step 3: Run all tests with `flutter test`**
- [ ] **Step 4: Verify static analysis with `dart analyze`**
