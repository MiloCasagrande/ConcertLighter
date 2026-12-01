# Design Document: Custom Flame Color Dial with Platform-Adaptive UI

## 1. Executive Summary

This feature empowers users to choose any custom color for the lighter's procedural gas flame using an interactive, platform-adaptive circular color dial. The application remembers the selected custom color and suggests the last 3 unique colors whenever the user opens the color picker. The custom color option seamlessly integrates into the options/settings drawer under "Fuel", deriving a physically plausible, 4-tier GPU shader combustion palette from the single user-selected color.

---

## 2. Architecture & Components

```mermaid
flowchart TD
    subgraph UI ["User Interface Layer"]
        CS[CustomizerSheet] -->|Opens modal| AD[showAdaptiveColorDialDialog]
        AD -->|Embeds| CDW[ColorDialWidget]
        CDW -->|Selects color| AD
    end

    subgraph State ["State & Services Layer"]
        AD -->|setCustomColor| LS[LighterState]
        LS -->|Loads / Saves| CHS[ColorHistoryService]
        CHS -->|Persists| SP[SharedPreferences]
        LS -->|Generates| PCH[FlameProfile.fromCustomColor]
    end

    subgraph Rendering ["Rendering Layer"]
        PCH -->|Supplies 4-tier palette| FW[FlameWidget]
        FW -->|Uniforms| FS[flame.frag GPU Shader]
    end
```

### Key Components

1. **`ColorHistoryService`** (`lib/services/color_history_service.dart`):
   - Handles asynchronous storage and retrieval of the active custom color and a deduplicated history of up to 3 recent unique colors via `shared_preferences`.
2. **`FlameProfile.fromCustomColor`** (`lib/models/flame_profile.dart`):
   - Decomposes any chosen `Color` into an authentic 4-tier chemical combustion palette: `rootBaseColor`, `innerCoreColor`, `mainBodyColor`, and `outerHaloColor`.
3. **`ColorDialWidget`** (`lib/widgets/color_dial_widget.dart`):
   - A pure Flutter 2D radial color dial using `CustomPaint` (Hue on angular dimension $\theta \in [0^\circ, 360^\circ]$, Saturation on radial dimension $r/R \in [0.0, 1.0]$) and a brightness slider.
   - Displays the last 3 unique color suggestion swatches below the dial.
4. **`showAdaptiveColorDialDialog`** (`lib/widgets/adaptive_color_dial_dialog.dart`):
   - Platform-adaptive modal hosting `ColorDialWidget`.
   - On iOS / macOS: Styled with Cupertino conventions (`showCupertinoDialog`, `CupertinoPopupSurface`, `CupertinoDialogAction`).
   - On Android / Web: Styled with Material 3 conventions (`showDialog`, `AlertDialog`, `FilledButton`, `TextButton`).
5. **`CustomizerSheet`** (`lib/widgets/customizer_sheet.dart`):
   - Extends the "Fuel" horizontal selector with a dynamic "Custom" chip featuring an active color preview and edit trigger.

---

## 3. Data Specification & Persistence

### Storage Schema
- `shared_preferences` keys:
  - `custom_flame_color` (`int`, 32-bit ARGB value): The current saved custom color. Default: `0xFFE040FB` (neon magenta flame).
  - `recent_flame_colors` (`List<String>` of hex integer strings): Ordered list of up to 3 previously used unique colors (most recent first).

### Deduplication and FIFO Queue Logic
When `saveCustomColor(Color newColor)` is called:
```dart
Future<void> saveCustomColor(Color newColor) async {
  final currentColor = await loadCustomColor();
  if (currentColor != null && currentColor.value != newColor.value) {
    var recents = await loadRecentColors();
    // Remove if already present in recents to avoid duplicates
    recents.removeWhere((c) => c.value == currentColor.value);
    // Prepend previous active color
    recents.insert(0, currentColor);
    // Clamp to at most 3 colors
    if (recents.length > 3) {
      recents = recents.sublist(0, 3);
    }
    await _saveRecentColors(recents);
  }
  await _prefs.setInt('custom_flame_color', newColor.value);
}
```

---

## 4. Procedural Combustion Harmonizer

The GPU fragment shader (`assets/shaders/flame.frag`) renders fluid, turbulent flame dynamics by interpolating between 4 distinct temperature tiers. Rather than rendering a flat single color, `FlameProfile.fromCustomColor(Color base)` derives a cohesive combustion spectrum:

```dart
static FlameProfile fromCustomColor(Color color) {
  final hsv = HSVColor.fromColor(color);

  // 1. Main Body: The user's exact chosen color
  final mainBodyColor = color;

  // 2. Inner Core: High-temperature incandescent core
  // Desaturated to ~15% and maximum value for a brilliant white-hot glow tinted with the hue
  final innerCoreColor = hsv
      .withSaturation((hsv.saturation * 0.15).clamp(0.05, 0.25))
      .withValue(1.0)
      .toColor();

  // 3. Root Base: Premixed chemical reaction root at wick orifice
  // Shift hue +15° cooler (toward cyan/blue), deepen saturation and moderate value
  final rootHue = (hsv.hue + 15.0) % 360.0;
  final rootBaseColor = HSVColor.fromAHSV(
    1.0,
    rootHue,
    (hsv.saturation * 1.1).clamp(0.7, 1.0),
    (hsv.value * 0.75).clamp(0.4, 0.8),
  ).toColor();

  // 4. Outer Halo: Mantle dissipation rim
  // Shift hue -10° warmer, rich saturation, gentle value falloff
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

---

## 5. UI & Interaction Design

### 5.1 Color Dial Widget (`ColorDialWidget`)
- **Dimensions**: $220 \times 220\text{px}$ circular disc.
- **Gesture Tracking**:
  - `GestureDetector(onPanStart, onPanUpdate, onTapDown)` computes touch position relative to the dial center:
    $$\Delta x = x - \text{centerX}, \quad \Delta y = y - \text{centerY}$$
    $$r = \min\left(\sqrt{\Delta x^2 + \Delta y^2}, R\right), \quad \text{saturation} = \frac{r}{R}$$
    $$\theta = \left(\text{atan2}(\Delta y, \Delta x) \times \frac{180}{\pi} + 360\right) \bmod 360, \quad \text{hue} = \theta$$
- **Brightness Slider**:
  - Horizontal track controlling HSV `value` $\in [0.15, 1.0]$.
- **Recent Suggestions Row**:
  - Row displaying:
    - Text: `"Recent:"`
    - Up to 3 circular chips ($32\text{px}$ diameter) showing `recentColors`.
    - Tapping a chip updates the dial thumb and color state immediately.

### 5.2 Platform Adaptation
- Evaluates `Theme.of(context).platform`:
  - **Cupertino (`TargetPlatform.iOS`, `TargetPlatform.macOS`)**:
    - Dialog: `showCupertinoDialog`
    - Background: `CupertinoPopupSurface` with translucent dark material and $14\text{px}$ corner radius.
    - Actions: `CupertinoDialogAction` (`"Cancel"` in standard style, `"Done"` in bold).
  - **Material 3 (`TargetPlatform.android`, `TargetPlatform.fuchsia`, `TargetPlatform.linux`, `TargetPlatform.windows`)**:
    - Dialog: `showDialog` with Material 3 `AlertDialog`.
    - Corner radius: $28\text{px}$.
    - Actions: `TextButton("Cancel")` and `FilledButton("Done")`.

### 5.3 Settings Panel Integration (`CustomizerSheet`)
- In the horizontal "Fuel" scrollable row:
  - Appended chip: `"Custom"`.
  - Leading color indicator: circular swatch of `customFlameColor`.
  - When active:
    - Highlighted border with active custom color.
    - Displays an edit pencil icon (`Icons.edit` or `CupertinoIcons.pencil`).
    - Tapping the selected chip or edit icon triggers `showAdaptiveColorDialDialog`.
  - When inactive:
    - Tapping selects the custom profile without opening the dialog immediately, allowing quick toggling.

---

## 6. Testing & Quality Assurance Plan

### Unit Tests
1. **`ColorHistoryServiceTest`**:
   - Verify loading returns default when uninitialized.
   - Verify saving a new color persists it.
   - Verify previous color is added to recents (deduplicated, capped at 3).
   - Verify saving the same color twice does not create duplicate entries.
2. **`FlameProfileCustomTest`**:
   - Verify `FlameProfile.fromCustomColor` generates valid, distinct `innerCoreColor`, `rootBaseColor`, `mainBodyColor`, and `outerHaloColor`.
   - Verify core is significantly brighter and desaturated compared to body.

### Widget Tests
1. **`ColorDialWidgetTest`**:
   - Test interaction: dragging inside dial updates selected color.
   - Test tapping recent color swatch updates active selection.
   - Test brightness slider updates HSV value.
2. **`CustomizerSheetTest`**:
   - Verify "Custom" chip appears in the Fuel section.
   - Verify tapping "Custom" selects it.
   - Verify tapping edit icon opens the adaptive dialog.
   - Test platform adaptation on iOS vs Android/Web.

---

## 7. Migration & Dependencies
- Dependency to add in `pubspec.yaml`:
  - `shared_preferences: ^2.3.0`
- Backward compatibility:
  - All existing default profiles (Butane, Naphtha, Boric Acid, etc.) remain untouched and fully functional.
  - If no custom color was ever saved, defaults to vibrant neon magenta (`0xFFE040FB`).
