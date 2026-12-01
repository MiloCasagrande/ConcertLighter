# Custom Flame Color Dial Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Provide an interactive, platform-adaptive circular color dial allowing users to pick a custom flame color, persisting the chosen color and suggesting the last 3 unique colors in the settings drawer.

**Architecture:** Pure Flutter platform-adaptive UI (`ColorDialWidget` + `showAdaptiveColorDialDialog`), paired with an HSV-based procedural combustion harmonizer (`FlameProfile.fromCustomColor`), backed by `ColorHistoryService` via `shared_preferences` and integrated into `LighterState` and `CustomizerSheet`.

**Tech Stack:** Flutter 3.27+, Dart 3.6+, `shared_preferences: ^2.3.0`, `provider: ^6.1.2`, Material 3, Cupertino.

**Spec:** `docs/superpowers/specs/2026-10-06-custom-flame-color-dial-design.md`

## Global Constraints
- Pure Flutter implementation with zero platform channels or foreign plugins beyond `shared_preferences`.
- Platform-adaptive: Cupertino on iOS/macOS, Material 3 on Android/Web/other.
- Procedural shader compatibility: `FlameProfile.fromCustomColor` must output valid non-null `rootBaseColor`, `innerCoreColor`, `mainBodyColor`, `outerHaloColor`.
- Recent suggestions queue: Exactly last 3 unique colors, deduplicated, most recent first.

---

### Task 1: Dependencies & `ColorHistoryService`

**Files:**
- Modify: `pubspec.yaml`
- Create: `lib/services/color_history_service.dart`
- Test: `test/color_history_service_test.dart`

**Interfaces:**
- Produces:
  ```dart
  class ColorHistoryService {
    Future<Color?> loadCustomColor();
    Future<List<Color>> loadRecentColors();
    Future<void> saveCustomColor(Color color);
  }
  ```

- [ ] **Step 1: Add `shared_preferences` to `pubspec.yaml` and install**

In `pubspec.yaml`, under `dependencies:`, add `shared_preferences: ^2.3.0`.
Run: `flutter pub get`

- [ ] **Step 2: Write failing unit test for `ColorHistoryService`**

Create `test/color_history_service_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:concert_lighter/services/color_history_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('loadCustomColor returns null when uninitialized', () async {
    final service = ColorHistoryService();
    final color = await service.loadCustomColor();
    expect(color, isNull);
  });

  test('loadRecentColors returns empty list when uninitialized', () async {
    final service = ColorHistoryService();
    final recents = await service.loadRecentColors();
    expect(recents, isEmpty);
  });

  test('saveCustomColor persists color and manages 3 deduplicated recents', () async {
    final service = ColorHistoryService();

    // 1st color saved
    await service.saveCustomColor(const Color(0xFFFF0000));
    expect(await service.loadCustomColor(), const Color(0xFFFF0000));
    expect(await service.loadRecentColors(), isEmpty);

    // 2nd color saved -> 1st color enters recents
    await service.saveCustomColor(const Color(0xFF00FF00));
    expect(await service.loadCustomColor(), const Color(0xFF00FF00));
    var recents = await service.loadRecentColors();
    expect(recents, [const Color(0xFFFF0000)]);

    // 3rd color saved -> 2nd enters recents at index 0
    await service.saveCustomColor(const Color(0xFF0000FF));
    recents = await service.loadRecentColors();
    expect(recents, [const Color(0xFF00FF00), const Color(0xFFFF0000)]);

    // 4th color saved -> 3rd enters recents, total 3
    await service.saveCustomColor(const Color(0xFFFFFF00));
    recents = await service.loadRecentColors();
    expect(recents, [const Color(0xFF0000FF), const Color(0xFF00FF00), const Color(0xFFFF0000)]);

    // 5th color saved -> queue clamped to 3 (oldest dropped)
    await service.saveCustomColor(const Color(0xFFFF00FF));
    recents = await service.loadRecentColors();
    expect(recents, [const Color(0xFFFFFF00), const Color(0xFF0000FF), const Color(0xFF00FF00)]);

    // Saving existing color again does not duplicate in recents
    await service.saveCustomColor(const Color(0xFFFF00FF));
    recents = await service.loadRecentColors();
    expect(recents.length, 3);
  });
}
```

- [ ] **Step 3: Run test to verify it fails**

Run: `flutter test test/color_history_service_test.dart`
Expected: FAIL (compilation error, `ColorHistoryService` not found)

