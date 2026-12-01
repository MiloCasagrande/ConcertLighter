# ConcertLighter System Architecture & Design Specification

- **Date**: 2026-10-03
- **Status**: Approved
- **Target Platform**: Cross-Platform (Android primary, iOS secondary, macOS/Web for simulator)
- **Framework**: Flutter (Dart) with Impeller/Skia Fragment Shaders

---

## 1. Executive Summary & Purpose

ConcertLighter is a mobile application engineered to replicate the nostalgic, communal experience of holding up a lighter at a concert. It simulates a photorealistic gas flame that sways, flickers, and stretches dynamically in response to real-time physical device movement, orientation, and aerodynamic drag.

The user can effortlessly toggle between classic lighter bodies (Classic Bic, Metallic Zippo, Utility Wand) and customize the flame's chemical color palette while enjoying high-performance 60+ FPS rendering and zero visual stutter.

---

## 2. Technical Stack & Dependencies

| Layer | Technology | Rationale |
|---|---|---|
| **Framework** | Flutter 3.x+ (Dart) | Multiplatform rendering, high performance, native fragment shader compilation (`ui.FragmentProgram`). |
| **Graphics Engine** | Custom GLSL Fragment Shader | Direct GPU rasterization via Flutter runtime effects; enables procedural turbulent gas combustion, continuous smooth color grading, and organic buoyancy displacement without sprite artifacts. |
| **Motion Tracking** | `sensors_plus` + Custom Filter | Low-overhead streaming of accelerometer / gyroscope vectors with low-pass exponential smoothing. |
| **State Management** | Flutter `ChangeNotifier` / `Provider` | Lightweight, robust reactive state for active skins, flame profiles, and ignition state. |
| **Vector Graphics** | Flutter `CustomPainter` | Pixel-perfect scalable lighter bodies with metal finishes, draft holes, and spark wheels, eliminating asset scaling blur. |

---

## 3. System Architecture & Directory Structure

```
lib/
├── main.dart                      # App entry point, theme & provider bindings
├── models/
│   ├── lighter_skin.dart          # LighterSkin data model & catalog
│   ├── flame_profile.dart         # FlameProfile data model & palette catalog
│   └── lighter_state.dart         # Reactive state container (active skin, color, ignition)
├── services/
│   ├── sensor_service.dart        # Hardware accelerometer stream with low-pass filtering
│   └── haptic_service.dart        # Tactile feedback for flicking/switching
├── widgets/
│   ├── flame_painter.dart         # CustomPainter executing ui.FragmentProgram
│   ├── flame_widget.dart          # Stateful container managing ticker/animation & shader uniforms
│   ├── lighter_body_widget.dart   # Scalable vector lighter body renderers
│   ├── ambient_glow_widget.dart   # Dynamic radial room glow reacting to flame color & flicker
│   └── customizer_sheet.dart      # Minimalist bottom drawer for selecting skins & palettes
└── screens/
    └── concert_screen.dart        # Main immersive dark concert hall screen
assets/
└── shaders/
    └── flame.frag                 # Custom GLSL runtime fragment shader
```

---

## 4. Detailed Component Specifications

### 4.1. Data Models (`lib/models/`)

#### `LighterSkin`
```dart
enum LighterBodyType { bic, zippo, utility }

class LighterSkin {
  final String id;
  final String name;
  final String description;
  final LighterBodyType bodyType;
  final Color primaryColor;
  final Color secondaryColor;
  final Offset wickAnchorRatio; // (dx, dy) relative to body bounds (e.g. 0.5, 0.28)

  const LighterSkin({
    required this.id,
    required this.name,
    required this.description,
    required this.bodyType,
    required this.primaryColor,
    required this.secondaryColor,
    required this.wickAnchorRatio,
  });
}
```

Pre-configured skins:
1. `skin_bic_classic`: Classic translucent colored plastic, metallic spark wheel, thumb depressor.
2. `skin_zippo_brushed`: Brushed steel casing, open lid silhouette, perforated chimney shield with air intake holes.
3. `skin_utility_wand`: Extended silver nozzle wand, safety ignition trigger, black matte handle.

#### `FlameProfile`
```dart
class FlameProfile {
  final String id;
  final String name;
  final Color innerCoreColor;  // High-heat core (e.g. white/light blue)
  final Color mainBodyColor;   // Primary flame color
  final Color outerHaloColor;  // Outer dissipation & ambient glow
  final double defaultIntensity; // 0.8 - 1.2
  final double flickerSpeed;

  const FlameProfile({
    required this.id,
    required this.name,
    required this.innerCoreColor,
    required this.mainBodyColor,
    required this.outerHaloColor,
    this.defaultIntensity = 1.0,
    this.flickerSpeed = 1.0,
  });
}
```

Pre-configured flame profiles:
1. `flame_classic_orange`: Inner pale cyan-white, main amber/orange, outer warm red-gold.
2. `flame_electric_blue`: Inner bright white, main cyan, outer deep electric cobalt.
3. `flame_emerald_green`: Inner pale mint, main copper emerald, outer lime halo.
4. `flame_synth_purple`: Inner pastel pink, main magenta, outer violet haze.
5. `flame_solar_white`: Inner intense white, main cream gold, outer luminous yellow.

