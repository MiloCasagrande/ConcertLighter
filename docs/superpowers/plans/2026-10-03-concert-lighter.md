# ConcertLighter Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build "ConcertLighter", a cross-platform mobile application in Flutter that renders a realistic, physics-based gas flame reacting to device tilt and movement, featuring customizable lighter bodies (Bic, Zippo, Utility) and dynamic flame color palettes.

**Architecture:** A reactive Flutter architecture where hardware/simulated accelerometer events flow through an exponential low-pass filter into a GPU-accelerated GLSL fragment shader (`ui.FragmentProgram`), layered above scalable vector lighter skins and below a minimalist frosted-glass customizer drawer.

**Tech Stack:** Flutter 3.x+ (Dart), GLSL Fragment Shaders (`flutter.shaders`), `sensors_plus`, `provider`.

**Spec:** [2026-10-03-concert-lighter-design.md](../specs/2026-10-03-concert-lighter-design.md)

## Global Constraints

- Platform targets: Android (primary), iOS (secondary), Web/macOS (simulator & rapid testing).
- Permissions: Accelerometer/motion sensors only; no sensitive permissions (Camera, Location, etc.).
- Performance: 60+ FPS continuous rendering on GPU via `ui.FragmentProgram` shader.
- Sensor Physics: Hot air buoyancy dictates that the flame leans opposite to gravity vector, smoothed by exponential inertia filter ($\alpha = 0.15$).
- Simulator Support: Must allow manual drag/tilt emulation in simulator/desktop/browser environments.
- Code hygiene: Modular, clean code, TDD coverage for models, sensor math, and UI state.

---

### Task 1: Environment Setup & Flutter Scaffolding

**Files:**
- Create: `pubspec.yaml`
- Create: `analysis_options.yaml`
- Create: `lib/main.dart`
- Create: `test/widget_test.dart`

**Interfaces:**
- Consumes: Flutter SDK, dependencies (`sensors_plus: ^6.1.1`, `provider: ^6.1.2`).
- Produces: Initialized, compiling Flutter project ready for custom shaders and test runs.

- [ ] **Step 1: Check/install Flutter SDK**

Run check:
```bash
which flutter || brew install --cask flutter
```

- [ ] **Step 2: Initialize Flutter project configuration**

Write `pubspec.yaml`:
```yaml
name: concert_lighter
description: "A realistic concert lighter with physics-based flame and customizable skins."
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.3.0 <4.0.0'
  flutter: '>=3.19.0'

dependencies:
  flutter:
    sdk: flutter
  sensors_plus: ^6.1.1
  provider: ^6.1.2

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0

flutter:
  uses-material-design: true
  shaders:
    - assets/shaders/flame.frag
```

- [ ] **Step 3: Create analysis options and initial main placeholder**

Write `analysis_options.yaml`:
```yaml
include: package:flutter_lints/flutter.yaml
linter:
  rules:
    prefer_const_constructors: true
    prefer_const_declarations: true
```

Write `lib/main.dart`:
```dart
import 'package:flutter/material.dart';

void main() {
  runApp(const ConcertLighterApp());
}

class ConcertLighterApp extends StatelessWidget {
  const ConcertLighterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'ConcertLighter',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text(
            'ConcertLighter',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Create dummy shader asset to allow clean flutter pub get & build**

Create `assets/shaders/flame.frag`:
```glsl
#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uResolution;
uniform float uTime;
uniform vec2 uTilt;
uniform vec3 uInnerColor;
uniform vec3 uMainColor;
uniform vec3 uOuterColor;
uniform float uIntensity;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uResolution;
  fragColor = vec4(uMainColor, 1.0);
}
```

- [ ] **Step 5: Verify project builds and passes smoke test**

Run:
```bash
flutter pub get && flutter test
```
Expected: All tests pass.

- [ ] **Step 6: Commit**

```bash
git add pubspec.yaml analysis_options.yaml lib/main.dart assets/shaders/flame.frag
git commit -m "chore: scaffold Flutter project structure and shader configuration"
```

---

### Task 2: Data Models & State Management

**Files:**
- Create: `lib/models/lighter_skin.dart`
- Create: `lib/models/flame_profile.dart`
- Create: `lib/models/lighter_state.dart`
- Create: `test/models_test.dart`

**Interfaces:**
- Consumes: `flutter/material.dart`.
- Produces:
  - `LighterSkin`: catalog (`defaultSkins`) with Bic, Zippo, Utility skins.
  - `FlameProfile`: catalog (`defaultProfiles`) with Classic Orange, Electric Blue, Emerald Green, Synth Purple, Solar White.
  - `LighterState`: `ChangeNotifier` providing `activeSkin`, `activeProfile`, `isIgnited`, `flickerIntensity`, `toggleIgnition()`, `setSkin()`, `setProfile()`.

- [ ] **Step 1: Write failing unit test for models and state**

Write `test/models_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/models/lighter_skin.dart';
import 'package:concert_lighter/models/flame_profile.dart';
import 'package:concert_lighter/models/lighter_state.dart';

