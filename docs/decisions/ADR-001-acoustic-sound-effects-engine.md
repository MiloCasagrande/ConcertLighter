# ADR-001: Acoustic Sound Effects Engine Architecture

## Status
Accepted

## Date
2026-10-30

## Context
ConcertLighter replicates the nostalgic physical sensation of lighters at live music concerts. While procedural GLSL shaders, accelerometer physics, and haptic vibration are implemented, the experience lacks auditory immersion. As noted in `docs/FIDELITY_APPROACHES.md`, acoustic cues (the metallic clink of a Flip-Top lid, the coarse friction of a flint wheel, the ignition whoosh of gas, and subtle flame flutter) are essential for physical realism.

We need an audio architecture that:
1. Delivers sub-30ms low-latency playback synchronized with user gestures and animations.
2. Supports cross-platform execution (iOS, Android, macOS, Web) without breaking web compilation.
3. Allows user control (opt-out mute toggle) and respects device hardware silent switches.
4. Integrates seamlessly into the existing layered MVVM architecture (`lib/data/services/`, injected into `ConcertStageViewModel`).
5. Keeps asset bloat minimal (<250 KB total compressed audio assets).

## Decision
1. **Dependency**: Use `audioplayers: ^6.1.0` configured in low-latency mode (`PlayerMode.lowLatency`) with a round-robin pool of 3 `AudioPlayer` instances for snappy one-shot Foley playback without truncation during overlapping interactions.
2. **Layering & Contracts**:
   - Define abstract `AudioService` in `lib/data/services/audio_service.dart` with methods: `playClassicIgnite()`, `playFlipTopIgnite()`, `playIgniteForBodyType(LighterBodyType)`, `playFlipTopOpen()`, `playFlipTopClose()`, `playPiezoClick()`, and `playFlameExtinguish()`.
   - Continuous `flame_flutter` looping was intentionally omitted after evaluation to preserve battery life and eliminate loop-seam artifacts.
   - Provide production `FlutterAudioService` managing the round-robin player pool.
   - Inject `AudioService` into `ConcertStageViewModel`, mirroring `HapticService` and `CameraService`.
3. **Sound Palette & Assets** (`assets/audio/`):
   - `classic_ignite.mp3` (~32 KB): Classic spark wheel scrape combined with butane gas ignition.
   - `flip_top_ignite.mp3` (~38 KB): Flip-Top spark wheel friction and flame ignition whoosh.
   - `flip_top_open.mp3` (~25 KB): Flip-Top metallic spring clink.
   - `flip_top_close.mp3` (~22 KB): Flip-Top metallic snap shut.
   - `piezo_click.mp3` (~15 KB): Utility Wand electric piezo snap.
   - `flame_extinguish.mp3` (~20 KB): Breath puff / snuff sound.
4. **User Preferences**:
   - Persist sound mute toggle in `StagePreferencesRepository` under key `stage_sound_enabled` (default: `true`).
   - Add Sound FX toggle switch in `CustomizerSheet` and a quick mute button in the top action bar.

## Alternatives Considered

### 1. `soundpool` Package
- **Pros**: Direct OpenSL ES / AudioTrack on Android and SoundPool on iOS with near-zero latency.
- **Cons**: Unmaintained web support; requires platform-specific fallbacks on Flutter Web and macOS desktop.
- **Rejected**: Incompatible with our cross-platform requirements.

### 2. Synthesizing Audio Procedurally via WebAudio / Raw PCM Stream
- **Pros**: Zero asset storage footprint.
- **Cons**: Extreme implementation complexity, CPU overhead, and potential audio stutter on low-end devices during concert rendering.
- **Rejected**: Over-engineering when 200 KB of compressed MP3 assets provides authentic recordings.

## Consequences

### Positive
- Tactile realism is elevated to match the visual fidelity of the procedural GLSL flame.
- Clean MVVM separation allows headless unit testing via a `FakeAudioService`.
- Low-latency pre-caching ensures zero frame-rate hitches when striking flint.

### Negative / Trade-offs
- Adds `audioplayers` dependency to `pubspec.yaml`.
- Adds ~200 KB of audio assets to app bundle.
