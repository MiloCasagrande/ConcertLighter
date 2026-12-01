# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Procedural GPU flame: a volumetric raymarched GLSL shader that reacts to device tilt and movement through accelerometer buoyancy and inertia physics.
- Three lighter skins: Classic, Brushed Flip-Top with an animated lid, and Utility Wand.
- Eight chemical flame color profiles, a custom HSV color dial, and recent color history.
- Flame intensity slider and wind turbulence from sudden device movement.
- Synthesized sound effects for each skin, with a mute toggle.
- Opt-in "blow to extinguish" using in-memory microphone levels, and extinguishing by turning the device upside down.
- Optional live camera background.
- Ambient stage glow, zoom levels, wakelock, immersive fullscreen, and auto-hiding stage controls.
- Drag-to-tilt fallback for web and desktop.
- English localization through Flutter's ARB catalogs.
- Persisted skin, color, and stage preferences.