void main() {
  group('Models & State Tests', () {
    test('defaultSkins contains at least Bic, Zippo, and Utility', () {
      expect(LighterSkin.defaultSkins.length, greaterThanOrEqualTo(3));
      final ids = LighterSkin.defaultSkins.map((s) => s.id).toList();
      expect(ids, containsAll(['skin_bic_classic', 'skin_zippo_brushed', 'skin_utility_wand']));
    });

    test('defaultProfiles contains vibrant flame profiles with valid colors', () {
      expect(FlameProfile.defaultProfiles.length, greaterThanOrEqualTo(5));
      final classic = FlameProfile.defaultProfiles.firstWhere((p) => p.id == 'flame_classic_orange');
      expect(classic.innerCoreColor, isNotNull);
      expect(classic.mainBodyColor, isNotNull);
      expect(classic.outerHaloColor, isNotNull);
    });

    test('LighterState updates skin, profile, and ignition status', () {
      final state = LighterState();
      expect(state.isIgnited, true);

      state.toggleIgnition();
      expect(state.isIgnited, false);

      final zippo = LighterSkin.defaultSkins.firstWhere((s) => s.id == 'skin_zippo_brushed');
      state.setSkin(zippo);
      expect(state.activeSkin.id, 'skin_zippo_brushed');

      final blue = FlameProfile.defaultProfiles.firstWhere((p) => p.id == 'flame_electric_blue');
      state.setProfile(blue);
      expect(state.activeProfile.id, 'flame_electric_blue');
    });
  });
}
```

- [ ] **Step 2: Run test to verify failure**

Run: `flutter test test/models_test.dart`
Expected: Compilation failure because files do not exist yet.

- [ ] **Step 3: Implement `LighterSkin`, `FlameProfile`, and `LighterState`**

Write `lib/models/lighter_skin.dart`:
```dart
import 'package:flutter/material.dart';

enum LighterBodyType { bic, zippo, utility }

class LighterSkin {
  final String id;
  final String name;
  final String description;
  final LighterBodyType bodyType;
  final Color primaryColor;
  final Color secondaryColor;
  final Offset wickAnchorRatio; // (x, y) relative to bounds (0.0 to 1.0)

  const LighterSkin({
    required this.id,
    required this.name,
    required this.description,
    required this.bodyType,
    required this.primaryColor,
    required this.secondaryColor,
    required this.wickAnchorRatio,
  });

  static const List<LighterSkin> defaultSkins = [
    LighterSkin(
      id: 'skin_bic_classic',
      name: 'Classic Bic',
      description: 'Iconic translucent resin body with steel spark wheel',
      bodyType: LighterBodyType.bic,
      primaryColor: Color(0xFFE53935),
      secondaryColor: Color(0xFFB0BEC5),
      wickAnchorRatio: Offset(0.5, 0.28),
    ),
    LighterSkin(
      id: 'skin_zippo_brushed',
      name: 'Brushed Zippo',
      description: 'Heavy brushed chrome casing with windproof chimney',
      bodyType: LighterBodyType.zippo,
      primaryColor: Color(0xFFCFD8DC),
      secondaryColor: Color(0xFF90A4AE),
      wickAnchorRatio: Offset(0.5, 0.25),
    ),
    LighterSkin(
      id: 'skin_utility_wand',
      name: 'Utility Wand',
      description: 'Long-reach candle & concert wand with trigger grip',
      bodyType: LighterBodyType.utility,
      primaryColor: Color(0xFF263238),
      secondaryColor: Color(0xFFECEFF1),
      wickAnchorRatio: Offset(0.5, 0.18),
    ),
  ];
}
```

Write `lib/models/flame_profile.dart`:
```dart
import 'package:flutter/material.dart';

class FlameProfile {
  final String id;
  final String name;
  final Color innerCoreColor;
  final Color mainBodyColor;
  final Color outerHaloColor;
  final double defaultIntensity;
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

  static const List<FlameProfile> defaultProfiles = [
    FlameProfile(
      id: 'flame_classic_orange',
      name: 'Classic Concert',
      innerCoreColor: Color(0xFFE0F7FA), // pale cyan core
      mainBodyColor: Color(0xFFFF9100),  // intense amber orange
      outerHaloColor: Color(0xFFFF3D00), // warm red-orange halo
    ),
    FlameProfile(
      id: 'flame_electric_blue',
      name: 'Electric Blue',
      innerCoreColor: Color(0xFFFFFFFF),
      mainBodyColor: Color(0xFF00E5FF),
      outerHaloColor: Color(0xFF2979FF),
    ),
    FlameProfile(
      id: 'flame_emerald_green',
      name: 'Emerald Green',
      innerCoreColor: Color(0xFFE8F5E9),
      mainBodyColor: Color(0xFF00E676),
      outerHaloColor: Color(0xFF1B5E20),
    ),
    FlameProfile(
      id: 'flame_synth_purple',
      name: 'Synthwave Purple',
      innerCoreColor: Color(0xFFFCE4EC),
      mainBodyColor: Color(0xFFF50057),
      outerHaloColor: Color(0xFF651FFF),
    ),
    FlameProfile(
      id: 'flame_solar_white',
      name: 'Solar White',
      innerCoreColor: Color(0xFFFFFFFF),
      mainBodyColor: Color(0xFFFFF9C4),
      outerHaloColor: Color(0xFFFFD54F),
    ),
  ];
}
```

Write `lib/models/lighter_state.dart`:
```dart
import 'package:flutter/material.dart';
import 'lighter_skin.dart';
import 'flame_profile.dart';

class LighterState extends ChangeNotifier {
  LighterSkin _activeSkin = LighterSkin.defaultSkins.first;
  FlameProfile _activeProfile = FlameProfile.defaultProfiles.first;
  bool _isIgnited = true;
  double _flickerIntensity = 1.0;

  LighterSkin get activeSkin => _activeSkin;
  FlameProfile get activeProfile => _activeProfile;
  bool get isIgnited => _isIgnited;
  double get flickerIntensity => _flickerIntensity;

  void toggleIgnition() {
    _isIgnited = !_isIgnited;
    notifyListeners();
  }

  void setSkin(LighterSkin skin) {
    _activeSkin = skin;
    notifyListeners();
  }

  void setProfile(FlameProfile profile) {
    _activeProfile = profile;
    notifyListeners();
  }

