# Camera Background Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Enable the mobile rear camera video as a pass-through background for the concert lighter, prioritizing the back camera with dark vignette blending and fallback to any available camera on web/testing.

**Architecture:** Layered architecture introducing an abstract `CameraService` in `data/services/` with production `FlutterCameraService` and test `FakeCameraService`, state management in `ConcertStageViewModel`, and full-bleed covered `CameraBackgroundWidget` in the UI stage stack behind ambient glow and flame shaders.

**Tech Stack:** Flutter 3.27+, Dart 3.6+, `camera: ^0.11.0+2`, `permission_handler: ^11.3.1`, `provider`.

**Spec:** [docs/superpowers/specs/2026-10-08-camera-background-design.md](../specs/2026-10-08-camera-background-design.md)

## Global Constraints
- Target Dart SDK: `>=3.6.0 <4.0.0`, Flutter: `>=3.27.0`
- Architecture: ui / domain / data layered separation, clean view model state flow
- Back camera prioritized, seamless fallback to first available camera for web/simulator
- Flame contrast must be preserved with dark vignette/tint overlay over raw camera feed
- TDD required: tests written and verified failing before implementation

---

### Task 1: Add Dependencies & Platform Configurations

**Files:**
- Modify: `pubspec.yaml`
- Modify: `ios/Runner/Info.plist`
- Modify: `android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Produces: `package:camera/camera.dart`, `package:permission_handler/permission_handler.dart`

- [ ] **Step 1: Update pubspec.yaml with camera and permission_handler dependencies**
Add `camera: ^0.11.0+2` and `permission_handler: ^11.3.1` under `dependencies`.

- [ ] **Step 2: Run flutter pub get**
Run: `flutter pub get`
Expected: Resolution succeeds without conflict.

- [ ] **Step 3: Update iOS Info.plist for Camera permissions**
Add `NSCameraUsageDescription` to `ios/Runner/Info.plist`:
`<key>NSCameraUsageDescription</key>`
`<string>ConcertLighter uses the camera to display the live concert environment behind your lighter.</string>`

- [ ] **Step 4: Update Android Manifest for Camera permissions and features**
Add `<uses-permission android:name="android.permission.CAMERA" />` and optional hardware features `<uses-feature android:name="android.hardware.camera" android:required="false" />` to `android/app/src/main/AndroidManifest.xml`.

- [ ] **Step 5: Verify build files and commit**
Run: `flutter analyze`
Commit:
```bash
git add pubspec.yaml pubspec.lock ios/Runner/Info.plist android/app/src/main/AndroidManifest.xml
git commit -m "chore: add camera and permission_handler dependencies and platform manifests"
```

---

### Task 2: Implement CameraService Abstraction & Test Double

**Files:**
- Create: `lib/data/services/camera_service.dart`
- Create: `test/data/camera_service_test.dart`

**Interfaces:**
- Produces:
  - `enum CameraServiceStatus { disabled, initializing, ready, permissionDenied, permanentlyDenied, unavailable, error }`
  - `abstract class CameraService`
  - `class FlutterCameraService implements CameraService`
  - `class FakeCameraService implements CameraService`

- [ ] **Step 1: Write the failing unit tests for CameraService**
Create `test/data/camera_service_test.dart` testing `FakeCameraService` state transitions, initialization, lens selection logic (`selectTargetCamera` prioritizing back camera and falling back to first available), and stopping/disposal.

- [ ] **Step 2: Run test to verify it fails**
Run: `flutter test test/data/camera_service_test.dart`
Expected: FAIL with missing classes.

- [ ] **Step 3: Implement CameraService, FlutterCameraService, and FakeCameraService**
Create `lib/data/services/camera_service.dart` implementing status streaming, lens resolution logic prioritizing `CameraLensDirection.back`, lifecycle pausing, and settings redirection.

- [ ] **Step 4: Run test to verify it passes**
Run: `flutter test test/data/camera_service_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**
```bash
git add lib/data/services/camera_service.dart test/data/camera_service_test.dart
git commit -m "feat: implement CameraService interface and test fake"
```

---

### Task 3: Integrate Camera Support into ConcertStageViewModel

**Files:**
- Modify: `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart`
- Create: `test/concert_stage_view_model_camera_test.dart`

**Interfaces:**
- Consumes: `CameraService`, `CameraServiceStatus`
- Produces:
  - `bool get isCameraBackgroundEnabled`
  - `CameraServiceStatus get cameraStatus`
  - `CameraController? get cameraController`
  - `Future<void> toggleCameraBackground()`
  - `Future<void> retryCamera()`
  - `Future<bool> openCameraSettings()`
  - `void handleAppLifecycle(AppLifecycleState state)`

- [ ] **Step 1: Write failing unit tests for view model camera state**
Create `test/concert_stage_view_model_camera_test.dart` verifying:
- Defaults to `isCameraBackgroundEnabled == false` and status `disabled`
- `toggleCameraBackground()` toggles enabled flag, invokes `initialize()` / `stop()` on `CameraService`, updates status, and notifies listeners
- Lifecycle handling suspends and resumes camera when enabled

