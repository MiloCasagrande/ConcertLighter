# Product Specification: ConcertLighter

## Overview
ConcertLighter is a mobile application designed to replicate the nostalgic experience of holding a lighter at a concert. It provides a realistic, moving flame that reacts to the phone's orientation and movement using the accelerometer.

## Core Value Proposition
- **Nostalgia**: Replicates the feeling of a real lighter (Classic, Flip-Top, Utility Wand, Wax Candle).
- **Atmosphere**: Adds a visual and acoustic element to concert experiences.
- **Ease of Use**: Extremely simple interface, requiring only accelerometer access for flame physics, with optional camera access for the live stage background, Foley sound effects, and opt-in microphone breath blowout.

## Key Features

### 1. Realistic Flame Engine
- **Physics**: The flame must react to the accelerometer. If the phone is tilted, the flame should tilt accordingly.
- **Visuals**: High-quality, realistic flame graphics rendered via a GLSL fragment shader. The flame is a dynamic, flickering entity with multi-tier combustion gradients.
- **Customizability**:
    - **Flame Color**: Users can choose from 8 authentic chemical fuel profiles (**Butane**, **Naphtha**, **Boric Acid**, **Strontium**, **Copper**, **Potassium**, **Magnesium**, **Sodium**) or select any custom hue via an HSV radial color dial.
    - **Flame Style**: The behavior of the flame (flicker intensity) feels natural and responds to tilt dynamics.

### 2. Lighter Skins (The "Body")
- Users can select from different high-quality graphic overlays representing classic lighters:
    - **Classic Style** (Molded semi-gloss resin casing with spark wheel and hood)
    - **Classic Flip-Top Style** (Metallic brushed chrome case with hinged lid and windproof chimney)
    - **Utility Wand Style** (Extended burner wand, trigger grip, and piezo spark chamber)
    - **Wax Candle Style** (Ivory paraffin wax candle with concave melted pool, organic rim, and braided wick)
- The skin should wrap around the phone/screen area conceptually.

### 3. Minimalist User Interface
- A simple "Settings/Customizer" overlay or drawer.
- Quick toggle for flame color, skin selection, zoom level, camera background, audio mute, and microphone blowout.
- No complex navigation; the app is meant to be "opened and used."

### 4. Pass-Through Camera Stage
- Optional live venue background rendering real-time camera feed behind the lighter and flame.
- Dark vignette contrast overlay ensures high flame contrast against varying venue lighting.
- Toggleable via top action bar or customizer settings.

### 5. Synthesized Acoustic Sound Effects
- Low-latency Foley sound effects accompanying lighter interactions:
    - Skin-specific ignition (Classic flint friction and gas ignition, Flip-Top flint strike and whoosh, Utility Wand piezo click, Wax Candle match strike and wick catch).
    - Flip-Top lid open and snap shut cues.
    - Flame extinguish puff sound.
- Quick mute toggle on the top action bar and in customizer settings.
- Headless test doubles and volume/mute state persistence.

### 6. Opt-In Microphone Breath Blowout
- Real-time breath blowout detection allowing users to extinguish the flame by blowing into the device microphone.
- Strictly opt-in with in-memory analysis active only while the lighter is ignited.
- Accompanied by physical 180° device inversion blowout as a zero-permission hardware fallback.

## Target Platforms
- **Primary**: Android
- **Secondary**: iOS (Apple)

## Technical Constraints
- **Permissions**:
    - **Motion**: Accelerometer/gyroscope for motion physics (zero special permission prompts on standard platforms).
    - **Camera**: Optional permission requested only when enabling the camera background, used solely for local live venue pass-through with zero storage or network transmission.
    - **Microphone (`RECORD_AUDIO`)**: Strictly opt-in permission requested only when enabling "Blow to Extinguish", used solely for real-time in-memory amplitude/breath detection while the flame is ignited with zero audio recording, disk storage, or network transmission.
- **Performance**: Must be highly responsive to movement (60+ FPS) to maintain the illusion of a physical flame.
- **Battery Usage**: Optimized to avoid draining battery during concerts (microphone and camera streams immediately release when unignited or toggled off).

## User Stories
- "As a concert-goer, I want to tilt my phone and see the flame react so that it feels like a real object in my hand."
- "As a fan of a specific aesthetic, I want to change my flame to match the vibe of the music."
- "As a user, I want to switch between Classic, Flip-Top, Utility Wand, and Wax Candle styles to change the mood."
- "As a concert-goer, I want to see the real stage behind my lighter through my camera so the flame feels immersed in the live show."
- "As a user striking the lighter, I want to hear an authentic spark friction and gas ignition sound to enhance physical realism."
- "As a user holding an ignited lighter, I want to blow into my microphone to blow out the flame just like a real lighter."