  void setFlickerIntensity(double intensity) {
    _flickerIntensity = intensity.clamp(0.2, 2.0);
    notifyListeners();
  }
}
```

- [ ] **Step 4: Run tests to verify passing**

Run: `flutter test test/models_test.dart`
Expected: PASS (3/3 tests passing).

- [ ] **Step 5: Commit**

```bash
git add lib/models/ test/models_test.dart
git commit -m "feat: implement LighterSkin, FlameProfile, and LighterState models"
```

---

### Task 3: Motion Engine & Sensor Service with Inertia Filtering

**Files:**
- Create: `lib/services/sensor_service.dart`
- Create: `test/sensor_filter_test.dart`

**Interfaces:**
- Consumes: `sensors_plus`, Dart async streams.
- Produces:
  - `SensorFilter`: pure mathematical filter computing buoyancy-based tilt, exponential smoothing, and jerk impulse.
  - `SensorService`: manages accelerometer subscription and exposes `Stream<Offset> tiltStream`, current `Offset currentTilt`, and `setManualTilt(double x, double y)` for simulator testing.

- [ ] **Step 1: Write failing unit tests for sensor filter math**

Write `test/sensor_filter_test.dart`:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/services/sensor_service.dart';

void main() {
  group('SensorFilter Math Tests', () {
    late SensorFilter filter;

    setUp(() {
      filter = SensorFilter(smoothingFactor: 0.2);
    });

    test('converts gravity to hot-air buoyancy (opposite direction)', () {
      // Tilting device left: gravity pulls in negative X direction (-9.8 m/s^2)
      // Buoyancy pushes hot gas in positive X direction (+1.0)
      final rawTilt = filter.computeRawTilt(ax: -9.8, ay: 0.0);
      expect(rawTilt.dx, closeTo(1.0, 0.01));
      expect(rawTilt.dy, closeTo(0.0, 0.01));
    });

    test('clamps tilt within [-1.0, 1.0]', () {
      final rawTilt = filter.computeRawTilt(ax: 25.0, ay: -30.0);
      expect(rawTilt.dx, -1.0);
      expect(rawTilt.dy, 1.0);
    });

    test('exponential smoothing smoothly approaches target', () {
      filter.update(ax: -9.8, ay: 0.0); // Step 1 towards dx = 1.0
      expect(filter.currentTilt.dx, closeTo(0.2, 0.01));

      // After multiple updates, it converges
      for (int i = 0; i < 20; i++) {
        filter.update(ax: -9.8, ay: 0.0);
      }
      expect(filter.currentTilt.dx, closeTo(1.0, 0.01));
    });

    test('manual tilt overrides sensor input for simulator', () {
      filter.setManualTilt(0.75, -0.5);
      expect(filter.currentTilt.dx, closeTo(0.75, 0.01));
      expect(filter.currentTilt.dy, closeTo(-0.5, 0.01));
    });
  });
}
```

- [ ] **Step 2: Run test to verify failure**

Run: `flutter test test/sensor_filter_test.dart`
Expected: Compilation failure because `SensorFilter` does not exist yet.

- [ ] **Step 3: Implement `SensorFilter` and `SensorService`**

Write `lib/services/sensor_service.dart`:
```dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

class SensorFilter {
  final double smoothingFactor;
  Offset _currentTilt = Offset.zero;
  Offset _previousAccel = Offset.zero;
  double _jerk = 0.0;

  SensorFilter({this.smoothingFactor = 0.15});

  Offset get currentTilt => _currentTilt;
  double get jerk => _jerk;

  Offset computeRawTilt({required double ax, required double ay}) {
    // Normal gravity is 9.8 m/s^2.
    // Hot air buoyancy rises OPPOSITE to gravity vector:
    final double normX = -(ax / 9.8).clamp(-1.0, 1.0);
    final double normY = -(ay / 9.8).clamp(-1.0, 1.0);
    return Offset(normX, normY);
  }

  void update({required double ax, required double ay}) {
    final raw = computeRawTilt(ax: ax, ay: ay);
    
    // Calculate jerk (change in acceleration magnitude) for swing wind simulation
    final currentAccel = Offset(ax, ay);
    _jerk = (currentAccel - _previousAccel).distance;
    _previousAccel = currentAccel;

    // Exponential low-pass filter: s_t = s_{t-1} + alpha * (x_t - s_{t-1})
    _currentTilt = Offset(
      _currentTilt.dx + (raw.dx - _currentTilt.dx) * smoothingFactor,
      _currentTilt.dy + (raw.dy - _currentTilt.dy) * smoothingFactor,
    );
  }

  void setManualTilt(double x, double y) {
    _currentTilt = Offset(x.clamp(-1.0, 1.0), y.clamp(-1.0, 1.0));
  }
}

class SensorService {
  final SensorFilter _filter = SensorFilter();
  final StreamController<Offset> _tiltController = StreamController<Offset>.broadcast();
  StreamSubscription<AccelerometerEvent>? _subscription;
  bool _manualOverride = false;

  SensorService() {
    _initSensorStream();
  }

  Stream<Offset> get tiltStream => _tiltController.stream;
  Offset get currentTilt => _filter.currentTilt;
  double get currentJerk => _filter.jerk;

  void _initSensorStream() {
    try {
      _subscription = accelerometerEventStream().listen(
        (AccelerometerEvent event) {
          if (!_manualOverride) {
            _filter.update(ax: event.x, ay: event.y);
            _tiltController.add(_filter.currentTilt);
          }
        },
        onError: (_) {
          // Hardware sensors not available (e.g. desktop/web simulator)
          // Silent fallback to manual/gesture tilt
        },
        cancelOnError: false,
      );
    } catch (_) {
      // Sensors not supported on this platform
    }
  }

  void setManualTilt(double x, double y) {
    _manualOverride = true;
    _filter.setManualTilt(x, y);
    _tiltController.add(_filter.currentTilt);
  }

  void releaseManualOverride() {
    _manualOverride = false;
  }

  void dispose() {
    _subscription?.cancel();
    _tiltController.close();
  }
}
```