- [ ] **Step 2: Run test to verify it fails**
Run: `flutter test test/concert_stage_view_model_camera_test.dart`
Expected: FAIL with unknown methods/properties.

- [ ] **Step 3: Implement camera handling in ConcertStageViewModel**
Inject `CameraService` (with optional default) into `ConcertStageViewModel`, listen to status updates, and implement `toggleCameraBackground()`, `retryCamera()`, and `handleAppLifecycle()`.

- [ ] **Step 4: Run test to verify it passes**
Run: `flutter test test/concert_stage_view_model_camera_test.dart`
Expected: PASS.

- [ ] **Step 5: Run full test suite for regression check**
Run: `flutter test`
Expected: PASS.

- [ ] **Step 6: Commit**
```bash
git add lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart test/concert_stage_view_model_camera_test.dart
git commit -m "feat: add camera background state management to ConcertStageViewModel"
```

---

### Task 4: Create CameraBackgroundWidget & CameraPermissionDialog

**Files:**
- Create: `lib/ui/features/concert_stage/views/camera_background_widget.dart`
- Create: `lib/ui/features/concert_stage/views/camera_permission_dialog.dart`
- Create: `test/camera_background_widget_test.dart`

**Interfaces:**
- Consumes: `ConcertStageViewModel`, `CameraController`
- Produces:
  - `class CameraBackgroundWidget extends StatelessWidget`
  - `class CameraPermissionDialog extends StatelessWidget`

- [ ] **Step 1: Write failing widget test for CameraBackgroundWidget**
Create `test/camera_background_widget_test.dart` verifying:
- When status is not ready or controller is null, renders fallback or empty container
- When status is ready, renders preview fitted with `BoxFit.cover` under dark tint vignette overlay
- Dark tint overlay has expected color decoration

- [ ] **Step 2: Run widget test to verify it fails**
Run: `flutter test test/camera_background_widget_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement CameraBackgroundWidget and CameraPermissionDialog**
Implement `CameraBackgroundWidget` with full-bleed `BoxFit.cover` clipping and subtle dark gradient overlay. Implement `CameraPermissionDialog` with title, message, "Cancel", and "Open Settings" button.

- [ ] **Step 4: Run widget test to verify it passes**
Run: `flutter test test/camera_background_widget_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**
```bash
git add lib/ui/features/concert_stage/views/camera_background_widget.dart lib/ui/features/concert_stage/views/camera_permission_dialog.dart test/camera_background_widget_test.dart
git commit -m "feat: create CameraBackgroundWidget with dark tint and CameraPermissionDialog"
```

---

### Task 5: Wire Up UI in ConcertScreen, CustomizerSheet, & App Entrypoint

**Files:**
- Modify: `lib/main.dart`
- Modify: `lib/ui/features/concert_stage/views/concert_screen.dart`
- Modify: `lib/ui/features/customizer/views/customizer_sheet.dart`
- Create: `test/concert_screen_camera_test.dart`

**Interfaces:**
- Consumes: `CameraBackgroundWidget`, `CameraPermissionDialog`, `CameraService`
- Produces: Complete end-to-end user experience with top bar camera toggle and customizer switch.

- [ ] **Step 1: Write failing widget test for camera toggle in ConcertScreen**
Create `test/concert_screen_camera_test.dart` verifying:
- Top bar camera button toggles camera background in view model
- When permission is permanently denied, settings dialog is displayed
- Ambient glow and flame remain mounted and responsive over the camera widget

- [ ] **Step 2: Run test to verify it fails**
Run: `flutter test test/concert_screen_camera_test.dart`
Expected: FAIL.

- [ ] **Step 3: Update ConcertScreen and CustomizerSheet**
- In `ConcertScreen`:
  - Place `CameraBackgroundWidget` inside the main `Stack` behind `AmbientGlowWidget`.
  - Add camera toggle icon button to top action bar.
  - Listen for `permanentlyDenied` status to trigger `CameraPermissionDialog`.
  - Wire `WidgetsBindingObserver` to invoke `viewModel.handleAppLifecycle(state)`.
- In `CustomizerSheet`:
  - Add "Camera Background" toggle switch under stage preferences.
- In `lib/main.dart`:
  - Provide `FlutterCameraService` to `ConcertStageViewModel`.

- [ ] **Step 4: Run test to verify it passes**
Run: `flutter test test/concert_screen_camera_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**
```bash
git add lib/main.dart lib/ui/features/concert_stage/views/concert_screen.dart lib/ui/features/customizer/views/customizer_sheet.dart test/concert_screen_camera_test.dart
git commit -m "feat: integrate camera background toggle into ConcertScreen and CustomizerSheet"
```

---

### Task 6: Final Verification & Static Analysis

**Files:**
- All modified and created files across the repository.

- [ ] **Step 1: Run static analysis**
Run: `dart analyze`
Expected: No issues found!

- [ ] **Step 2: Run all tests in repository**
Run: `flutter test`
Expected: All tests pass with zero regressions.

- [ ] **Step 3: Commit and finalize branch changes**
Commit any remaining polish or test updates:
```bash
git commit -m "test: verify all unit and widget tests pass for camera background feature"
```