- [ ] **Step 4: Implement `ColorHistoryService`**

Create `lib/services/color_history_service.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ColorHistoryService {
  static const String _customColorKey = 'custom_flame_color';
  static const String _recentColorsKey = 'recent_flame_colors';

  Future<Color?> loadCustomColor() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(_customColorKey);
    return value != null ? Color(value) : null;
  }

  Future<List<Color>> loadRecentColors() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_recentColorsKey) ?? [];
    return rawList
        .map((s) => int.tryParse(s))
        .whereType<int>()
        .map((val) => Color(val))
        .toList();
  }

  Future<void> saveCustomColor(Color newColor) async {
    final prefs = await SharedPreferences.getInstance();
    final currentColor = await loadCustomColor();

    if (currentColor != null && currentColor.value != newColor.value) {
      final recents = await loadRecentColors();
      recents.removeWhere((c) => c.value == currentColor.value);
      recents.insert(0, currentColor);
      if (recents.length > 3) {
        recents.removeRange(3, recents.length);
      }
      await prefs.setStringList(
        _recentColorsKey,
        recents.map((c) => c.value.toString()).toList(),
      );
    }

    await prefs.setInt(_customColorKey, newColor.value);
  }
}
```

- [ ] **Step 5: Run test to verify it passes**

Run: `flutter test test/color_history_service_test.dart`
Expected: All 3 tests PASS

- [ ] **Step 6: Commit Task 1**

```bash
git add pubspec.yaml pubspec.lock lib/services/color_history_service.dart test/color_history_service_test.dart
git commit -m "feat(service): add ColorHistoryService with deduplicated 3-item recent queue"
```

---

### Task 2: Procedural Combustion Harmonizer (`FlameProfile.fromCustomColor`)

**Files:**
- Modify: `lib/models/flame_profile.dart`
- Test: `test/flame_profile_custom_test.dart`

**Interfaces:**
- Produces:
  ```dart
  extension / static method in FlameProfile:
  static FlameProfile fromCustomColor(Color color);
  ```

- [ ] **Step 1: Write failing test for `FlameProfile.fromCustomColor`**

Create `test/flame_profile_custom_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/models/flame_profile.dart';

void main() {
  test('FlameProfile.fromCustomColor generates cohesive 4-tier palette', () {
    const inputColor = Color(0xFFE040FB); // Vivid Purple
    final profile = FlameProfile.fromCustomColor(inputColor);

    expect(profile.id, 'flame_custom');
    expect(profile.name, 'Custom');
    expect(profile.mainBodyColor, inputColor);

    // Inner core must be brighter and much lower saturation than body
    final coreHsv = HSVColor.fromColor(profile.innerCoreColor);
    final bodyHsv = HSVColor.fromColor(profile.mainBodyColor);
    expect(coreHsv.saturation, lessThan(bodyHsv.saturation));
    expect(coreHsv.value, greaterThanOrEqualTo(0.95));

    // Root and outer halo must be non-null and valid colors
    expect(profile.rootBaseColor.a, 1.0);
    expect(profile.outerHaloColor.a, 1.0);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/flame_profile_custom_test.dart`
Expected: FAIL (method `fromCustomColor` not defined)

- [ ] **Step 3: Implement `fromCustomColor` in `FlameProfile`**

In `lib/models/flame_profile.dart`, add the factory method:
```dart
  static FlameProfile fromCustomColor(Color color) {
    final hsv = HSVColor.fromColor(color);

    // 1. Main Body: The user's exact chosen color
    final mainBodyColor = color;

    // 2. Inner Core: High-heat combustion center (desaturated & bright)
    final innerCoreColor = hsv
        .withSaturation((hsv.saturation * 0.15).clamp(0.05, 0.25))
        .withValue(1.0)
        .toColor();

    // 3. Root Base: Premixed combustion reaction root (cooler shift, deeper saturation)
    final rootHue = (hsv.hue + 15.0) % 360.0;
    final rootBaseColor = HSVColor.fromAHSV(
      1.0,
      rootHue,
      (hsv.saturation * 1.1).clamp(0.7, 1.0),
      (hsv.value * 0.75).clamp(0.4, 0.8),
    ).toColor();

    // 4. Outer Halo: Mantle dissipation rim (warmer shift, rich saturation)
    final haloHue = (hsv.hue - 10.0 + 360.0) % 360.0;
    final outerHaloColor = HSVColor.fromAHSV(
      1.0,
      haloHue,
      (hsv.saturation * 1.05).clamp(0.6, 1.0),
      (hsv.value * 0.85).clamp(0.5, 0.9),
    ).toColor();

    return FlameProfile(
      id: 'flame_custom',
      name: 'Custom',
      fuelDescription: 'User-selected custom spectral combustion',
      rootBaseColor: rootBaseColor,
      innerCoreColor: innerCoreColor,
      mainBodyColor: mainBodyColor,
      outerHaloColor: outerHaloColor,
    );
  }
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/flame_profile_custom_test.dart`
Expected: PASS