- [ ] **Step 4: Run tests to verify passing**

Run: `flutter test test/sensor_filter_test.dart`
Expected: PASS (4/4 tests passing).

- [ ] **Step 5: Commit**

```bash
git add lib/services/ test/sensor_filter_test.dart
git commit -m "feat: implement SensorFilter and SensorService with inertia low-pass filtering"
```

---

### Task 4: GLSL Procedural Flame Fragment Shader

**Files:**
- Modify: `assets/shaders/flame.frag`
- Create: `lib/widgets/flame_painter.dart`
- Create: `lib/widgets/flame_widget.dart`
- Create: `test/flame_painter_test.dart`

**Interfaces:**
- Consumes: `ui.FragmentProgram`, `ui.FragmentShader`, `FlameProfile`, `currentTilt` (Offset).
- Produces: `FlameWidget` rendering at 60 FPS on GPU via `CustomPaint(painter: FlamePainter)`.

- [ ] **Step 1: Write full GLSL procedural flame shader**

Write `assets/shaders/flame.frag`:
```glsl
#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uResolution;
uniform float uTime;
uniform vec2 uTilt;          // Normalized tilt vector (-1.0 to 1.0)
uniform vec3 uInnerColor;    // RGB (0.0 to 1.0)
uniform vec3 uMainColor;     // RGB (0.0 to 1.0)
uniform vec3 uOuterColor;    // RGB (0.0 to 1.0)
uniform float uIntensity;    // Flame flicker intensity (0.5 to 1.5)

out vec4 fragColor;

// Pseudo-random noise functions
float hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
             mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// 3-octave Fractional Brownian Motion (FBM)
float fbm(vec2 p) {
  float v = 0.0;
  float a = 0.5;
  mat2 rot = mat2(cos(0.5), sin(0.5), -sin(0.5), cos(0.5));
  for (int i = 0; i < 3; i++) {
    v += a * noise(p);
    p = rot * p * 2.0 + vec2(100.0);
    a *= 0.5;
  }
  return v;
}

void main() {
  vec2 uv = FlutterFragCoord().xy / uResolution;
  
  // Center coordinates horizontally at wick (0.5) and vertically from nozzle base (0.85)
  vec2 p = vec2(uv.x - 0.5, 0.85 - uv.y);
  
  if (p.y < 0.0) {
    fragColor = vec4(0.0);
    return;
  }

  // Tilt shear deformation: higher y is pulled more strongly in direction of tilt
  float tiltLean = uTilt.x * 0.45;
  p.x -= tiltLean * pow(p.y * 1.8, 1.2);

  // Upward convective turbulence
  float speed = 3.2;
  vec2 turbCoord = vec2(p.x * 3.5, p.y * 3.0 - uTime * speed);
  float turbulence = fbm(turbCoord);

  // Base flame shape: teardrop width decreases with height
  float flameWidth = 0.16 * max(0.0, 1.0 - p.y * 1.3) * (0.8 + 0.4 * turbulence);
  float distToCenter = abs(p.x);

  // Core density calculation
  float shape = smoothstep(flameWidth, 0.0, distToCenter);
  float verticalFade = smoothstep(0.75 * uIntensity, 0.05, p.y);
  float density = shape * verticalFade;

  // Add subtle dynamic flicker
  float flicker = 0.95 + 0.1 * sin(uTime * 15.0) * cos(uTime * 23.0);
  density *= flicker * uIntensity;

  // Multi-tier color gradient interpolation
  vec3 color;
  if (density > 0.65) {
    // High-heat core (inner color to main color)
    float t = (density - 0.65) / 0.35;
    color = mix(uMainColor, uInnerColor, t);
  } else if (density > 0.25) {
    // Main flame body (outer color to main color)
    float t = (density - 0.25) / 0.40;
    color = mix(uOuterColor, uMainColor, t);
  } else {
    // Dissipation rim fading to black/alpha
    color = uOuterColor;
  }

  // Alpha thresholding for crisp yet soft edges
  float alpha = smoothstep(0.05, 0.35, density);
  fragColor = vec4(color * alpha, alpha);
}
```

- [ ] **Step 2: Implement `FlamePainter` and `FlameWidget`**

