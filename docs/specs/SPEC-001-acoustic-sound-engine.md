# SPEC-001: Acoustic Sound Effects Engine

## 1. Overview & Objectives
The Acoustic Sound Effects Engine introduces synchronized auditory cues to ConcertLighter, complementing the procedural visual flame and haptic feedback to achieve maximum physical realism.

## 2. User Stories
- **US-1**: As a user striking the flint wheel on the Classic lighter, I want to hear an authentic gritty spark friction scrape and gas ignition whoosh.
- **US-2**: As a user opening or closing the Flip-Top lighter, I want to hear the classic metallic lid clink and hinge snap.
- **US-3**: As a user clicking the Utility Wand, I want to hear a crisp piezo-electric snap.
- **US-4**: As a user in a quiet venue or library, I want to quickly mute all sound effects via the customizer drawer.
- **US-5**: As a user with my phone on hardware silent/vibrate mode, I expect the app to respect the system mute state.

## 3. Functional Requirements
- **FR-1**: Audio events must trigger concurrently with haptic pulses and state changes:
  - `classic_ignite`: When Classic flint wheel friction and gas ignition occurs.
  - `flip_top_ignite`: When Flip-Top flint wheel friction and gas ignition occurs.
  - `flip_top_open`: When Flip-Top lid opens.
  - `flip_top_close`: When Flip-Top lid snaps shut.
  - `piezo_click`: When Utility Wand trigger is engaged.
  - `flame_extinguish`: When flame is blown out (via inversion or mic breath).
  *(Note: A continuous ambient flame loop was considered and omitted to preserve battery and eliminate audible loop-seam artifacts).*
- **FR-2**: Audio playback latency must be $\le 30$ms on modern mobile devices using low-latency audio mode.
- **FR-3**: Audio assets must be bundled locally in `assets/audio/` (`classic_ignite.mp3`, `flip_top_ignite.mp3`, `flip_top_open.mp3`, `flip_top_close.mp3`, `piezo_click.mp3`, `flame_extinguish.mp3`), totaling under 250 KB compressed.
- **FR-4**: Sound setting must be persisted in `SharedPreferences` via `StagePreferencesRepository` (`stage_sound_enabled`), defaulting to `true`.
- **FR-5**: A Sound FX toggle switch must be displayed in `CustomizerSheet` and a quick-action mute toggle icon in the top action bar of `ConcertScreen`.
- **FR-6**: When `stage_sound_enabled == false`, all audio playback is immediately muted.

## 4. Technical Specifications
- **Service Contract**: `lib/data/services/audio_service.dart`
  ```dart
  abstract class AudioService {
    bool get isMuted;
    set isMuted(bool value);

    Future<void> playClassicIgnite();
    Future<void> playFlipTopIgnite();
    Future<void> playIgniteForBodyType(LighterBodyType bodyType);
    Future<void> playFlipTopOpen();
    Future<void> playFlipTopClose();
    Future<void> playPiezoClick();
    Future<void> playFlameExtinguish();

    void dispose();
  }
  ```
- **Player Pool**: `FlutterAudioService` maintains a round-robin pool of 3 `AudioPlayer` instances pre-configured with `PlayerMode.lowLatency` to prevent rapid overlapping cues (e.g. Flip-Top open followed by strike) from cutting each other off.
- **ViewModel Integration**: `ConcertStageViewModel` listens to ignition and lid state changes, routing triggers to `_audioService.playIgniteForBodyType()`, `playFlipTopOpen()`, `playFlipTopClose()`, and `playFlameExtinguish()`.
- **Testing**: `FakeAudioService` records invocations without native platform channels for fast, deterministic unit and widget testing.
