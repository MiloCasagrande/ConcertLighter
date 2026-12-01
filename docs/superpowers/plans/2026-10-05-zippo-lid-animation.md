# Zippo Lid Animation & Directional Physics Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Animate the Zippo lighter lid with realistic physics: a directional rush movement (swipe right or snap left) snaps the lid shut and extinguishes the flame, while tapping the closed lighter or a rush movement in the opposite direction (swipe left or snap right) pops the lid open unlit, ready to be struck.

**Architecture:** Extend `LighterState` with `isLidOpen` and state transitions; update `LighterBodyWidget` to support mechanical lid rotation around the hinge pivot ($0^\circ$ closed to $106^\circ$ open) with vector fallback and layered HD raster assets; integrate directional velocity fling detection in `ConcertScreen` and lateral jerk impulse in `SensorService`.

**Tech Stack:** Flutter 3.27+ / Dart 3.6+, `AnimationController` with physics easing curves, `Provider` state management, Flutter Canvas & Matrix4 2D affine transforms.

**Spec:** `docs/superpowers/specs/2026-10-05-zippo-lid-animation-design.md`

## Global Constraints
- Target platforms: Android, iOS, Web, macOS desktop.
- 60+ FPS continuous smooth rendering without UI thread blocking or layout shifts.
- Full vector fallback for all states so unit, widget, and headless test suites run with 100% pass rate.
- Non-Zippo skins (e.g. Classic Bic) must remain completely unaffected, with `isLidOpen` permanently true.
- Zero analyzer warnings/lints (`flutter analyze`).

---

### Task 1: State Management Updates (`LighterState`)

**Files:**
- Modify: `lib/models/lighter_state.dart`
- Test: `test/models_test.dart`

**Interfaces:**
- Consumes: `LighterSkin`, `HapticService`
- Produces:
  - `bool get isLidOpen`
  - `void setLidOpen(bool open)`
  - Automatic extinguishment on lid close (`isIgnited = false`)
  - Skin switching invariance resetting `isLidOpen = true`

- [ ] **Step 1: Write failing tests in `test/models_test.dart`**