Write `lib/widgets/flame_painter.dart`:
```dart
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/flame_profile.dart';

class FlamePainter extends CustomPainter {
  final ui.FragmentShader? shader;
  final double time;
  final Offset tilt;
  final FlameProfile profile;
  final double intensity;

  FlamePainter({
    required this.shader,
    required this.time,
    required this.tilt,
    required this.profile,
    required this.intensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (shader == null) {
      // Fallback procedural canvas rendering if shader is still loading
      _paintFallback(canvas, size);
      return;
    }

    // Set uniforms
    shader!.setFloat(0, size.width);
    shader!.setFloat(1, size.height);
    shader!.setFloat(2, time);
    shader!.setFloat(3, tilt.dx);
    shader!.setFloat(4, tilt.dy);

    // Inner Color (RGB normalized)
    shader!.setFloat(5, profile.innerCoreColor.red / 255.0);
    shader!.setFloat(6, profile.innerCoreColor.green / 255.0);
    shader!.setFloat(7, profile.innerCoreColor.blue / 255.0);

    // Main Color (RGB normalized)
    shader!.setFloat(8, profile.mainBodyColor.red / 255.0);
    shader!.setFloat(9, profile.mainBodyColor.green / 255.0);
    shader!.setFloat(10, profile.mainBodyColor.blue / 255.0);

    // Outer Color (RGB normalized)
    shader!.setFloat(11, profile.outerHaloColor.red / 255.0);
    shader!.setFloat(12, profile.outerHaloColor.green / 255.0);
    shader!.setFloat(13, profile.outerHaloColor.blue / 255.0);

    // Intensity
    shader!.setFloat(14, intensity);

    final paint = Paint()..shader = shader;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
  }

  void _paintFallback(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5 + tilt.dx * 30, size.height * 0.5);
    final paint = Paint()
      ..shader = ui.Gradient.radial(
        center,
        size.width * 0.35,
        [profile.innerCoreColor, profile.mainBodyColor, profile.outerHaloColor, Colors.transparent],
        [0.0, 0.4, 0.8, 1.0],
      );
    canvas.drawCircle(center, size.width * 0.35, paint);
  }

  @override
  bool shouldRepaint(covariant FlamePainter oldDelegate) {
    return oldDelegate.time != time ||
           oldDelegate.tilt != tilt ||
           oldDelegate.profile != profile ||
           oldDelegate.intensity != intensity ||
           oldDelegate.shader != shader;
  }
}
```

Write `lib/widgets/flame_widget.dart`:
```dart
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../models/flame_profile.dart';
import 'flame_painter.dart';

class FlameWidget extends StatefulWidget {
  final Offset tilt;
  final FlameProfile profile;
  final double intensity;
  final bool isIgnited;
  final Size size;

  const FlameWidget({
    super.key,
    required this.tilt,
    required this.profile,
    this.intensity = 1.0,
    this.isIgnited = true,
    this.size = const Size(200, 300),
  });

  @override
  State<FlameWidget> createState() => _FlameWidgetState();
}

class _FlameWidgetState extends State<FlameWidget> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _elapsedSeconds = 0.0;
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    _loadShader();
    _ticker = createTicker((Duration elapsed) {
      if (mounted && widget.isIgnited) {
        setState(() {
          _elapsedSeconds = elapsed.inMicroseconds / 1000000.0;
        });
      }
    });
    if (widget.isIgnited) {
      _ticker.start();
    }
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset('assets/shaders/flame.frag');
      if (mounted) {
        setState(() {
          _shader = program.fragmentShader();
        });
      }
    } catch (_) {
      // Fallback handles gracefully in test/unsupported environments
    }
  }

  @override
  void didUpdateWidget(FlameWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isIgnited != oldWidget.isIgnited) {
      if (widget.isIgnited) {
        if (!_ticker.isActive) _ticker.start();
      } else {
        if (_ticker.isActive) _ticker.stop();
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isIgnited) {
      return SizedBox(width: widget.size.width, height: widget.size.height);
    }

    return SizedBox(
      width: widget.size.width,
      height: widget.size.height,
      child: CustomPaint(
        painter: FlamePainter(
          shader: _shader,
          time: _elapsedSeconds,
          tilt: widget.tilt,
          profile: widget.profile,
          intensity: widget.intensity,
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: Write widget tests for `FlameWidget`**

Write `test/flame_painter_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/models/flame_profile.dart';
import 'package:concert_lighter/widgets/flame_widget.dart';
import 'package:concert_lighter/widgets/flame_painter.dart';

void main() {
  testWidgets('FlameWidget mounts and renders fallback cleanly without shader', (WidgetTester tester) async {
    final profile = FlameProfile.defaultProfiles.first;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlameWidget(
            tilt: const Offset(0.2, 0.0),
            profile: profile,
            isIgnited: true,
          ),
        ),
      ),
    );

    expect(find.byType(CustomPaint), findsOneWidget);

    // Verify shouldRepaint logic
    final painter1 = FlamePainter(shader: null, time: 1.0, tilt: Offset.zero, profile: profile, intensity: 1.0);
    final painter2 = FlamePainter(shader: null, time: 2.0, tilt: Offset.zero, profile: profile, intensity: 1.0);
    expect(painter2.shouldRepaint(painter1), true);
  });
}
```

- [ ] **Step 4: Run tests to verify passing**

Run: `flutter test test/flame_painter_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add assets/shaders/flame.frag lib/widgets/flame_painter.dart lib/widgets/flame_widget.dart test/flame_painter_test.dart
git commit -m "feat: implement procedural GLSL flame fragment shader and FlameWidget"
```

---

### Task 5: Scalable Vector Lighter Bodies

**Files:**
- Create: `lib/widgets/lighter_body_widget.dart`
- Create: `test/lighter_body_test.dart`

**Interfaces:**
- Consumes: `LighterSkin`.
- Produces: `LighterBodyWidget` rendering crisp vector bodies (Bic, Zippo, Utility) with authentic proportions, textures, and wick positioning.

- [ ] **Step 1: Write unit/widget tests for lighter bodies**

Write `test/lighter_body_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/models/lighter_skin.dart';
import 'package:concert_lighter/widgets/lighter_body_widget.dart';

void main() {
  testWidgets('renders Bic skin without errors', (WidgetTester tester) async {
    final bic = LighterSkin.defaultSkins.firstWhere((s) => s.id == 'skin_bic_classic');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 140,
              height: 280,
              child: LighterBodyWidget(skin: bic),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(CustomPaint), findsOneWidget);
  });

  testWidgets('renders Zippo skin without errors', (WidgetTester tester) async {
    final zippo = LighterSkin.defaultSkins.firstWhere((s) => s.id == 'skin_zippo_brushed');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 160,
              height: 260,
              child: LighterBodyWidget(skin: zippo),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(CustomPaint), findsOneWidget);
  });
}
```

- [ ] **Step 2: Implement `LighterBodyWidget` and vector painters**

Write `lib/widgets/lighter_body_widget.dart`:
```dart
import 'package:flutter/material.dart';
import '../models/lighter_skin.dart';