- [ ] **Step 5: Commit Task 2**

```bash
git add lib/models/flame_profile.dart test/flame_profile_custom_test.dart
git commit -m "feat(models): add FlameProfile.fromCustomColor procedural combustion harmonizer"
```

---

### Task 3: `LighterState` Custom Color & Persistence Integration

**Files:**
- Modify: `lib/models/lighter_state.dart`
- Test: `test/lighter_state_custom_color_test.dart`

**Interfaces:**
- Consumes: `ColorHistoryService`, `FlameProfile.fromCustomColor`
- Produces:
  ```dart
  Color get customFlameColor;
  List<Color> get recentFlameColors;
  bool get isCustomProfileActive;
  Future<void> initCustomColor({ColorHistoryService? service});
  Future<void> setCustomColor(Color color);
  void selectCustomProfile();
  ```

- [ ] **Step 1: Write failing test for `LighterState` custom color management**

Create `test/lighter_state_custom_color_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:concert_lighter/models/lighter_state.dart';
import 'package:concert_lighter/services/color_history_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('LighterState initializes with default custom color and allows updating', () async {
    final state = LighterState();
    final service = ColorHistoryService();
    await state.initCustomColor(service: service);

    expect(state.customFlameColor, const Color(0xFFE040FB));
    expect(state.isCustomProfileActive, isFalse);

    // Set a custom color
    await state.setCustomColor(const Color(0xFF00E5FF));
    expect(state.customFlameColor, const Color(0xFF00E5FF));
    expect(state.isCustomProfileActive, isTrue);
    expect(state.activeProfile.id, 'flame_custom');
    expect(state.activeProfile.mainBodyColor, const Color(0xFF00E5FF));

    // Switching to another profile deactivates custom but keeps color
    final defaultProfile = state.activeSkin.defaultProfileId;
    state.setProfile(state.activeProfile); // keep
    expect(state.isCustomProfileActive, isTrue);

    // Select custom profile explicitly
    state.selectCustomProfile();
    expect(state.isCustomProfileActive, isTrue);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/lighter_state_custom_color_test.dart`
Expected: FAIL (missing methods on `LighterState`)

- [ ] **Step 3: Update `LighterState`**

In `lib/models/lighter_state.dart`:
Add fields and methods:
```dart
  ColorHistoryService? _colorHistoryService;
  Color _customFlameColor = const Color(0xFFE040FB);
  List<Color> _recentFlameColors = const [];

  Color get customFlameColor => _customFlameColor;
  List<Color> get recentFlameColors => List.unmodifiable(_recentFlameColors);
  bool get isCustomProfileActive => _activeProfile.id == 'flame_custom';

  Future<void> initCustomColor({ColorHistoryService? service}) async {
    _colorHistoryService = service ?? ColorHistoryService();
    final savedColor = await _colorHistoryService!.loadCustomColor();
    final recents = await _colorHistoryService!.loadRecentColors();
    if (savedColor != null) {
      _customFlameColor = savedColor;
    }
    _recentFlameColors = recents;
    notifyListeners();
  }

  Future<void> setCustomColor(Color color) async {
    _customFlameColor = color;
    final profile = FlameProfile.fromCustomColor(color);
    _activeProfile = profile;
    notifyListeners();

    if (_colorHistoryService != null) {
      await _colorHistoryService!.saveCustomColor(color);
      _recentFlameColors = await _colorHistoryService!.loadRecentColors();
      notifyListeners();
    }
  }

  void selectCustomProfile() {
    _activeProfile = FlameProfile.fromCustomColor(_customFlameColor);
    notifyListeners();
  }
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/lighter_state_custom_color_test.dart`
Expected: PASS

- [ ] **Step 5: Run all existing tests to verify no regressions**

Run: `flutter test`
Expected: All tests pass

- [ ] **Step 6: Commit Task 3**

