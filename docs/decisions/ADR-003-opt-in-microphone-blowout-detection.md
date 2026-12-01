# ADR-003: Privacy-First Opt-In Microphone Blowout Detection

## Status
Accepted

## Date
2026-10-30

## Context
At live concerts, attendees frequently blow across the top of their lighter to extinguish the flame. ConcertLighter currently detects flame extinguishing only via physical 180° upside-down inversion (`SensorFilter.lastInversionExtinguish`). Adding acoustic breath detection will provide a natural, intuitive gesture.

However, accessing the microphone on mobile devices is sensitive:
1. **Privacy & Trust**: Users are skeptical of mobile apps requesting microphone access. Unsolicited permission prompts cause immediate uninstalls and app store scrutiny.
2. **Security & Zero Storage**: Zero audio data may ever be recorded, saved to disk, or sent across any network socket.
3. **Battery & CPU Footprint**: Continuously streaming microphone audio at 44.1kHz during a 2-hour concert would deplete device battery and cause thermal throttling.
4. **Reliability & Noise Immunity**: Concert halls have loud music (90–105 dB). The detector must distinguish close-range breath turbulence / wind friction against the microphone diaphragm from ambient loud musical beats.

## Decision
1. **Permission & Opt-In Model**:
   - Disabled by default. Microphone permission is NEVER requested on app launch.
   - The user must explicitly enable "Blow to Extinguish" in the `CustomizerSheet` or top action bar.
   - Explanatory copy states: *"Microphone access is used strictly in real-time memory to detect blowing into the mic. No sound is ever recorded, stored, or transmitted."*
   - Handled via `permission_handler: ^13.0.2`.
   - `FlutterBreathDetectionService.startListening()` checks permission non-interactively via `_recorder.hasPermission(request: false)` to guarantee the OS dialog is never prompted unprompted during ignition.
2. **Audio Processing Strategy**:
   - Sample audio only when the lighter is actively ignited (`isIgnited == true`) and the app is in the foreground.
   - Use `record: ^7.1.2` with an in-memory PCM16 stream (`RecordConfig(encoder: AudioEncoder.pcm16bits)`), immediately discarding raw buffer chunks to eliminate disk writes.
   - Monitor amplitude at 60ms intervals (`onAmplitudeChanged(Duration(milliseconds: 60))`).
   - **Breath Heuristic**: Trigger blowout on either:
     - Single high burst: `currentDb > -10.0` dBFS or `maxDb > -10.0` dBFS.
     - Two consecutive ticks (120ms): `currentDb > -16.0` dBFS.
   - On trigger:
     - Trigger flame extinguishing (`vm.extinguishFlame()`).
     - Play `flame_extinguish.mp3`.
     - Emit haptic blowout pulse.
     - Apply 1-second debounce cooldown.
3. **Layered Architecture & Testability**:
   - Create `BreathDetectionService` interface in `lib/data/services/breath_detection_service.dart`.
   - Implement `FlutterBreathDetectionService` using platform audio stream.
   - Expose `Stream<bool> get blowoutStream`.
   - Inject `BreathDetectionService` into `ConcertStageViewModel`.
   - In unit and widget tests, inject `FakeBreathDetectionService`.
4. **Physical Fallback Guarantee**:
   - 180° inversion blowout (`SensorFilter`) remains 100% active and supported at all times, providing a zero-permission physical blowout mechanism.

## Alternatives Considered

### 1. Continuous Audio Recording to Temporary WAV File
- **Pros**: Easy to implement using basic recorder plugins.
- **Cons**: Severe I/O wear, security risk of persisting audio files, high latency.
- **Rejected**: Violates the zero-disk-storage privacy guarantee.

### 2. High-Frequency Whistle Detection via FFT
- **Pros**: Ignores low-frequency bass drums.
- **Cons**: Unnatural user behavior (blowing is a low-frequency turbulent puff, not a whistle) and high CPU cost for continuous FFT.
- **Rejected**: Low-frequency RMS thresholding provides the natural breath response.

## Consequences

### Positive
- Delivers a delightful, memorable concert micro-interaction.
- Zero-compromise user privacy: completely opt-in, zero network transmission, zero disk writes.
- Battery-optimized: microphone stream automatically shuts down whenever the flame is unignited or the app is backgrounded.

### Negative / Trade-offs
- Adds microphone permission declaration in Android (`RECORD_AUDIO`) and iOS (`NSMicrophoneUsageDescription`).
- High-noise concert environments may require sensitivity calibration (configurable sensitivity slider in customizer).
