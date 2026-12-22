# ConcertLighter 🔥

A minimalist, high-performance mobile application engineered to replicate the nostalgic experience of holding a lighter at a concert. Features a physics-based procedural gas flame that reacts dynamically to device tilt and movement, paired with customizable lighter bodies and chemical flame color profiles.

---

## Features

- **Procedural GPU Flame Engine**: Custom GLSL fragment shader (`assets/shaders/flame.frag`) using Fractional Brownian Motion (FBM) turbulence, upward convection, and multi-tier combustion color gradients rendered at 60+ FPS via Flutter's `ui.FragmentProgram`.
- **Buoyancy & Inertia Physics**: Converts real accelerometer vectors into hot-air buoyancy (flame rises opposite gravity) and filters movement with an exponential low-pass filter ($\alpha = 0.15$) for organic fluid inertia.
- **4 Iconic Lighter & Candle Skins**: Crisp, photorealistic renderings of classic lighter bodies and a wax candle:
  - **Classic**: Translucent resin casing, metallic hood, spark wheel, and oval wick.
  - **Flip-Top**: Heavy brushed chrome, open hinged lid silhouette, and windproof perforated chimney with draft holes.
  - **Utility Wand**: Long matte nozzle barrel, black handle grip, red fuel trigger, and piezo spark chamber.
  - **Wax Candle**: Blender-rendered ivory paraffin wax candle with concave melted pool, and organic rim.
- **8 Chemical Flame Profiles & Custom Color Wheel**: Switch between authentic chemical fuel spectra (**Butane**, **Naphtha**, **Boric Acid**, **Strontium**, **Copper**, **Potassium**, **Magnesium**, **Sodium**) or dial in any custom hue with an interactive HSV color wheel and recent color history.
- **Synthesized Foley Sound Effects**: Skin-specific audio cues (Classic flint scrape and gas ignition, Flip-Top flint friction and whoosh, Flip-Top lid open/close clink and snap, Utility Wand piezo click, Wax Candle match strike and wick catch, and flame extinguish puff) with a quick mute toggle.
- **Privacy-First Blow to Extinguish**: Opt-in real-time microphone amplitude detection active only while ignited, with zero disk storage and zero network transmission.
- **Pass-Through Camera Stage**: Optional live venue camera pass-through background with dark vignette contrast overlay.
- **Dynamic Ambient Atmosphere**: Radial stage lighting subtly illuminates the concert background in sync with flame flicker, tilt, and active color palette.
- **Frosted Customizer Drawer**: Minimalist `BackdropFilter` bottom sheet for seamless real-time switching between skins, flame profiles, zoom levels, and toggles with tactile haptic feedback.
- **Virtual Tilt Emulation**: Built-in drag/pan gesture fallback allowing full simulation on desktop and browser without physical sensors.

---

## Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>= 3.27.0`)
- Optional for mobile targets:
  - Android SDK & JDK 17+ (for Android builds/emulators)
  - Xcode & CocoaPods (for iOS builds/simulators on macOS)

---

## Quick Start

### 1. Install Dependencies

```bash
flutter pub get
```

If you plan to contribute, also install the commit message tooling and Git hooks (requires Node.js 22):

```bash
npm ci
```

### 2. Run All Tests

To run the complete unit and widget test suite:

```bash
flutter test
```

To run tests with code coverage:

```bash
flutter test --coverage
```

To run static analysis and lint checks:

```bash
flutter analyze
```

### 3. Update Dependencies

To upgrade dependencies, run tests and analysis, and commit automatically:

```bash
./scripts/update-dependencies.sh
```

Pass `--no-major` to stay within existing major version constraints.

---

## Running Locally

### Option A: Web with Chrome Sensors Simulator (Recommended)

Running on Chrome allows you to test both mouse-drag tilting and Chrome DevTools' simulated hardware accelerometer/gyroscope:

```bash
flutter run -d chrome
```

#### How to Simulate Hardware Sensors in Chrome:
1. Once Chrome opens, open **Developer Tools** (`Cmd + Option + I` on macOS or `Ctrl + Shift + I` on Linux/Windows).
2. Open the Command Menu by pressing `Cmd + Shift + P` (macOS) or `Ctrl + Shift + P` (Linux/Windows).
3. Type `Show Sensors` and press **Enter**.
4. In the **Sensors** panel at the bottom:
   - Under **Orientation**, choose presets (e.g. *Portrait*, *Landscape*) or drag the 3D phone model.
   - Watch the flame tilt realistically in response to simulated gravity!
5. You can also click and drag directly on the app screen to use the built-in gesture tilt fallback.

---

### Option B: macOS Desktop App

> **Note**: If the `macos/` directory is not present locally, run `flutter create --platforms=macos .` first.

Run directly as a native desktop application:

```bash
flutter run -d macos
```

