# AGENTS.md — ConcertLighter Contributor Guide

A minimalist, high-performance Flutter mobile application replicating the nostalgic concert lighter experience with procedural GPU flame shaders, accelerometer physics, and synthesized Foley audio.

## Architecture (MVVM)

The project follows clean, decoupled Model-View-ViewModel architecture across three primary layers:

- **`lib/domain/models/`**: Pure immutable domain models (`LighterSkin`, `FlameProfile`, `LighterZoom`). Zero Flutter UI widget dependencies.
- **`lib/data/`**:
  - `repositories/`: Persistence abstractions (`StagePreferencesRepository`, `LighterSkinRepository`, `FlameProfileRepository`, `ColorHistoryRepository`).
  - `services/`: Hardware, platform, and audio/mic interfaces (`SensorService`, `HapticService`, `CameraService`, `AudioService`, `BreathDetectionService`, `ColorStorageService`, `WakelockService`).
- **`lib/ui/`**:
  - `core/`: Procedural GLSL flame widget/painter (`FlameWidget`, `FlamePainter`), radial ambient stage glow (`AmbientGlowWidget`), and dynamic lighter body specular overlay (`LighterLightingOverlay`).
  - `features/concert_stage/`: `ConcertScreen`, vector lighter body rendering (`LighterBodyWidget`), live camera feed background (`CameraBackgroundWidget`), and `ConcertStageViewModel` (`ChangeNotifier`).
  - `features/customizer/`: Frosted backdrop bottom sheet (`CustomizerSheet`), radial HSV color dial dialog (`ColorDialWidget`), and setting toggles.

## Essential Commands

```bash
flutter pub get               # Install dependencies
npm ci                        # Install commitlint and Git hooks
dart analyze                  # Static analysis & lints (zero warnings policy)
flutter test                  # Run unit & widget test suite
flutter test --coverage       # Run tests with LCOV coverage report
./scripts/update-dependencies.sh # Automated dependency update script
```

## Settled Architectural Invariants (ADRs)

1. **Procedural 2.5D Shader Engine (ADR-002)**: We reject heavyweight 3D mesh engines (Unity, Filament) in favor of a custom GLSL fragment shader (`assets/shaders/flame.frag`) driven by `FragmentProgram` paired with a 2D vector lighter body and `ShaderMask(BlendMode.srcATop)` specular lighting. This delivers 60+ FPS with near-instant boot and minimal battery drain.
2. **Synthesized Foley Audio Engine (ADR-001)**: Authentic physical lighter interactions are reinforced by low-latency one-shot audio assets via `AudioService` (Classic ignite, Flip-Top ignite, Flip-Top lid open/close, Utility Wand piezo click, Wax Candle match strike, extinguish puff) using a round-robin `AudioPlayer` pool (`audioplayers: ^6.1.0`). Continuous ambient flame looping was omitted to conserve battery and eliminate loop artifacts.
3. **Privacy-First Breath Blowout (ADR-003)**: Microphone blowout detection is strictly opt-in and samples in-memory PCM16 audio only when the lighter is ignited and in the foreground. No audio data is ever written to disk or transmitted across the network. `FlutterBreathDetectionService.startListening()` checks permissions non-interactively (`request: false`). Physical 180° device inversion blowout (`SensorFilter`) remains 100% functional without microphone permissions.
4. **Scoped UI Rebuilds & Headless Testability**: `ConcertStageViewModel` isolates tilt updates and tick streams from heavy UI rebuilds via `Selector` widgets. All platform services (`AudioService`, `BreathDetectionService`, `CameraService`, `WakelockService`) provide deterministic fakes under `test/test_helpers/` for headless testing without native plugins.

## Git Workflow, Commits, and Licensing

- **Never work directly on `main`.** Carry out all changes on a dedicated feature or fix branch inside an isolated `git worktree` (e.g., `git worktree add ../ConcertLighter-<branch> -b <type>/<topic> main`).
- **Open a Pull Request.** Submit and integrate all work into `main` via a Pull Request; never push directly to `main`.
- Commit messages follow Conventional Commits and are checked by commitlint (`commitlint.config.mjs`). `Co-Authored-By` trailers are rejected; see [CONTRIBUTING.md](CONTRIBUTING.md).
- The project is licensed under MPL-2.0. New source files start with SPDX headers (`SPDX-FileCopyrightText` and `SPDX-License-Identifier: MPL-2.0`).
