# Project Configuration & Architecture Strategy

## 1. Technical Stack Recommendation
- **Framework**: Flutter (Highly recommended for its excellent rendering capabilities via Skia/Impeller, which is perfect for high-quality, performant flame shaders and easy cross-platform deployment to Android and iOS).
- **State Management**: Provider or Riverpod (Simple and effective for this scope).
- **Graphics Engine**: Custom shaders (Fragment shaders) for the flame to ensure realistic movement and color property changes at 60+ FPS.

## 2. Data Model (Simplified)

### LighterSkin
- `id`: String
- `name`: String
- `assetPath`: String (Path to the graphic)
- `description`: String

### FlameProfile
- `id`: String
- `name`: String
- `color`: Color (Hex or RGB)
- `intensity`: Double (optional, for variability)

## 3. Directory Structure (Proposed)
- `lib/`
    - `models/` (Skin and Flame classes)
    - `screens/` (Home screen, Customizer screen)
    - `widgets/` (The Flame widget, The LighterBody widget)
    - `services/` (Sensor/Motion service)
    - `utils/` (Constants, Color helpers)
- `assets/`
    - `images/` (Lighter skin graphics)
    - `shaders/` (Flame movement/color shaders)

## 4. Implementation Roadmap (Milestones)

### Milestone 1: Motion-Responsive Engine
- Implement sensor stream (accelerometer/gyroscope).
- Create a basic "Flame" widget using a fragment shader that shifts/tilts based on sensor data.

### Milestone 2: Skin & Color System
- Build the `LighterSkin` and `FlameProfile` models.
- Implement the asset-loading mechanism.
- Build the `Customizer` UI.

### Milestone 3: Polish & Deployment
- Refine shader aesthetics for high-quality "realistic" looks.
- Final UI/UX polish.
- Android/iOS build testing.

## 5. Developer Notes
- **Focus on the Shader**: The core "magic" is in the flame. It shouldn't just be a rotating image; it needs to look like a moving, living gas flame. Using a shader allows us to manipulate color and movement dynamically.
- **Sensor Sensitivity**: Ensure the movement feels 'weighty' and natural, not jittery.