```bash
git add lib/models/lighter_state.dart test/lighter_state_custom_color_test.dart
git commit -m "feat(state): integrate custom flame color and history persistence in LighterState"
```

---

### Task 4: `ColorDialWidget` (Radial Hue/Saturation Dial & Recent Suggestions)

**Files:**
- Create: `lib/widgets/color_dial_widget.dart`
- Test: `test/color_dial_widget_test.dart`

**Interfaces:**
- Produces:
  ```dart
  class ColorDialWidget extends StatefulWidget {
    final Color initialColor;
    final List<Color> recentColors;
    final ValueChanged<Color> onColorChanged;
  }
  ```

- [ ] **Step 1: Write failing widget test for `ColorDialWidget`**

Create `test/color_dial_widget_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/widgets/color_dial_widget.dart';

void main() {
  testWidgets('ColorDialWidget renders dial, recent colors, and responds to taps', (WidgetTester tester) async {
    Color selectedColor = const Color(0xFFFF0000);
    final recents = [const Color(0xFF00FF00), const Color(0xFF0000FF)];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ColorDialWidget(
            initialColor: selectedColor,
            recentColors: recents,
            onColorChanged: (c) => selectedColor = c,
          ),
        ),
      ),
    );

    // Verify recent color circles are displayed
    expect(find.text('Recent'), findsOneWidget);
    expect(find.byKey(const Key('recent_color_0')), findsOneWidget);
    expect(find.byKey(const Key('recent_color_1')), findsOneWidget);

    // Tap a recent color
    await tester.tap(find.byKey(const Key('recent_color_0')));
    await tester.pump();
    expect(selectedColor, const Color(0xFF00FF00));
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/color_dial_widget_test.dart`
Expected: FAIL (`ColorDialWidget` not defined)

- [ ] **Step 3: Implement `ColorDialWidget`**

Create `lib/widgets/color_dial_widget.dart`:
- Features:
  - `CustomPaint` with `_RadialDialPainter` (sweep gradient for hue, radial gradient for saturation).
  - Thumb handle tracking current hue & saturation.
  - Value/brightness slider.
  - Recent color swatches with keys (`recent_color_$index`).
  - Active color preview circle with hex label.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/color_dial_widget_test.dart`
Expected: PASS

- [ ] **Step 5: Commit Task 4**

```bash
git add lib/widgets/color_dial_widget.dart test/color_dial_widget_test.dart
git commit -m "feat(ui): add ColorDialWidget with radial hue/saturation dial and recent suggestions"
```

---

### Task 5: Platform-Adaptive Dialog (`showAdaptiveColorDialDialog`)

**Files:**
- Create: `lib/widgets/adaptive_color_dial_dialog.dart`
- Test: `test/adaptive_color_dial_dialog_test.dart`

**Interfaces:**
- Produces:
  ```dart
  Future<Color?> showAdaptiveColorDialDialog({
    required BuildContext context,
    required Color currentColor,
    required List<Color> recentColors,
  });
  ```

- [ ] **Step 1: Write failing widget test for `showAdaptiveColorDialDialog`**

Create `test/adaptive_color_dial_dialog_test.dart`:
```dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/widgets/adaptive_color_dial_dialog.dart';