---

### 4.2. Motion Engine & Buoyancy Physics (`lib/services/sensor_service.dart`)

1. **Buoyancy Vector Model**:
   - Flames rise upward against gravity due to hot-gas buoyancy.
   - When the phone tilts left (`accelX < 0`), gravity pulls left, causing buoyancy to push the flame **right** (`flameTiltX > 0`).
   - Relationship:
     $$\text{rawTiltX} = -\text{clamp}\left(\frac{a_x}{9.8}, -1.0, 1.0\right)$$
     $$\text{rawTiltY} = -\text{clamp}\left(\frac{a_y}{9.8}, -1.0, 1.0\right)$$

2. **Inertia & Exponential Low-Pass Filtering**:
   To prevent high-frequency hardware sensor jitters while preserving smooth aerodynamic fluid lag:
   $$\text{smoothedTilt} \leftarrow \text{smoothedTilt} + (\text{rawTilt} - \text{smoothedTilt}) \times \alpha$$
   where $\alpha \approx 0.15$ per frame (60Hz).

3. **Motion Impulse / Wind Shear**:
   Rapid device swings induce apparent wind. We compute the jerk (delta acceleration):
   $$\Delta a = \|\mathbf{a}_{t} - \mathbf{a}_{t-1}\|$$
   When $\Delta a > \text{threshold}$, the flame height compresses and lean increases, mimicking the flame being blown back by air resistance.

4. **Desktop & Simulator Fallback**:
   When hardware sensors are not available (e.g. running on desktop or web simulator), user touch/pointer drag directly modulates `targetTilt`, ensuring 100% testability across all platforms.

---

### 4.3. GLSL Procedural Flame Shader (`assets/shaders/flame.frag`)

- Executed on the GPU via Flutter's `ui.FragmentProgram`.
- **Inputs (Uniforms)**:
  - `uResolution` (`vec2`): viewport dimensions.
  - `uTime` (`float`): running seconds.
  - `uTilt` (`vec2`): smoothed tilt vector $(-1.0 \le x, y \le 1.0)$.
  - `uInnerColor` (`vec3`): RGB normalized (0.0 - 1.0).
  - `uMainColor` (`vec3`): RGB normalized (0.0 - 1.0).
  - `uOuterColor` (`vec3`): RGB normalized (0.0 - 1.0).
  - `uIntensity` (`float`): flicker factor (0.0 - 1.5).
- **Procedural Technique**:
  1. Base teardrop shape generated by vertical gradient & quadratic curve centered at wick origin.
  2. Coordinate distortion: higher points on the $y$-axis are displaced horizontally by $x \propto \text{uTilt.x} \times (1.0 - y)^2$.
  3. 3D Simplex / Fractal Brownian Motion (FBM) with upward convective translation ($y - \text{uTime} \times 3.0$) carves licking tongues and dynamic flame edges.
  4. Radial density thresholding interpolates between `uInnerColor`, `uMainColor`, and `uOuterColor` with alpha decay into transparency.

---

### 4.4. Scalable Vector Lighter Bodies (`lib/widgets/lighter_body_widget.dart`)

- **Bic Style**: Rounded oval casing, textured thumb flick lever, cylindrical spark wheel with vertical knurling, flame wick orifice.
- **Zippo Style**: Brushed metallic rectangular body, open flip lid angled to the left, perforated chimney screen with 8 circular draft holes, flint wheel.
- **Utility Style**: Elongated tapered chrome wand with air mix holes and curved trigger grip.
- All drawn via crisp Flutter vector `CustomPainter` paths, ensuring retina sharpness at any screen resolution.

---

### 4.5. User Interface & Ambient Atmosphere (`lib/screens/concert_screen.dart`)

- **Dark Concert Ambiance**: Near-black background with dynamic radial glow that synchronizes with the flame's flicker and active color palette.
- **Interactivity**:
  - Tap spark wheel or swipe vertically to strike/ignite or blow out the lighter.
  - Subtle haptic feedback (`HapticFeedback.mediumImpact()`) on strike.
  - Tap minimal gear icon or swipe up from bottom edge to reveal `CustomizerSheet`.
- **Customizer Sheet**:
  - Frosted glass (`BackdropFilter`) minimalist card.
  - Horizontal selector for Lighter Skins.
  - Circular color swatches for Flame Profiles.
  - Real-time instant preview with zero lag.

---

## 5. Verification & Testing Plan

1. **Unit Tests**:
   - `test/sensor_filter_test.dart`: Verifies low-pass filter mathematical convergence, clamp boundaries, and jerk impulse response.
   - `test/models_test.dart`: Verifies skin data integrity, wick offsets, flame color vector conversion, and state transitions.
2. **Widget Tests**:
   - `test/concert_screen_test.dart`: Verifies ignition toggle, customizer sheet open/close, skin selection updates, and widget lifecycle.
3. **End-to-End Simulation**:
   - Interactive simulator testing on macOS Desktop and Chrome Web with DevTools Sensors panel (emulating tilt angles -45° to +45°).
   - Validation of 60 FPS rendering under continuous motion.
