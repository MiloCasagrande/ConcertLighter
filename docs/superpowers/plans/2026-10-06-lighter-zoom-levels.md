# Lighter Zoom Levels & Macro Flame Framing Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement interactive zoom framing for ConcertLighter, enabling switching between full-body base view (`1.0x`) and macro close-up view (`~2.4x`, showing top ~25% of lighter with enlarged flame) via the settings drawer and on-screen double-tap.

**Architecture:** Add `LighterZoom` enum to `LighterState`. In `ConcertScreen`, drive stage scaling, vertical offset, and flame expansion using a 300ms `AnimationController` so the wick and flame stay perfectly locked across all animation frames. In `CustomizerSheet`, add a "View" section with ChoiceChips. Apply `FilterQuality.medium` mipmapping in `LighterBodyWidget` for high-DPI rendering.

**Tech Stack:** Flutter, Dart, Provider (`LighterState`), GLSL Fragment Shaders (`FlameWidget`), Flutter Test.

**Spec:** `docs/superpowers/specs/2026-10-06-lighter-zoom-levels-design.md`

## Global Constraints

- Target platforms: Android, iOS, Web, macOS desktop.
- 60+ FPS continuous smooth rendering without UI thread blocking or layout shifts.
- Full vector fallback for all states so unit, widget, and headless test suites run with 100% pass rate.
- Non-Zippo skins (e.g. Classic) must remain completely unaffected in behavior (`isLidOpen` permanently true).
- Zero analyzer warnings/lints (`flutter analyze`).
- Mipmapped texture filtering (`FilterQuality.medium`) for all raster assets.

---

### Task 1: Zoom Model & State Management (`LighterState`)

**Files:**
- Modify: `lib/models/lighter_state.dart`
- Test: `test/models_test.dart`

**Interfaces:**
- Produces:
  - `enum LighterZoom { full, closeUp }`
  - `LighterZoom get zoom` in `LighterState`
  - `void setZoom(LighterZoom zoom)` in `LighterState`
  - `void toggleZoom()` in `LighterState`
  - `LighterState({LighterZoom initialZoom = LighterZoom.full, ...})`

- [ ] **Step 1: Write the failing tests in `test/models_test.dart`**

```dart
    test('LighterState tracks zoom level and toggles between full and closeUp', () {
      final state = LighterState();
      expect(state.zoom, LighterZoom.full);

      state.setZoom(LighterZoom.closeUp);
      expect(state.zoom, LighterZoom.closeUp);

      state.toggleZoom();
      expect(state.zoom, LighterZoom.full);

      state.toggleZoom();
      expect(state.zoom, LighterZoom.closeUp);
    });

    test('LighterState preserves zoom level across skin and profile changes', () {
      final state = LighterState(initialZoom: LighterZoom.closeUp);
      expect(state.zoom, LighterZoom.closeUp);

      final zippo = LighterSkin.defaultSkins.firstWhere((s) => s.bodyType == LighterBodyType.zippo);
      state.setSkin(zippo);
      expect(state.zoom, LighterZoom.closeUp);

      final profile = FlameProfile.defaultProfiles.last;
      state.setProfile(profile);
      expect(state.zoom, LighterZoom.closeUp);
    });
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/models_test.dart`  
Expected: FAIL (Undefined name 'LighterZoom')

- [ ] **Step 3: Implement `LighterZoom` and zoom state in `lib/models/lighter_state.dart`**

```dart
enum LighterZoom {
  full,
  closeUp,
}
```

In `LighterState`:
```dart
  LighterZoom _zoom;
  LighterZoom get zoom => _zoom;

  LighterState({
    LighterSkin? initialSkin,
    FlameProfile? initialProfile,
    bool initialIgnited = true,
    bool initialLidOpen = true,
    LighterZoom initialZoom = LighterZoom.full,
  })  : _activeSkin = initialSkin ?? LighterSkin.defaultSkins.first,
        _activeProfile = initialProfile ?? FlameProfile.defaultProfiles.first,
        _isIgnited = initialIgnited,
        _isLidOpen = (initialSkin ?? LighterSkin.defaultSkins.first).bodyType == LighterBodyType.zippo
            ? initialLidOpen
            : true,
        _zoom = initialZoom;

  void setZoom(LighterZoom zoom) {
    if (_zoom == zoom) return;
    _zoom = zoom;
    notifyListeners();
  }

  void toggleZoom() {
    setZoom(_zoom == LighterZoom.full ? LighterZoom.closeUp : LighterZoom.full);
  }
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/models_test.dart`  
Expected: PASS