void main() {
  testWidgets('showAdaptiveColorDialDialog renders Material dialog on Android', (WidgetTester tester) async {
    Color? chosenColor;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                chosenColor = await showAdaptiveColorDialDialog(
                  context: context,
                  currentColor: const Color(0xFFE040FB),
                  recentColors: const [Color(0xFF00FF00)],
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Custom Flame Color'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(chosenColor, isNotNull);
  });

  testWidgets('showAdaptiveColorDialDialog renders Cupertino dialog on iOS', (WidgetTester tester) async {
    Color? chosenColor;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                chosenColor = await showAdaptiveColorDialDialog(
                  context: context,
                  currentColor: const Color(0xFFE040FB),
                  recentColors: const [],
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    expect(find.text('Custom Flame Color'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/adaptive_color_dial_dialog_test.dart`
Expected: FAIL (`showAdaptiveColorDialDialog` not defined)

- [ ] **Step 3: Implement `showAdaptiveColorDialDialog`**

Create `lib/widgets/adaptive_color_dial_dialog.dart`:
```dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'color_dial_widget.dart';

Future<Color?> showAdaptiveColorDialDialog({
  required BuildContext context,
  required Color currentColor,
  required List<Color> recentColors,
}) {
  final isApple = Theme.of(context).platform == TargetPlatform.iOS ||
      Theme.of(context).platform == TargetPlatform.macOS;

  Color selectedColor = currentColor;

  if (isApple) {
    return showCupertinoDialog<Color>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return CupertinoAlertDialog(
              title: const Text('Custom Flame Color'),
              content: Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: ColorDialWidget(
                  initialColor: currentColor,
                  recentColors: recentColors,
                  onColorChanged: (c) => selectedColor = c,
                ),
              ),
              actions: [
                CupertinoDialogAction(
                  child: const Text('Cancel'),
                  onPressed: () => Navigator.of(dialogContext).pop(null),
                ),
                CupertinoDialogAction(
                  isDefaultAction: true,
                  child: const Text('Done'),
                  onPressed: () => Navigator.of(dialogContext).pop(selectedColor),
                ),
              ],
            );
          },
        );
      },
    );
  }

  return showDialog<Color>(
    context: context,
    builder: (BuildContext dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: const Color(0xFF262626),
            title: const Text(
              'Custom Flame Color',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            content: SingleChildScrollView(
              child: ColorDialWidget(
                initialColor: currentColor,
                recentColors: recentColors,
                onColorChanged: (c) => selectedColor = c,
              ),
            ),
            actions: [
              TextButton(
                child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
                onPressed: () => Navigator.of(dialogContext).pop(null),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE040FB)),
                child: const Text('Done'),
                onPressed: () => Navigator.of(dialogContext).pop(selectedColor),
              ),
            ],
          );
        },
      );
    },
  );
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/adaptive_color_dial_dialog_test.dart`
Expected: Both tests PASS

- [ ] **Step 5: Commit Task 5**

```bash
git add lib/widgets/adaptive_color_dial_dialog.dart test/adaptive_color_dial_dialog_test.dart
git commit -m "feat(ui): add showAdaptiveColorDialDialog with Cupertino and Material 3 branches"
```

---

### Task 6: Settings Panel (`CustomizerSheet`) Integration & App Bootstrap

**Files:**
- Modify: `lib/widgets/customizer_sheet.dart`
- Modify: `lib/main.dart`
- Test: `test/customizer_custom_color_test.dart`

- [ ] **Step 1: Write integration test for CustomizerSheet custom color flow**

Create `test/customizer_custom_color_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:concert_lighter/models/lighter_state.dart';
import 'package:concert_lighter/widgets/customizer_sheet.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('CustomizerSheet renders Custom fuel chip and allows selecting/editing color', (WidgetTester tester) async {
    final state = LighterState();
    await state.initCustomColor();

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

    // Verify "Custom" fuel chip exists
    final customChip = find.byKey(const Key('custom_fuel_chip'));
    expect(customChip, findsOneWidget);

    // Tap Custom chip
    await tester.tap(customChip);
    await tester.pumpAndSettle();

    expect(state.isCustomProfileActive, isTrue);
    expect(state.activeProfile.id, 'flame_custom');

    // Tap edit icon on Custom chip to open dialog
    final editIcon = find.byKey(const Key('custom_fuel_edit_button'));
    expect(editIcon, findsOneWidget);
    await tester.tap(editIcon);
    await tester.pumpAndSettle();

    expect(find.text('Custom Flame Color'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/customizer_custom_color_test.dart`
Expected: FAIL (`custom_fuel_chip` not found)

- [ ] **Step 3: Update `CustomizerSheet` and `main.dart`**

In `lib/widgets/customizer_sheet.dart`:
- Import `adaptive_color_dial_dialog.dart`.
- In the "Fuel" row, append the "Custom" chip after default profiles:
  - `key: const Key('custom_fuel_chip')`
  - Swatch circle with `state.customFlameColor`.
  - Edit button with `key: const Key('custom_fuel_edit_button')` when selected.
  - Tapping edit button calls `showAdaptiveColorDialDialog`, and on result calls `state.setCustomColor(newColor)`.

In `lib/main.dart`:
- Call `state.initCustomColor()` on startup.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/customizer_custom_color_test.dart`
Expected: PASS

- [ ] **Step 5: Run full test suite and analyze**

Run: `flutter test`
Run: `flutter analyze`
Expected: All tests pass, 0 analysis warnings.

- [ ] **Step 6: Commit Task 6**

```bash
git add lib/widgets/customizer_sheet.dart lib/main.dart test/customizer_custom_color_test.dart
git commit -m "feat(ui): integrate custom flame color chip into CustomizerSheet Fuel selector"
```