class LighterBodyWidget extends StatelessWidget {
  final LighterSkin skin;
  final VoidCallback? onFlickWheel;

  const LighterBodyWidget({
    super.key,
    required this.skin,
    this.onFlickWheel,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onFlickWheel,
      child: CustomPaint(
        painter: _LighterBodyPainter(skin: skin),
        size: Size.infinite,
      ),
    );
  }
}

class _LighterBodyPainter extends CustomPainter {
  final LighterSkin skin;

  _LighterBodyPainter({required this.skin});

  @override
  void paint(Canvas canvas, Size size) {
    switch (skin.bodyType) {
      case LighterBodyType.bic:
        _paintBic(canvas, size);
        break;
      case LighterBodyType.zippo:
        _paintZippo(canvas, size);
        break;
      case LighterBodyType.utility:
        _paintUtility(canvas, size);
        break;
    }
  }

  void _paintBic(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Plastic Main Body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.15, h * 0.35, w * 0.7, h * 0.65),
      Radius.circular(w * 0.18),
    );
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          skin.primaryColor.withOpacity(0.85),
          skin.primaryColor,
          skin.primaryColor.withOpacity(0.7),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(bodyRect.outerRect);
    canvas.drawRRect(bodyRect, bodyPaint);

    // Metallic Hood
    final hoodRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.22, h * 0.22, w * 0.56, h * 0.16),
      Radius.circular(w * 0.04),
    );
    final hoodPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFE0E0E0), Color(0xFF9E9E9E), Color(0xFFEEEEEE)],
      ).createShader(hoodRect.outerRect);
    canvas.drawRRect(hoodRect, hoodPaint);

    // Oval Wick Orifice
    final wickPaint = Paint()..color = const Color(0xFF212121);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.22), width: w * 0.16, height: h * 0.03),
      wickPaint,
    );

    // Spark Wheel (knurled cylinder on right side)
    final wheelRect = Rect.fromLTWH(w * 0.60, h * 0.16, w * 0.18, h * 0.10);
    final wheelPaint = Paint()..color = const Color(0xFF757575);
    canvas.drawRRect(RRect.fromRectAndRadius(wheelRect, const Radius.circular(3)), wheelPaint);
  }

  void _paintZippo(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Metallic Lower Case
    final caseRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.12, h * 0.40, w * 0.76, h * 0.60),
      Radius.circular(w * 0.06),
    );
    final casePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          skin.primaryColor,
          skin.secondaryColor,
          skin.primaryColor,
        ],
      ).createShader(caseRect.outerRect);
    canvas.drawRRect(caseRect, casePaint);

    // Windproof Chimney (Perforated Shield)
    final chimneyRect = Rect.fromLTWH(w * 0.30, h * 0.20, w * 0.40, h * 0.22);
    final chimneyPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFB0BEC5), Color(0xFF78909C)],
      ).createShader(chimneyRect);
    canvas.drawRect(chimneyRect, chimneyPaint);

    // Chimney Holes (Circular draft vents)
    final holePaint = Paint()..color = const Color(0xFF263238);
    for (int row = 0; row < 2; row++) {
      for (int col = 0; col < 3; col++) {
        canvas.drawCircle(
          Offset(w * 0.38 + col * (w * 0.12), h * 0.26 + row * (h * 0.08)),
          w * 0.035,
          holePaint,
        );
      }
    }

    // Open Lid Silhouette (angled open to the left)
    final lidPath = Path()
      ..moveTo(w * 0.12, h * 0.40)
      ..lineTo(w * 0.02, h * 0.12)
      ..lineTo(w * 0.26, h * 0.06)
      ..lineTo(w * 0.32, h * 0.35)
      ..close();
    final lidPaint = Paint()..color = skin.primaryColor.withOpacity(0.9);
    canvas.drawPath(lidPath, lidPaint);

    // Flint Spark Wheel
    canvas.drawCircle(Offset(w * 0.72, h * 0.30), w * 0.08, Paint()..color = const Color(0xFF546E7A));
  }

  void _paintUtility(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Wand Stem
    final wandRect = Rect.fromLTWH(w * 0.42, h * 0.12, w * 0.16, h * 0.45);
    final wandPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFE0E0E0), Color(0xFF9E9E9E)],
      ).createShader(wandRect);
    canvas.drawRect(wandRect, wandPaint);

    // Grip Handle
    final gripRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.20, h * 0.50, w * 0.60, h * 0.50),
      Radius.circular(w * 0.12),
    );
    final gripPaint = Paint()..color = skin.primaryColor;
    canvas.drawRRect(gripRect, gripPaint);

    // Trigger Accent
    final triggerPath = Path()
      ..addOval(Rect.fromCenter(center: Offset(w * 0.5, h * 0.62), width: w * 0.22, height: h * 0.10));
    canvas.drawPath(triggerPath, Paint()..color = const Color(0xFFE53935));
  }

  @override
  bool shouldRepaint(covariant _LighterBodyPainter oldDelegate) {
    return oldDelegate.skin != skin;
  }
}
```

- [ ] **Step 3: Run tests to verify passing**

Run: `flutter test test/lighter_body_test.dart`
Expected: PASS.

- [ ] **Step 4: Commit**

```bash
git add lib/widgets/lighter_body_widget.dart test/lighter_body_test.dart
git commit -m "feat: implement scalable vector LighterBodyWidget for Bic, Zippo, and Utility"
```

---

### Task 6: Customizer Bottom Sheet & Ambient Atmosphere

**Files:**
- Create: `lib/widgets/ambient_glow_widget.dart`
- Create: `lib/widgets/customizer_sheet.dart`
- Create: `lib/services/haptic_service.dart`
- Create: `test/customizer_test.dart`

**Interfaces:**
- Consumes: `LighterState`, `FlameProfile`, `LighterSkin`.
- Produces:
  - `AmbientGlowWidget`: radial stage lighting illuminating room according to flame color.
  - `CustomizerSheet`: bottom drawer allowing seamless switching of skins and flame colors.
  - `HapticService`: light/medium haptic feedback on selection.

- [ ] **Step 1: Write widget tests for CustomizerSheet**

Write `test/customizer_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:concert_lighter/models/lighter_state.dart';
import 'package:concert_lighter/widgets/customizer_sheet.dart';