- [ ] **Step 5: Commit changes**

```bash
git add lib/models/lighter_state.dart test/models_test.dart
git commit -m "feat(state): add LighterZoom enum and zoom state management to LighterState"
```

---

### Task 2: Settings Drawer View Selector (`CustomizerSheet`)

**Files:**
- Modify: `lib/widgets/customizer_sheet.dart`
- Test: `test/customizer_test.dart`

**Interfaces:**
- Consumes: `state.zoom`, `state.setZoom(zoom)`, `LighterZoom` from `lib/models/lighter_state.dart`
- Produces: "View" section in `CustomizerSheet` with ChoiceChips `Full` and `Close-Up`

- [ ] **Step 1: Write the failing tests in `test/customizer_test.dart`**

```dart
  testWidgets('CustomizerSheet allows selecting zoom view', (WidgetTester tester) async {
    final state = LighterState();

    await tester.pumpWidget(
      ChangeNotifierProvider<LighterState>.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(
            body: CustomizerSheet(),
          ),
        ),
      ),
    );

    expect(find.text('View'), findsOneWidget);
    expect(find.text('Full'), findsOneWidget);
    expect(find.text('Close-Up'), findsOneWidget);

    // Tap Close-Up
    await tester.tap(find.text('Close-Up'));
    await tester.pumpAndSettle();
    expect(state.zoom, LighterZoom.closeUp);

    // Tap Full
    await tester.tap(find.text('Full'));
    await tester.pumpAndSettle();
    expect(state.zoom, LighterZoom.full);
  });
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/customizer_test.dart`  
Expected: FAIL (Cannot find text 'View')

- [ ] **Step 3: Update `lib/widgets/customizer_sheet.dart`**

Add the "View" section above "Lighter Type":
```dart
              const Text(
                'View',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Full'),
                    selected: state.zoom == LighterZoom.full,
                    selectedColor: Colors.white24,
                    labelStyle: TextStyle(
                      color: state.zoom == LighterZoom.full ? Colors.white : Colors.white70,
                      fontWeight: state.zoom == LighterZoom.full ? FontWeight.bold : FontWeight.normal,
                    ),
                    backgroundColor: Colors.white10,
                    onSelected: (_) {
                      HapticService.lightClick();
                      state.setZoom(LighterZoom.full);
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Close-Up'),
                    selected: state.zoom == LighterZoom.closeUp,
                    selectedColor: Colors.white24,
                    labelStyle: TextStyle(
                      color: state.zoom == LighterZoom.closeUp ? Colors.white : Colors.white70,
                      fontWeight: state.zoom == LighterZoom.closeUp ? FontWeight.bold : FontWeight.normal,
                    ),
                    backgroundColor: Colors.white10,
                    onSelected: (_) {
                      HapticService.lightClick();
                      state.setZoom(LighterZoom.closeUp);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/customizer_test.dart`  
Expected: PASS

- [ ] **Step 5: Commit changes**

```bash
git add lib/widgets/customizer_sheet.dart test/customizer_test.dart
git commit -m "feat(ui): add View zoom level selector to CustomizerSheet"
```

---

### Task 3: ConcertScreen Layout Mathematics, Animation & Double-Tap Gesture

**Files:**
- Modify: `lib/screens/concert_screen.dart`
- Modify: `lib/widgets/lighter_body_widget.dart`
- Test: `test/concert_screen_test.dart`

**Interfaces:**
- Consumes: `state.zoom`, `state.toggleZoom()` from `LighterState`
- Produces:
  - Animated smooth camera zoom between `Full` and `Close-Up` with scale $2.4\times$ and bottom offset $-0.75 \times \text{bodyHeight}$
  - `onDoubleTap` handling on stage
  - `FilterQuality.medium` on `Image.asset` in `LighterBodyWidget`

- [ ] **Step 1: Write the failing tests in `test/concert_screen_test.dart`**