```dart
    test('LighterState tracks isLidOpen and closes/opens lid correctly', () {
      final zippo = LighterSkin.defaultSkins.firstWhere((s) => s.bodyType == LighterBodyType.zippo);
      final state = LighterState(initialSkin: zippo);

      expect(state.isLidOpen, true);

      // Close lid while unlit
      state.setLidOpen(false);
      expect(state.isLidOpen, false);
      expect(state.isIgnited, false);

      // Open lid
      state.setLidOpen(true);
      expect(state.isLidOpen, true);
      expect(state.isIgnited, false);

      // Ignite lighter and close lid
      state.toggleIgnition();
      expect(state.isIgnited, true);

      // Closing lid must extinguish flame
      state.setLidOpen(false);
      expect(state.isLidOpen, false);
      expect(state.isIgnited, false);

      // Re-opening lid leaves flame unlit
      state.setLidOpen(true);
      expect(state.isLidOpen, true);
      expect(state.isIgnited, false);
    });

    test('LighterState resets isLidOpen to true when switching skins', () {
      final zippo = LighterSkin.defaultSkins.firstWhere((s) => s.bodyType == LighterBodyType.zippo);
      final bic = LighterSkin.defaultSkins.firstWhere((s) => s.bodyType == LighterBodyType.bic);
      final state = LighterState(initialSkin: zippo);

      state.setLidOpen(false);
      expect(state.isLidOpen, false);

      state.setActiveSkin(bic);
      expect(state.isLidOpen, true);
    });
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/models_test.dart`
Expected: FAIL (The getter 'isLidOpen' isn't defined for the class 'LighterState')

- [ ] **Step 3: Implement minimal code in `lib/models/lighter_state.dart`**

Add `bool _isLidOpen = true;`, getter `bool get isLidOpen => _isLidOpen;`, and `setLidOpen(bool open)`:
```dart
  bool _isLidOpen = true;

  bool get isLidOpen => _isLidOpen;

  void setLidOpen(bool open) {
    if (_isLidOpen == open) return;
    _isLidOpen = open;
    if (!open && _isIgnited) {
      _isIgnited = false;
    }
    notifyListeners();
  }

  void setActiveSkin(LighterSkin skin) {
    _activeSkin = skin;
    _isLidOpen = true;
    final defaultProf = defaultProfiles.firstWhere(
      (p) => p.id == skin.defaultProfileId,
      orElse: () => defaultProfiles.first,
    );
    _activeProfile = defaultProf;
    notifyListeners();
  }
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/models_test.dart`
Expected: PASS

- [ ] **Step 5: Commit changes**

```bash
git add lib/models/lighter_state.dart test/models_test.dart
git commit -m "feat(state): add isLidOpen and auto-extinguish on lid close"
```

---

### Task 2: Vector Animated Zippo Body & Animated Lid Widget (`LighterBodyWidget`)

**Files:**
- Modify: `lib/widgets/lighter_body_widget.dart`
- Test: `test/lighter_body_test.dart`

**Interfaces:**
- Consumes: `LighterState.isLidOpen`, `LighterSkin.bodyType`
- Produces:
  - `LighterBodyWidget(..., isLidOpen: bool, onOpenLid: VoidCallback?)`
  - Rotational vector lid drawing in `_paintZippo(Canvas canvas, Size size, double lidAngle)`
  - Suppression of spark particles in `LighterLightingOverlay` when `!isLidOpen`
  - Tapping closed lighter invokes `onOpenLid`

- [ ] **Step 1: Write failing widget tests in `test/lighter_body_test.dart`**

```dart
  testWidgets('renders Zippo in open and closed lid states', (WidgetTester tester) async {
    final zippo = LighterSkin.defaultSkins.firstWhere((s) => s.bodyType == LighterBodyType.zippo);
    final profile = FlameProfile.defaultProfiles.first;

    // Render open Zippo
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LighterBodyWidget(
            skin: zippo,
            profile: profile,
            isIgnited: false,
            isLidOpen: true,
            tilt: Offset.zero,
            intensity: 0.0,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LighterBodyWidget), findsOneWidget);

    // Render closed Zippo
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LighterBodyWidget(
            skin: zippo,
            profile: profile,
            isIgnited: false,
            isLidOpen: false,
            tilt: Offset.zero,
            intensity: 0.0,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LighterBodyWidget), findsOneWidget);
  });

  testWidgets('tapping closed Zippo calls onOpenLid and does not trigger sparks', (WidgetTester tester) async {
    final zippo = LighterSkin.defaultSkins.firstWhere((s) => s.bodyType == LighterBodyType.zippo);
    final profile = FlameProfile.defaultProfiles.first;
    bool openCalled = false;
    bool wheelCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LighterBodyWidget(
            skin: zippo,
            profile: profile,
            isIgnited: false,
            isLidOpen: false,
            tilt: Offset.zero,
            intensity: 0.0,
            onOpenLid: () => openCalled = true,
            onFlickWheel: () => wheelCalled = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(LighterBodyWidget));
    await tester.pump();

    expect(openCalled, true);
    expect(wheelCalled, false);
  });
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/lighter_body_test.dart`
Expected: FAIL (No named parameter with the name 'isLidOpen' and 'onOpenLid')

- [ ] **Step 3: Update `lib/widgets/lighter_body_widget.dart`**

1. Add `isLidOpen` and `onOpenLid` parameters to `LighterBodyWidget`.
2. Convert `LighterBodyWidget` to manage an `AnimationController _lidController` (duration: 180ms) animating `_lidAngle` between $0.0$ (closed) and $1.85\text{ rad}$ ($106^\circ$, open).
3. In `_handleTap()`:
   ```dart
   if (widget.skin.bodyType == LighterBodyType.zippo && !widget.isLidOpen) {
     HapticService.lightImpact();
     widget.onOpenLid?.call();
   } else {
     _overlayKey.currentState?.triggerSparks();
     widget.onFlickWheel?.call();
   }
   ```
4. In `_LighterBodyPainter`: pass `lidAngle` to `_paintZippo(canvas, size, lidAngle)`:
   - When painting the lid: translate canvas to hinge pivot `Offset(w * 0.12, h * 0.40)`.
   - Rotate canvas by `-lidAngle`.
   - Draw the rectangular lid cap `RRect.fromRectAndRadius(Rect.fromLTWH(0, -h * 0.20, w * 0.76, h * 0.20), Radius.circular(w * 0.05))`.
   - Restore canvas.

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/lighter_body_test.dart`
Expected: PASS

- [ ] **Step 5: Commit changes**

```bash
git add lib/widgets/lighter_body_widget.dart test/lighter_body_test.dart
git commit -m "feat(ui): add animated lid kinematics and tap handling to LighterBodyWidget"
```

---

### Task 3: Directional Fling Gesture & Sensor Motion Handling (`ConcertScreen` & `SensorService`)

**Files:**
- Modify: `lib/services/sensor_service.dart`
- Modify: `lib/screens/concert_screen.dart`
- Test: `test/concert_screen_test.dart`
- Test: `test/sensor_filter_test.dart`

**Interfaces:**
- Consumes: `DragEndDetails.velocity`, `SensorFilter`, `LighterState`
- Produces:
  - Fling right ($v_x \ge 900$) closes Zippo lid and snuffs flame
  - Fling left ($v_x \le -900$) opens closed Zippo lid
  - Tap closed Zippo body opens lid
  - Flame hidden when `!state.isLidOpen`

- [ ] **Step 1: Write failing tests in `test/concert_screen_test.dart`**

```dart
  testWidgets('ConcertScreen closes Zippo lid and snuffs flame on fast fling right', (WidgetTester tester) async {
    final zippo = LighterSkin.defaultSkins.firstWhere((s) => s.bodyType == LighterBodyType.zippo);
    final state = LighterState(initialSkin: zippo);

    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<LighterState>.value(
        value: state,
        child: const MaterialApp(home: ConcertScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(state.isLidOpen, true);
    expect(state.isIgnited, true);

    // Fast fling to the right (velocity > 900 px/s)
    await tester.fling(find.byType(ConcertScreen), const Offset(200, 0), 1200.0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(state.isLidOpen, false);
    expect(state.isIgnited, false);
  });

  testWidgets('ConcertScreen opens Zippo lid on fast fling left or body tap', (WidgetTester tester) async {
    final zippo = LighterSkin.defaultSkins.firstWhere((s) => s.bodyType == LighterBodyType.zippo);
    final state = LighterState(initialSkin: zippo);
    state.setLidOpen(false);

    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ChangeNotifierProvider<LighterState>.value(
        value: state,
        child: const MaterialApp(home: ConcertScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(state.isLidOpen, false);

    // Fast fling to the left (velocity < -900 px/s)
    await tester.fling(find.byType(ConcertScreen), const Offset(-200, 0), 1200.0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(state.isLidOpen, true);
    expect(state.isIgnited, false);

    // Close lid again
    state.setLidOpen(false);
    await tester.pumpAndSettle();
    expect(state.isLidOpen, false);

    // Tap lighter body to open
    await tester.tap(find.byType(LighterBodyWidget));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(state.isLidOpen, true);
    expect(state.isIgnited, false);
  });
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/concert_screen_test.dart`
Expected: FAIL (isLidOpen expected false but was true)

- [ ] **Step 3: Implement fling handling & lid callbacks in `ConcertScreen`**

In `lib/screens/concert_screen.dart`:
1. In `GestureDetector`:
   - Add `onPanEnd: (DragEndDetails details)`:
     ```dart
     final vx = details.velocity.pixelsPerSecond.dx;
     if (state.activeSkin.bodyType == LighterBodyType.zippo) {
       if (vx >= 900.0 && state.isLidOpen) {
         state.setLidOpen(false);
         HapticService.heavyImpact();
         _sensorService.resetTilt();
         setState(() => _tilt = Offset.zero);
         return;
       } else if (vx <= -900.0 && !state.isLidOpen) {
         state.setLidOpen(true);
         HapticService.lightImpact();
         return;
       }
     }
     ```
2. In `LighterBodyWidget`:
   - Pass `isLidOpen: state.isLidOpen`.
   - Pass `onOpenLid: () => state.setLidOpen(true)`.
3. In `FlameWidget`:
   - Guard rendering so flame is unmounted or `isIgnited: state.isIgnited && state.isLidOpen`.
4. In top-left ignite button:
   - If `!state.isLidOpen`: call `state.setLidOpen(true)` and `state.toggleIgnition()`.

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/concert_screen_test.dart`
Expected: PASS

- [ ] **Step 5: Commit changes**

```bash
git add lib/screens/concert_screen.dart lib/services/sensor_service.dart test/concert_screen_test.dart
git commit -m "feat(gestures): wire directional fling and tap interactions for Zippo lid in ConcertScreen"
```

---

### Task 4: High-Definition Graphic Asset Pipeline & Photoreal Lid Assembly

**Files:**
- Create: `assets/images/lighter_zippo_body.png`
- Create: `assets/images/lighter_zippo_lid.png`
- Modify: `lib/models/lighter_skin.dart`
- Modify: `lib/widgets/lighter_body_widget.dart`
- Modify: `pubspec.yaml`
- Test: `test/lighter_body_test.dart`

**Interfaces:**
- Consumes: HD raster assets
- Produces: Layered photorealistic Zippo with GPU affine rotation of lid asset around bottom-left hinge pivot $(x_{\text{hinge}}, y_{\text{hinge}})$

- [ ] **Step 1: Generate or extract the isolated body and lid HD assets**

1. Process `assets/images/lighter_zippo.png` / generate cleanly separated layers:
   - `assets/images/lighter_zippo_body.png`: lower case body and chimney (without open lid).
   - `assets/images/lighter_zippo_lid.png`: matching metallic brushed chrome cap.
2. Register new assets in `pubspec.yaml`:
   ```yaml
   flutter:
     assets:
       - assets/shaders/flame.frag
       - assets/images/lighter_bic.png
       - assets/images/lighter_zippo.png
       - assets/images/lighter_zippo_body.png
       - assets/images/lighter_zippo_lid.png
   ```

- [ ] **Step 2: Update `LighterSkin` model**

Add optional `lidImageAssetPath` to `LighterSkin`:
```dart
  final String? lidImageAssetPath;
```
Update `skin_zippo_photoreal`:
```dart
  imageAssetPath: 'assets/images/lighter_zippo_body.png',
  lidImageAssetPath: 'assets/images/lighter_zippo_lid.png',
```

- [ ] **Step 3: Update `LighterBodyWidget` to compose layered photorealistic Zippo**

When `skin.lidImageAssetPath != null`:
1. Render body image in background (`lighter_zippo_body.png`).
2. Wrap `Image.asset(skin.lidImageAssetPath!)` in an `AnimatedBuilder` driving:
   ```dart
   Transform(
     alignment: Alignment.bottomLeft,
     transform: Matrix4.identity()
       ..translate(hingeX, hingeY)
       ..rotateZ(-_lidAngle)
       ..translate(-hingeX, -hingeY),
     child: Image.asset(skin.lidImageAssetPath!),
   )
   ```
3. When `_lidAngle == 0.0`, lid sits squarely on top of the case; when `_lidAngle == 1.85`, lid rests at $106^\circ$.

- [ ] **Step 4: Run tests to verify compatibility**

Run: `flutter test`
Expected: PASS

- [ ] **Step 5: Commit changes**

```bash
git add pubspec.yaml assets/images/ lib/models/lighter_skin.dart lib/widgets/lighter_body_widget.dart test/lighter_body_test.dart
git commit -m "feat(graphics): integrate separated photorealistic HD assets for Zippo body and animated lid"
```

---

### Task 5: End-to-End Simulation, Test Suite & Browser Verification

**Files:**
- Test: `test/concert_screen_test.dart`
- Script: `scratch/verify_zippo_lid.mjs`

**Interfaces:**
- Automated headless Chrome DevTools verification across full interaction sequence

- [ ] **Step 1: Run full test suite & static analysis**

Run: `flutter test`
Expected: 100% tests passing.
Run: `flutter analyze`
Expected: 0 warnings, 0 errors.

- [ ] **Step 2: Build web release**

Run: `flutter build web --release`
Expected: Build succeeds.

- [ ] **Step 3: Run automated Chrome CDP verification script**

Create `scratch/verify_zippo_lid.mjs` that:
1. Connects to headless Chrome on port 9222.
2. Emulates mobile viewport (375x667).
3. Navigates to `http://localhost:8088/?skin=zippo`.
4. Captures:
   - `zippo_initial_open.png` (Zippo open & ignited).
5. Dispatches fast drag right from (100, 300) to (300, 300) with high velocity.
6. Waits 300ms and captures:
   - `zippo_fling_closed.png` (Lid closed flush, flame extinguished).
7. Dispatches tap on lighter body at (187, 450).
8. Waits 300ms and captures:
   - `zippo_click_opened.png` (Lid spring-opened, flame unlit).
9. Dispatches tap on spark wheel at (220, 350).
10. Waits 300ms and captures:
    - `zippo_struck_reignited.png` (Sparks fired, flame lit).

- [ ] **Step 4: Inspect captured screenshots for visual perfection**

Verify:
- Lid completely seals chimney when closed with zero flame clipping.
- Lid rotates smoothly without seams.
- Flame properly snuffs out when closing.
- Reignites only upon striking spark.

- [ ] **Step 5: Commit verification report and final code**

```bash
git add .
git commit -m "test(e2e): verify Zippo lid animation and directional fling physics in browser"
```
