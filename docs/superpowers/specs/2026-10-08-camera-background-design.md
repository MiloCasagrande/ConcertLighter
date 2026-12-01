# Camera Background Feature Design Specification

## Overview
This specification details the architecture, UX, and technical design for adding a real-time mobile camera video background to **ConcertLighter**. When holding the phone up during a concert with the screen facing forward, the device's rear camera streams the live view of the venue/stage behind the virtual lighter, creating an augmented concert lighter experience.

---

## 1. Requirements & User Experience

### 1.1 Activation & Controls
- **On-Demand Toggle:** Accessible via a camera toggle button in the top action bar of `ConcertScreen` and also inside `CustomizerSheet`.
- **Toggle State Persistence:** Defaults to `off` when the app starts. When toggled on, it initiates camera stream activation.

### 1.2 Camera Selection & Orientation
- **Back Camera Priority:** Always prioritizes `CameraLensDirection.back`.
- **Fallback Strategy:** If no back camera is detected (e.g., web browser, desktop, simulator, or certain front-only devices), seamlessly falls back to the first available camera.

### 1.3 Visual Presentation & Lighting Blend
- **Subtle Dark Tint Overlay:** The camera feed is covered by a subtle dark gradient/vignette overlay (`0x55000000` to `0x88000000`) before rendering the ambient room glow (`AmbientGlowWidget`), the flame, and the lighter body.
- **Flame Contrast Preservation:** Ensures the vibrant flame shaders and lighter skin rim lights maintain high contrast and aesthetic punch regardless of lighting behind the user.
- **Full-Bleed Aspect Fitting:** Fits edge-to-edge on mobile screen aspect ratios without distortion or stretching using `BoxFit.cover` inside a clipped container.

### 1.4 Permissions & Platform Fallback
- **Inline Permissions:** Requests camera permission upon first toggle.
- **Permanently Denied Flow:** If camera permission is permanently denied, displays an alert dialog explaining that camera access is needed for the pass-through background, with an "Open Settings" button using `openAppSettings()`.
- **Unavailable Hardware:** If no camera is available on the hardware, reverts to the dark background and displays a friendly notice.

---

## 2. Architecture & Component Design

### 2.1 Dependencies
- `camera: ^0.11.0+2` (Official Flutter camera plugin)
- `permission_handler: ^11.3.1` (Unified permission lifecycle & app settings navigation)

### 2.2 Layered System Architecture

```text
[ UI Layer ]
  ConcertScreen
    ├── TopActionBar (Camera Toggle Button)
    ├── Stack
    │    ├── Background Stage (Default dark color 0xFF0A0A0E)
    │    ├── CameraBackgroundWidget (CameraPreview + Aspect Cover + Dark Tint Overlay)
    │    ├── AmbientGlowWidget (Reactive concert glow)
    │    ├── FlameWidget & LighterBodyWidget (Zippo/Bic with physics)
    │    └── Top/Bottom UI Controls
    └── CameraPermissionDialog (Triggered on permanent permission denial)

[ Presentation / Logic Layer ]
  ConcertStageViewModel
    ├── State: isCameraBackgroundEnabled, cameraStatus, cameraController
    ├── Actions: toggleCameraBackground(), retryCamera(), openCameraSettings()
    └── AppLifecycle handling: pause/resume camera to conserve battery

[ Data / Service Layer ]
  CameraService (Abstract Interface)
    ├── FlutterCameraService (Production implementation using camera plugin)
    └── FakeCameraService (Mockable test implementation for unit/widget tests)
```

### 2.3 Data Contracts & Service Interface (`lib/data/services/camera_service.dart`)

```dart
enum CameraServiceStatus {
  disabled,
  initializing,
  ready,
  permissionDenied,
  permanentlyDenied,
  unavailable,
  error,
}

abstract class CameraService {
  Stream<CameraServiceStatus> get statusStream;
  CameraServiceStatus get status;
  CameraController? get controller;

  Future<void> initialize();
  Future<void> stop();
  Future<bool> openAppSettings();
  void dispose();
}
```

### 2.4 Camera Lifecycle & Battery Conservation
Concert environments demand battery and thermal efficiency:
- **Idle Release:** When `isCameraBackgroundEnabled` is `false`, the camera controller is stopped and hardware resources are immediately released.
- **Background Suspension:** If the app enters `AppLifecycleState.paused` or `AppLifecycleState.inactive`, `CameraService` suspends the camera stream. When the app returns to `AppLifecycleState.resumed`, the stream automatically restarts if previously enabled.
- **Resolution Preset:** `ResolutionPreset.medium` is selected to balance low latency, 30-60 fps fluidity, and low CPU/GPU power consumption.

---

## 3. Platform Configurations

### iOS (`ios/Runner/Info.plist`)
```xml
<key>NSCameraUsageDescription</key>
<string>ConcertLighter uses the camera to display the live concert environment behind your lighter.</string>
```

### Android (`android/app/src/main/AndroidManifest.xml`)
```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-feature android:name="android.hardware.camera" android:required="false" />
<uses-feature android:name="android.hardware.camera.autofocus" android:required="false" />
```

---

## 4. Testing & Verification

1. **Unit Tests:**
   - `test/camera_service_test.dart`: Test camera selection prioritization (back camera selected first, fallback to first available if back is missing).
   - `test/concert_stage_view_model_camera_test.dart`: Test view model state transitions (`disabled` -> `initializing` -> `ready`), toggle on/off, lifecycle pause/resume, and permission handling.
2. **Widget Tests:**
   - `test/camera_background_widget_test.dart`: Test preview rendering and aspect ratio coverage with mock controller.
   - `test/concert_screen_camera_test.dart`: Test toggle button in top bar, customizer integration, and permission dialog presentation upon denial.
3. **Static Analysis & Regression Tests:**
   - Run `dart analyze` and full `flutter test` suite to ensure no regressions in flame physics, flick gestures, or lighter skins.