void main() {
  testWidgets('CustomizerSheet allows selecting skin and flame profile', (WidgetTester tester) async {
    final state = LighterState();

    await tester.pumpWidget(
      ChangeNotifierProvider<LighterState>.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(
            body: CustomizerSheet(),
          ),
        ),
      ),
    );

    expect(find.text('Lighter Skin'), findsOneWidget);
    expect(find.text('Flame Color'), findsOneWidget);

    // Tap on Zippo skin
    await tester.tap(find.text('Brushed Zippo'));
    await tester.pumpAndSettle();
    expect(state.activeSkin.id, 'skin_zippo_brushed');

    // Tap on Electric Blue profile
    await tester.tap(find.text('Electric Blue'));
    await tester.pumpAndSettle();
    expect(state.activeProfile.id, 'flame_electric_blue');
  });
}
```

- [ ] **Step 2: Implement `HapticService`, `AmbientGlowWidget`, and `CustomizerSheet`**

Write `lib/services/haptic_service.dart`:
```dart
import 'package:flutter/services.dart';

class HapticService {
  static void lightClick() {
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  static void igniteFeedback() {
    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}
  }
}
```

Write `lib/widgets/ambient_glow_widget.dart`:
```dart
import 'package:flutter/material.dart';
import '../models/flame_profile.dart';

class AmbientGlowWidget extends StatelessWidget {
  final FlameProfile profile;
  final bool isIgnited;
  final Offset tilt;

  const AmbientGlowWidget({
    super.key,
    required this.profile,
    required this.isIgnited,
    required this.tilt,
  });

  @override
  Widget build(BuildContext context) {
    if (!isIgnited) return const SizedBox.shrink();

    return IgnorePointer(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(tilt.dx * 0.3, -0.2),
            radius: 1.1,
            colors: [
              profile.mainBodyColor.withOpacity(0.18),
              profile.outerHaloColor.withOpacity(0.08),
              Colors.transparent,
            ],
            stops: const [0.0, 0.45, 1.0],
          ),
        ),
      ),
    );
  }
}
```

Write `lib/widgets/customizer_sheet.dart`:
```dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/lighter_state.dart';
import '../models/lighter_skin.dart';
import '../models/flame_profile.dart';
import '../services/haptic_service.dart';

