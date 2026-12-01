# SPEC-003: Privacy-First Opt-In Microphone Breath Blowout Detection

## 1. Overview & Objectives
Enables concert attendees to blow into their device microphone to extinguish the lighter flame, mirroring the physical act of blowing out a flame while preserving absolute privacy and low battery usage.

## 2. User Stories
- **US-1**: As a user with the flame ignited, I want to blow a short puff of air directly toward my device's microphone and watch the flame extinguish.
- **US-2**: As a privacy-conscious user, I want explicit control over whether the microphone is used, with a clear guarantee that no sound is ever recorded or uploaded.
- **US-3**: As a user attending a loud concert, I want the breath detector to recognize close-proximity breath turbulence without falsely extinguishing from background music and crowd cheering.
- **US-4**: As a user who does not want to grant microphone permissions, I want the standard 180° upside-down inversion blowout to continue working seamlessly.

## 3. Functional Requirements
- **FR-1**: Permission & Opt-In:
  - Feature disabled by default.
  - Customizer drawer includes a "Blow to Extinguish" toggle switch, and top action bar includes a quick mic toggle.
  - Toggling on prompts for microphone permission via `permission_handler: ^13.0.2`.
  - `FlutterBreathDetectionService.startListening()` checks permission non-interactively with `_recorder.hasPermission(request: false)` to prevent unexpected OS prompts during ignition.
  - Explanatory dialog clarifies zero storage, local real-time processing only.
  - Setting persisted in `StagePreferencesRepository` (`stage_mic_blowout_enabled`).
- **FR-2**: In-Memory Audio Processing:
  - In-memory PCM16 stream via `record: ^7.1.2` (`RecordConfig(encoder: AudioEncoder.pcm16bits)`), discarding raw audio buffer chunks immediately.
  - Audio input is only activated when `isIgnited == true`, `stage_mic_blowout_enabled == true`, and the app is in the foreground.
  - As soon as the flame is extinguished, the microphone stream is immediately released and disposed.
  - Zero bytes written to disk; zero network calls.
- **FR-3**: Breath Detection Heuristic:
  - Amplitude polling at 60ms intervals via `_recorder.onAmplitudeChanged(const Duration(milliseconds: 60))`.
  - Breath blowout triggers on either:
    - Single high burst: `currentDb > -10.0` dBFS or `maxDb > -10.0` dBFS.
    - Two consecutive ticks (120ms) of sustained high amplitude: `currentDb > -16.0` dBFS.
  - Emits blowout signal on `Stream<bool> get blowoutStream`.
- **FR-4**: Extinguish Execution:
  - On detection, notify `ConcertStageViewModel.extinguishFlame()`.
  - Trigger extinguish haptic pulse.
  - Play `flame_extinguish.mp3`.
  - 1-second debounce/cooldown prevents rapid re-triggering.

## 4. Acceptance Criteria
- [ ] Microphone permission is never requested unless the user enables the toggle in `CustomizerSheet` or top bar.
- [ ] `FlutterBreathDetectionService.startListening()` passes `request: false` to ensure non-blocking permission checks.
- [ ] Blowing into the microphone reliably extinguishes the flame when ignited.
- [ ] Loud speech or high-frequency music does not cause false positives.
- [ ] Releasing the flame immediately terminates the active microphone stream to preserve battery.
- [ ] 180° device inversion blowout remains fully functional as a physical fallback.
- [ ] Full unit test coverage via `FakeBreathDetectionService`.