Click and drag anywhere on the screen to emulate tilting the lighter.

---

### Option C: Mobile Device or Emulator

#### Android:
Ensure your Android device is connected with USB Debugging enabled, or launch an Android emulator, then run:

```bash
flutter run -d android
```

To build a standalone debug APK:

```bash
flutter build apk --debug
```
The APK will be output to `build/app/outputs/flutter-apk/app-debug.apk`.

#### iOS:
> **Note**: If `ios/Runner.xcodeproj` is not present locally, run `flutter create --platforms=ios .` first.

Launch an iOS Simulator or connect an iPhone, then run:

```bash
flutter run -d ios
```

---

## In-App Controls & Gestures

| Action | Control |
|---|---|
| **Ignite / Extinguish** | Tap the lighter's spark wheel / flint / trigger, or tap the flame icon in the top-left corner. |
| **Blow to Extinguish** | Blow into device microphone (when Blow to Extinguish is enabled), or invert device 180°. |
| **Tilt Flame** | Physically tilt your phone, use Chrome DevTools Sensors, or click & drag on the screen. |
| **Zoom Toggle** | Double-tap screen or use View chips in customizer. |
| **Camera Background** | Tap the video camera button in top action bar or toggle in customizer. |
| **Mute / Unmute Sound** | Tap the sound icon (`volume_up` / `volume_off`) in the top action bar or toggle in customizer. |
| **Toggle Microphone** | Tap the microphone icon (`mic` / `mic_off`) in the top action bar or toggle in customizer. |
| **Open Customizer** | Tap the **tune icon** (`tune_rounded`) in the top-right corner. |
| **Switch Lighter Skin** | In the customizer drawer, select **Classic**, **Flip-Top**, **Utility Wand**, or **Wax Candle**. |
| **Change Flame Color** | In the customizer drawer, tap any chemical flame profile swatch (**Butane**, **Naphtha**, **Boric Acid**, **Strontium**, **Copper**, **Potassium**, **Magnesium**, **Sodium**) or open the radial color dial for custom hues. |

---

## Project Structure

```
lib/
├── main.dart                      # App entry point, dependency injection & provider graph
├── data/
│   ├── repositories/              # Skin, profile, color history, and stage preferences repositories
│   │   └── stage_preferences_repository.dart
│   └── services/                  # Sensors, haptics, color storage, camera, audio, and breath detection
│       ├── audio_service.dart
│       └── breath_detection_service.dart
├── domain/
│   └── models/                    # Immutable domain entities (LighterSkin, FlameProfile, LighterZoom)
└── ui/
    ├── core/                      # Flame GLSL painter/widget, ambient glow, lighting overlay
    └── features/
        ├── concert_stage/         # Main stage view, lighter body, camera background & view model
        └── customizer/            # Frosted drawer, radial color dial, adaptive dialogs
assets/
├── audio/                         # Synthesized Foley sound assets (Classic, Flip-Top, Wand, Candle, Extinguish)
├── images/                        # High-DPI lighter body and lid textures
└── shaders/
    └── flame.frag                 # Custom GLSL runtime fragment shader
test/
├── data/                          # Unit tests for repositories and hardware services
├── test_helpers/                  # Consolidated test doubles (fakes for audio, mic, camera, stage)
├── concert_screen_test.dart       # Integration widget tests for gestures & UI
├── customizer_test.dart           # Widget tests for customizer sheet & state updates
├── flame_painter_test.dart        # Painter repaint logic & shader fallback tests
├── lighter_body_test.dart         # Vector lighter body rendering tests
├── models_test.dart               # Models, catalogs & state transition unit tests
├── sensor_filter_test.dart        # Buoyancy math, clamping & low-pass filter tests
└── widget_test.dart               # App smoke test
```

---

## Privacy

ConcertLighter collects nothing. The microphone is used only when you turn on **Blow to Extinguish**, and only while the lighter is lit and the app is in the foreground; audio levels are processed in memory and never written to disk or sent anywhere. The camera is used only when you turn on the camera background. Preferences are stored locally on the device.

---

## Contributing

Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) for the development setup, checks, and commit message rules, and follow the [Code of Conduct](CODE_OF_CONDUCT.md). Report security issues privately as described in [SECURITY.md](SECURITY.md). Notable changes are listed in [CHANGELOG.md](CHANGELOG.md).

---

## License

Copyright (C) 2026 Milo Casagrande

ConcertLighter is licensed under the [Mozilla Public License 2.0](LICENSE). You can use, modify, and distribute it, including as part of a larger work under other terms. If you distribute modified versions of MPL-covered files, their source must stay available under the MPL.

The AI-generated lighter images are dedicated to the public domain under CC0 1.0; see [assets/README.md](assets/README.md).

The software is provided "as is", without warranty of any kind. See [LICENSE](LICENSE) for the full terms.