class CustomizerSheet extends StatelessWidget {
  const CustomizerSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LighterState>();

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          color: const Color(0xCC1E1E1E),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white30,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text(
                'Lighter Skin',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: LighterSkin.defaultSkins.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final skin = LighterSkin.defaultSkins[index];
                    final isSelected = skin.id == state.activeSkin.id;
                    return ChoiceChip(
                      label: Text(skin.name),
                      selected: isSelected,
                      selectedColor: skin.primaryColor.withOpacity(0.8),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.white70,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      backgroundColor: Colors.white10,
                      onSelected: (_) {
                        HapticService.lightClick();
                        state.setSkin(skin);
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Flame Color',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 52,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: FlameProfile.defaultProfiles.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final profile = FlameProfile.defaultProfiles[index];
                    final isSelected = profile.id == state.activeProfile.id;
                    return InkWell(
                      borderRadius: BorderRadius.circular(26),
                      onTap: () {
                        HapticService.lightClick();
                        state.setProfile(profile);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? profile.mainBodyColor.withOpacity(0.25) : Colors.white10,
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: isSelected ? profile.mainBodyColor : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(radius: 8, backgroundColor: profile.mainBodyColor),
                            const SizedBox(width: 8),
                            Text(
                              profile.name,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.white70,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: Run tests to verify passing**

Run: `flutter test test/customizer_test.dart`
Expected: PASS.

- [ ] **Step 4: Commit**

```bash
git add lib/widgets/ambient_glow_widget.dart lib/widgets/customizer_sheet.dart lib/services/haptic_service.dart test/customizer_test.dart
git commit -m "feat: implement CustomizerSheet, AmbientGlowWidget, and HapticService"
```

---

### Task 7: Main Concert Screen & Interactive Integration

**Files:**
- Create: `lib/screens/concert_screen.dart`
- Modify: `lib/main.dart`
- Create: `test/concert_screen_test.dart`

**Interfaces:**
- Consumes: `LighterState`, `SensorService`, `FlameWidget`, `LighterBodyWidget`, `AmbientGlowWidget`, `CustomizerSheet`.
- Produces: Integrated concert lighter app with tap-to-ignite/blow out, drag-to-tilt simulator interaction, and bottom sheet settings.

- [ ] **Step 1: Write integration widget test for ConcertScreen**

Write `test/concert_screen_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:concert_lighter/models/lighter_state.dart';
import 'package:concert_lighter/screens/concert_screen.dart';
import 'package:concert_lighter/widgets/flame_widget.dart';
import 'package:concert_lighter/widgets/lighter_body_widget.dart';

void main() {
  testWidgets('ConcertScreen renders flame, lighter body, and responds to gestures', (WidgetTester tester) async {
    final state = LighterState();

    await tester.pumpWidget(
      ChangeNotifierProvider<LighterState>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );

    expect(find.byType(FlameWidget), findsOneWidget);
    expect(find.byType(LighterBodyWidget), findsOneWidget);

    // Tap ignition toggle button
    final igniteToggle = find.byKey(const Key('ignite_toggle_button'));
    expect(igniteToggle, findsOneWidget);

    await tester.tap(igniteToggle);
    await tester.pump();
    expect(state.isIgnited, false);
  });
}
```

- [ ] **Step 2: Implement `ConcertScreen` and wire into `lib/main.dart`**

Write `lib/screens/concert_screen.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/lighter_state.dart';
import '../services/sensor_service.dart';
import '../services/haptic_service.dart';
import '../widgets/flame_widget.dart';
import '../widgets/lighter_body_widget.dart';
import '../widgets/ambient_glow_widget.dart';
import '../widgets/customizer_sheet.dart';

class ConcertScreen extends StatefulWidget {
  const ConcertScreen({super.key});

  @override
  State<ConcertScreen> createState() => _ConcertScreenState();
}

class _ConcertScreenState extends State<ConcertScreen> {
  late final SensorService _sensorService;
  Offset _tilt = Offset.zero;

  @override
  void initState() {
    super.initState();
    _sensorService = SensorService();
    _sensorService.tiltStream.listen((tilt) {
      if (mounted) {
        setState(() {
          _tilt = tilt;
        });
      }
    });
  }

  @override
  void dispose() {
    _sensorService.dispose();
    super.dispose();
  }

  void _showCustomizer() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<LighterState>(),
        child: const CustomizerSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LighterState>();
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0E),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Drag gesture allows virtual tilt emulation in simulator / desktop
        onPanUpdate: (details) {
          final dx = (details.localPosition.dx / size.width - 0.5) * 2.0;
          final dy = (details.localPosition.dy / size.height - 0.5) * 2.0;
          _sensorService.setManualTilt(dx, dy);
        },
        onPanEnd: (_) {
          _sensorService.releaseManualOverride();
        },
        child: Stack(
          children: [
            // Ambient concert room glow
            AmbientGlowWidget(
              profile: state.activeProfile,
              isIgnited: state.isIgnited,
              tilt: _tilt,
            ),

            // Center Lighter & Flame Assembly
            Center(
              child: SizedBox(
                width: 240,
                height: 520,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Dynamic Flame (anchored at lighter top)
                    Positioned(
                      top: 10,
                      child: FlameWidget(
                        tilt: _tilt,
                        profile: state.activeProfile,
                        intensity: state.flickerIntensity,
                        isIgnited: state.isIgnited,
                        size: const Size(200, 280),
                      ),
                    ),

                    // Lighter Body
                    Positioned(
                      bottom: 0,
                      child: SizedBox(
                        width: 170,
                        height: 290,
                        child: LighterBodyWidget(
                          skin: state.activeSkin,
                          onFlickWheel: () {
                            HapticService.igniteFeedback();
                            state.toggleIgnition();
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Top action bar (Ignition toggle & Help)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      key: const Key('ignite_toggle_button'),
                      icon: Icon(
                        state.isIgnited ? Icons.local_fire_department : Icons.fireplace_outlined,
                        color: state.isIgnited ? state.activeProfile.mainBodyColor : Colors.white38,
                        size: 28,
                      ),
                      onPressed: () {
                        HapticService.igniteFeedback();
                        state.toggleIgnition();
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.tune_rounded, color: Colors.white70, size: 28),
                      onPressed: _showCustomizer,
                    ),
                  ],
                ),
              ),
            ),

            // Bottom tip label
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  state.isIgnited ? 'Tilt device or drag screen to sway flame' : 'Tap spark wheel to ignite',
                  style: const TextStyle(color: Colors.white24, fontSize: 13, letterSpacing: 0.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

Update `lib/main.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'models/lighter_state.dart';
import 'screens/concert_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ConcertLighterApp());
}

class ConcertLighterApp extends StatelessWidget {
  const ConcertLighterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<LighterState>(
      create: (_) => LighterState(),
      child: MaterialApp(
        title: 'ConcertLighter',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          useMaterial3: true,
          fontFamily: 'sans-serif',
        ),
        home: const ConcertScreen(),
      ),
    );
  }
}
```

- [ ] **Step 3: Run integration test to verify passing**

Run: `flutter test test/concert_screen_test.dart`
Expected: PASS.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/concert_screen.dart lib/main.dart test/concert_screen_test.dart
git commit -m "feat: complete ConcertScreen with gesture tilt emulation and settings drawer"
```

---

### Task 8: End-to-End Simulation, Test Suite & Build Verification

**Files:**
- Test: all test files (`test/`)
- Verify: Android build / Web build configuration

**Interfaces:**
- Consumes: Complete ConcertLighter codebase.
- Produces: 100% passing test suite, successful compilation across available target platforms, verified simulator tilt response.

- [ ] **Step 1: Run full test suite**

Run: `flutter test --coverage`
Expected: 100% of unit and widget tests pass.

- [ ] **Step 2: Build / analyze application**

Run:
```bash
flutter analyze
```
Expected: No issues found.

- [ ] **Step 3: Verify simulator / web execution**

Run build or test run on available runner (e.g. `flutter build web` or `flutter run -d chrome`).

- [ ] **Step 4: Commit and finalize**

```bash
git add .
git commit -m "chore: verify test suite coverage, analyzer clean, and end-to-end simulator readiness"
```