```dart
  testWidgets('ConcertScreen toggles zoom on double tap', (WidgetTester tester) async {
    final state = LighterState();

    await tester.pumpWidget(
      ChangeNotifierProvider<LighterState>.value(
        value: state,
        child: const MaterialApp(
          home: ConcertScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(state.zoom, LighterZoom.full);

    // Double tap the screen
    await tester.tap(find.byType(ConcertScreen));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byType(ConcertScreen));
    await tester.pumpAndSettle();

    expect(state.zoom, LighterZoom.closeUp);

    // Double tap again to return to full
    await tester.tap(find.byType(ConcertScreen));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byType(ConcertScreen));
    await tester.pumpAndSettle();

    expect(state.zoom, LighterZoom.full);
  });
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/concert_screen_test.dart`  
Expected: FAIL (state.zoom remains LighterZoom.full after double tap)

- [ ] **Step 3: Implement zoom animation & layout in `lib/screens/concert_screen.dart` & `lib/widgets/lighter_body_widget.dart`**

1. In `ConcertScreenState`:
   - Initialize `late AnimationController _zoomController` (duration: 300ms, `vsync: this`).
   - In `didChangeDependencies` or `_onStateChanged`:
     ```dart
     if (state.zoom == LighterZoom.closeUp && !_zoomController.isCompleted) {
       _zoomController.forward();
     } else if (state.zoom == LighterZoom.full && !_zoomController.isDismissed) {
       _zoomController.reverse();
     }
     ```
   - Dispose `_zoomController`.
2. Wrap the stage rendering in `AnimatedBuilder(animation: _zoomController, builder: ...)`:
   - $t = \text{CurvedAnimation(parent: _zoomController, curve: Curves.easeInOutCubic).value}$
   - Scale multiplier: $\text{scale} = 1.0 + 1.40 \times t$ ($1.0$ to $2.40$).
   - Body width: $\text{bodyWidth} = \text{baseBodyWidth} \times \text{scale}$.
   - Body height: $\text{bodyHeight} = \text{baseBodyHeight} \times \text{scale}$.
   - Body bottom offset: $\text{bodyBottom} = -\text{bodyHeight} \times 0.75 \times t$.
   - Body left: $\text{bodyLeft} = (\text{stageWidth} - \text{bodyWidth}) / 2.0$.
   - Body top: $\text{bodyTop} = \text{stageHeight} - \text{bodyHeight} - \text{bodyBottom}$.
   - Wick coordinates:
     - $\text{wickX} = \text{bodyLeft} + \text{bodyWidth} \times \text{skin.wickAnchorRatio.dx}$.
     - $\text{wickY} = \text{bodyTop} + \text{bodyHeight} \times \text{skin.wickAnchorRatio.dy}$.
   - Flame dimensions:
     - $\text{flameWidth} = \text{baseFlameWidth} \times \text{scale}$.
     - $\text{flameHeight} = \text{baseFlameHeight} \times \text{scale}$.
     - $\text{flameLeft} = \text{wickX} - \text{flameWidth} \times 0.50$.
     - $\text{flameTop} = \text{wickY} - \text{flameHeight} \times 0.90$.
   - In `LighterBodyWidget`: position body at `bottom: bodyBottom`.
3. In `GestureDetector`:
   - Add `onDoubleTap`:
     ```dart
     onDoubleTap: () {
       HapticService.lightClick();
       state.toggleZoom();
     },
     ```
4. In `lib/widgets/lighter_body_widget.dart`:
   - Add `filterQuality: FilterQuality.medium` to all `Image.asset` widgets.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/concert_screen_test.dart`  
Expected: PASS

- [ ] **Step 5: Commit changes**

```bash
git add lib/screens/concert_screen.dart lib/widgets/lighter_body_widget.dart test/concert_screen_test.dart
git commit -m "feat(ui): implement smooth animated zoom framing and double-tap gesture"
```

---

### Task 4: Full Regression & Static Analysis Verification

**Files:**
- Test: All test suites (`test/models_test.dart`, `test/customizer_test.dart`, `test/concert_screen_test.dart`, `test/lighter_body_test.dart`, `test/sensor_filter_test.dart`, `test/flame_painter_test.dart`, `test/lighter_lighting_test.dart`)

**Interfaces:**
- Verify entire codebase passes tests with 0 failures and 0 analyzer lints.

- [ ] **Step 1: Run full test suite**

Run: `flutter test`  
Expected: 100% tests pass (38+ tests).

- [ ] **Step 2: Run static analysis**

Run: `flutter analyze`  
Expected: 0 errors, 0 warnings, 0 lints.

- [ ] **Step 3: Commit any final polish or test updates**

```bash
git add .
git commit -m "test(regression): verify 100% test pass rate and static analysis clean for zoom feature"
```
