# Architecture Improvement Proposal: ConcertLighter

**Document Version:** 1.0.0  
**Target Architecture:** Layered Flutter Architecture (Presentation / MVVM, Domain, Data / Repository)  
**Reference Skill:** `flutter-apply-architecture-best-practices`  
**Status:** Ready for Implementation  

---

## Table of Contents
1. [Executive Summary & Architectural Diagnosis](#1-executive-summary--architectural-diagnosis)
2. [Current Architecture vs. Target Architecture](#2-current-architecture-vs-target-architecture)
3. [Target Layered Design & Contracts](#3-target-layered-design--contracts)
   - [3.1 Data Layer (`lib/data/`)](#31-data-layer-libdata)
   - [3.2 Domain Layer (`lib/domain/`)](#32-domain-layer-libdomain)
   - [3.3 UI Layer (`lib/ui/`)](#33-ui-layer-libui)
4. [Dependency Injection & App Composition](#4-dependency-injection--app-composition)
5. [File Reorganization & Path Mapping](#5-file-reorganization--path-mapping)
6. [Step-by-Step Phased Execution Plan](#6-step-by-step-phased-execution-plan)
   - [Phase 1: Data & Domain Layer Foundation](#phase-1-data--domain-layer-foundation)
   - [Phase 2: Presentation ViewModels Extraction](#phase-2-presentation-viewmodels-extraction)
   - [Phase 3: View Thinning & Presentation Refactoring](#phase-3-view-thinning--presentation-refactoring)
   - [Phase 4: Directory Restructuring & Import Relocation](#phase-4-directory-restructuring--import-relocation)
   - [Phase 5: Verification & Quality Gate](#phase-5-verification--quality-gate)
7. [Testing Strategy & Regression Matrix](#7-testing-strategy--regression-matrix)
8. [Acceptance Criteria](#8-acceptance-criteria)

---

## 1. Executive Summary & Architectural Diagnosis

An architectural review of the **ConcertLighter** codebase was conducted against Flutter production architecture standards (`flutter-apply-architecture-best-practices`). The application is currently stable and functionally complete with 72 passing tests. However, it exhibits architectural anti-patterns that create maintenance friction, hinder testability, and violate strict separation of concerns.

### Key Anti-Patterns Identified

1. **Monolithic Presentation Screen (`ConcertScreen` in [`lib/screens/concert_screen.dart`](../../lib/screens/concert_screen.dart)):**
   - **Symptom:** `ConcertScreen` is a 388-line `StatefulWidget` handling hardware sensors (`SensorService`), stream subscriptions (`tiltStream`, `lidFlickStream`), gesture-based manual tilt math, fling velocity detection for Flip-Top lid snapping, layout geometry for 5 distinct lighter bodies, zoom interpolation logic, haptic triggers, and UI layout.
   - **Violation:** Views must be dumb UI components limited to rendering, layout constraints, animations, and delegating user intents to a ViewModel.

2. **Misplaced ViewModel & Lack of Inversion (`LighterState` in [`lib/models/lighter_state.dart`](../../lib/models/lighter_state.dart)):**
   - **Symptom:** `LighterState` is a `ChangeNotifier` placed in the `models/` folder. It directly instantiates external services (`_colorHistoryService ??= ColorHistoryService()`), performs async persistence orchestration, and mixes domain properties with presentation states.
   - **Violation:** Models should be immutable domain entities. ViewModels belong in the UI layer and must receive repository abstractions via constructor dependency injection.

3. **Missing Repository Abstraction Layer:**
   - **Symptom:** Data fixtures (`defaultSkins` and `defaultProfiles`) are hardcoded as static constants directly inside domain models [`LighterSkin`](../../lib/models/lighter_skin.dart) and [`FlameProfile`](../../lib/models/flame_profile.dart). [`ColorHistoryService`](../../lib/services/color_history_service.dart) mixes raw `SharedPreferences` string/int operations with queue deduplication and capping logic.
   - **Violation:** External access must go through stateless Services, while Repositories consume Services, apply caching, enforce collection business logic, and expose clean Domain models to ViewModels.

4. **Flat / Unstructured File Organization:**
   - **Symptom:** Legacy flat folder structure (`lib/models`, `lib/screens`, `lib/services`, `lib/widgets`).
   - **Violation:** Flutter best practices recommend a hybrid architecture: grouping UI components by feature (`lib/ui/features/<feature>/`), and Data/Domain components by type (`lib/data/`, `lib/domain/`).

---

## 2. Current Architecture vs. Target Architecture

### Current Structure (Flat & Coupled)

```text
lib/
├── main.dart                       # Direct instantiation and query parsing
├── models/
│   ├── flame_profile.dart          # Domain entity + static mock fixtures + procedural math
│   ├── lighter_skin.dart           # Domain entity + static mock fixtures
│   └── lighter_state.dart          # ChangeNotifier (ViewModel) + storage coordination
├── screens/
│   └── concert_screen.dart         # Monolithic View + Hardware sensor + Gesture physics
├── services/
│   ├── color_history_service.dart  # SharedPreferences + queue deduplication logic
│   ├── haptic_service.dart         # Static wrapper for HapticFeedback
│   └── sensor_service.dart         # Accelerometer stream + low pass filter
└── widgets/                        # All UI components mixed together
    ├── adaptive_color_dial_dialog.dart
    ├── ambient_glow_widget.dart
    ├── color_dial_widget.dart
    ├── customizer_sheet.dart
    ├── flame_painter.dart
    ├── flame_widget.dart
    ├── lighter_body_widget.dart
    └── lighter_lighting_overlay.dart
```

### Target Architecture (Hybrid Layered MVVM)

```text
lib/
├── main.dart
├── data/
│   ├── repositories/
│   │   ├── color_history_repository.dart  # Contract & implementation for custom colors
│   │   ├── flame_profile_repository.dart  # Catalog of available flame profiles
│   │   └── lighter_skin_repository.dart   # Catalog of lighter skins
│   └── services/
│       ├── color_storage_service.dart     # Raw SharedPreferences access
│       ├── haptic_service.dart            # Haptic vibration wrapper
│       └── sensor_service.dart            # Accelerometer & tilt low-pass filter
├── domain/
│   ├── models/
│   │   ├── flame_profile.dart             # Pure immutable profile entity
│   │   ├── lighter_skin.dart              # Pure immutable skin entity
│   │   └── lighter_zoom.dart              # Zoom mode enum
│   └── use_cases/
│       └── generate_custom_flame_profile.dart # Procedural combustion harmonic derivation
└── ui/
    ├── core/                              # Shared presentation renderers & widgets
    │   ├── ambient_glow_widget.dart
    │   ├── flame_painter.dart
    │   ├── flame_widget.dart
    │   └── lighter_lighting_overlay.dart
    └── features/
        ├── concert_stage/                 # Main simulation feature
        │   ├── view_models/
        │   │   └── concert_stage_view_model.dart # State & coordination for flame, tilt, lid
        │   └── views/
        │       ├── concert_screen.dart
        │       └── lighter_body_widget.dart
        └── customizer/                    # Customization feature
            ├── view_models/
            │   └── customizer_view_model.dart    # Manages selection and color dial flow
            └── views/
                ├── adaptive_color_dial_dialog.dart
                ├── color_dial_widget.dart
                └── customizer_sheet.dart
```

---

## 3. Target Layered Design & Contracts

### 3.1 Data Layer (`lib/data/`)

The Data layer manages data persistence, sensor feeds, and external APIs.

#### `ColorStorageService` ([`lib/data/services/color_storage_service.dart`](../../lib/data/services/color_storage_service.dart))
Stateless client interfacing with `SharedPreferences`. Returns raw primitive types.

```dart
abstract class ColorStorageService {
  Future<int?> readCustomColorArgb();
  Future<void> writeCustomColorArgb(int argb);
  Future<List<int>> readRecentColorArgbs();
  Future<void> writeRecentColorArgbs(List<int> argbs);
}

class SharedPreferencesColorStorageService implements ColorStorageService {
  static const String customColorKey = 'custom_flame_color';
  static const String recentColorsKey = 'recent_flame_colors';

  @override
  Future<int?> readCustomColorArgb() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(customColorKey);
  }

  @override
  Future<void> writeCustomColorArgb(int argb) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(customColorKey, argb);
  }

  @override
  Future<List<int>> readRecentColorArgbs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(recentColorsKey) ?? const [];
    return raw.map((s) => int.tryParse(s)).whereType<int>().toList();
  }

  @override
  Future<void> writeRecentColorArgbs(List<int> argbs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      recentColorsKey,
      argbs.map((v) => v.toString()).toList(),
    );
  }
}
```

#### `ColorHistoryRepository` ([`lib/data/repositories/color_history_repository.dart`](../../lib/data/repositories/color_history_repository.dart))
Enforces the 3-item deduplication queue and transforms raw ARGB integers into `Color` domain objects.

```dart
abstract class ColorHistoryRepository {
  Future<Color?> getSavedCustomColor();
  Future<List<Color>> getRecentColors();
  Future<void> saveColorSelection(Color newColor);
}

class DefaultColorHistoryRepository implements ColorHistoryRepository {
  final ColorStorageService _storageService;

  DefaultColorHistoryRepository({required ColorStorageService storageService})
      : _storageService = storageService;

  @override
  Future<Color?> getSavedCustomColor() async {
    final argb = await _storageService.readCustomColorArgb();
    return argb != null ? Color(argb) : null;
  }

  @override
  Future<List<Color>> getRecentColors() async {
    final argbs = await _storageService.readRecentColorArgbs();
    return argbs.map((v) => Color(v)).toList();
  }

  @override
  Future<void> saveColorSelection(Color newColor) async {
    final current = await getSavedCustomColor();
    if (current != null && current.toARGB32() != newColor.toARGB32()) {
      final recents = (await getRecentColors()).toList();
      recents.removeWhere((c) => c.toARGB32() == current.toARGB32());
      recents.insert(0, current);
      if (recents.length > 3) {
        recents.removeRange(3, recents.length);
      }
      await _storageService.writeRecentColorArgbs(
        recents.map((c) => c.toARGB32()).toList(),
      );
    }
    await _storageService.writeCustomColorArgb(newColor.toARGB32());
  }
}
```

#### `LighterSkinRepository` & `FlameProfileRepository`
Isolate preset configurations from domain classes, enabling easy catalog extension, testing, or remote fetching in the future.

```dart
abstract class LighterSkinRepository {
  List<LighterSkin> getAllSkins();
  LighterSkin getDefaultSkin();
  LighterSkin? findSkinByIdOrName(String query);
}

abstract class FlameProfileRepository {
  List<FlameProfile> getAllProfiles();
  FlameProfile getDefaultProfile();
  FlameProfile? findProfileByIdOrName(String query);
  FlameProfile getProfileForId(String id);
}
```

---

### 3.2 Domain Layer (`lib/domain/`)

Pure Dart entities independent of external plugins or storage implementations.

- **`LighterSkin`** ([`lib/domain/models/lighter_skin.dart`](../../lib/domain/models/lighter_skin.dart)): Immutable entity with visual attributes, anchor ratios, and body types.
- **`FlameProfile`** ([`lib/domain/models/flame_profile.dart`](../../lib/domain/models/flame_profile.dart)): Combustion color profile entity.
- **`LighterZoom`** ([`lib/domain/models/lighter_zoom.dart`](../../lib/domain/models/lighter_zoom.dart)): Enum (`full`, `closeUp`).
- **`GenerateCustomFlameProfileUseCase`** ([`lib/domain/use_cases/generate_custom_flame_profile.dart`](../../lib/domain/use_cases/generate_custom_flame_profile.dart)):
  Encapsulates the 4-stage HSV combustion harmonic derivation (Root Base, Inner Core, Main Body, Outer Halo).

---

### 3.3 UI Layer (`lib/ui/`)

Implements MVVM using `ChangeNotifier` and `ListenableBuilder` / `context.watch`.

#### `ConcertStageViewModel` ([`lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart`](../../lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart))
Owns hardware tilt listeners, flick detection, ignition toggling, zoom transitions, and active skin/profile coordination.

```dart
class ConcertStageViewModel extends ChangeNotifier {
  final LighterSkinRepository _skinRepository;
  final FlameProfileRepository _profileRepository;
  final ColorHistoryRepository _colorHistoryRepository;
  final SensorService _sensorService;
  final HapticService _hapticService;

  StreamSubscription<Offset>? _tiltSub;
  StreamSubscription<bool>? _flickSub;

  Offset _tilt = Offset.zero;
  Offset get tilt => _tilt;

  late LighterSkin _activeSkin;
  LighterSkin get activeSkin => _activeSkin;

  late FlameProfile _activeProfile;
  FlameProfile get activeProfile => _activeProfile;

  bool _isIgnited = true;
  bool get isIgnited => _isIgnited;

  bool _isLidOpen = true;
  bool get isLidOpen => _isLidOpen;

  LighterZoom _zoom = LighterZoom.full;
  LighterZoom get zoom => _zoom;

  double _flickerIntensity = 1.0;
  double get flickerIntensity => _flickerIntensity;

  Color _customFlameColor = const Color(0xFFE040FB);
  Color get customFlameColor => _customFlameColor;

  List<Color> _recentFlameColors = const [];
  List<Color> get recentFlameColors => _recentFlameColors;

  bool get isCustomProfileActive => _activeProfile.id == 'flame_custom';

  ConcertStageViewModel({
    required LighterSkinRepository skinRepository,
    required FlameProfileRepository profileRepository,
    required ColorHistoryRepository colorHistoryRepository,
    required SensorService sensorService,
    required HapticService hapticService,
    LighterSkin? initialSkin,
    FlameProfile? initialProfile,
    bool autoStartSensors = true,
  })  : _skinRepository = skinRepository,
        _profileRepository = profileRepository,
        _colorHistoryRepository = colorHistoryRepository,
        _sensorService = sensorService,
        _hapticService = hapticService {
    _activeSkin = initialSkin ?? _skinRepository.getDefaultSkin();
    _activeProfile = initialProfile ?? _profileRepository.getProfileForId(_activeSkin.defaultProfileId);
    if (autoStartSensors) {
      _bindSensors();
    }
  }

  void _bindSensors() {
    _tiltSub = _sensorService.tiltStream.listen((newTilt) {
      _tilt = newTilt;
      notifyListeners();
    });
    _flickSub = _sensorService.lidFlickStream.listen((flickOpen) {
      handleLidFlick(flickOpen);
    });
  }

  void toggleIgnition() {
    if (!_isLidOpen) setLidOpen(true);
    _hapticService.igniteFeedback();
    _resetTilt();
    _isIgnited = !_isIgnited;
    notifyListeners();
  }

  void setManualTilt(double x, double y) {
    if (!_isIgnited) return;
    _sensorService.setManualTilt(x, y);
  }

  void releaseManualTilt() {
    _sensorService.releaseManualOverride();
  }

  void handleLidFlick(bool flickOpen) {
    if (_activeSkin.bodyType != LighterBodyType.flipTop) return;
    if (flickOpen && !_isLidOpen) {
      setLidOpen(true);
      _hapticService.lightImpact();
    } else if (!flickOpen && _isLidOpen) {
      setLidOpen(false);
      _hapticService.heavyImpact();
      _resetTilt();
    }
  }

  void _resetTilt() {
    _sensorService.resetTilt();
    _tilt = Offset.zero;
  }

  void toggleZoom() {
    _zoom = _zoom == LighterZoom.full ? LighterZoom.closeUp : LighterZoom.full;
    _hapticService.lightClick();
    notifyListeners();
  }

  void setZoom(LighterZoom zoom) {
    if (_zoom == zoom) return;
    _zoom = zoom;
    notifyListeners();
  }

  void setLidOpen(bool open) {
    if (_activeSkin.bodyType != LighterBodyType.flipTop) return;
    if (_isLidOpen == open) return;
    _isLidOpen = open;
    if (!open && _isIgnited) {
      _isIgnited = false;
    }
    notifyListeners();
  }

  void selectSkin(LighterSkin skin) {
    final oldDefaultId = _activeSkin.defaultProfileId;
    _activeSkin = skin;
    _isLidOpen = true;
    if (_activeProfile.id == oldDefaultId) {
      _activeProfile = _profileRepository.getProfileForId(skin.defaultProfileId);
    }
    notifyListeners();
  }

  void selectProfile(FlameProfile profile) {
    _activeProfile = profile;
    notifyListeners();
  }

  Future<void> loadCustomColorPreferences() async {
    final saved = await _colorHistoryRepository.getSavedCustomColor();
    final recents = await _colorHistoryRepository.getRecentColors();
    if (saved != null) _customFlameColor = saved;
    _recentFlameColors = recents;
    notifyListeners();
  }

  Future<void> updateCustomColor(Color color) async {
    _customFlameColor = color;
    _activeProfile = FlameProfile.fromCustomColor(color);
    notifyListeners();
    await _colorHistoryRepository.saveColorSelection(color);
    _recentFlameColors = await _colorHistoryRepository.getRecentColors();
    notifyListeners();
  }

  @override
  void dispose() {
    _tiltSub?.cancel();
    _flickSub?.cancel();
    _sensorService.dispose();
    super.dispose();
  }
}
```

#### `ConcertScreen` ([`lib/ui/features/concert_stage/views/concert_screen.dart`](../../lib/ui/features/concert_stage/views/concert_screen.dart))
A lean View widget that:
- Connects an `AnimationController` to `viewModel.zoom`.
- Maps screen pan gestures to `viewModel.setManualTilt` and `viewModel.releaseManualTilt`.
- Renders `AmbientGlowWidget`, `FlameWidget`, and `LighterBodyWidget`.
- Contains zero sensor stream management or storage dependencies.

---

## 4. Dependency Injection & App Composition

In [`lib/main.dart`](../../lib/main.dart), register the singletons and repositories using `MultiProvider`:

```dart
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ConcertLighterApp());
}

class ConcertLighterApp extends StatelessWidget {
  const ConcertLighterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // 1. Services
        Provider<ColorStorageService>(
          create: (_) => SharedPreferencesColorStorageService(),
        ),
        Provider<SensorService>(
          create: (_) => SensorService(),
          dispose: (_, service) => service.dispose(),
        ),
        Provider<HapticService>(
          create: (_) => const HapticService(),
        ),

        // 2. Repositories
        Provider<LighterSkinRepository>(
          create: (_) => StaticLighterSkinRepository(),
        ),
        Provider<FlameProfileRepository>(
          create: (_) => StaticFlameProfileRepository(),
        ),
        ProxyProvider<ColorStorageService, ColorHistoryRepository>(
          update: (_, storage, __) => DefaultColorHistoryRepository(storageService: storage),
        ),

        // 3. ViewModels
        ChangeNotifierProxyProvider5<
          LighterSkinRepository,
          FlameProfileRepository,
          ColorHistoryRepository,
          SensorService,
          HapticService,
          ConcertStageViewModel
        >(
          create: (ctx) => ConcertStageViewModel(
            skinRepository: ctx.read<LighterSkinRepository>(),
            profileRepository: ctx.read<FlameProfileRepository>(),
            colorHistoryRepository: ctx.read<ColorHistoryRepository>(),
            sensorService: ctx.read<SensorService>(),
            hapticService: ctx.read<HapticService>(),
          )..loadCustomColorPreferences(),
          update: (_, skinRepo, profileRepo, colorRepo, sensors, haptics, vm) =>
              vm ?? ConcertStageViewModel(
                skinRepository: skinRepo,
                profileRepository: profileRepo,
                colorHistoryRepository: colorRepo,
                sensorService: sensors,
                hapticService: haptics,
              ),
        ),
      ],
      child: const MaterialApp(
        title: 'Concert Lighter',
        home: ConcertScreen(),
      ),
    );
  }
}
```

---

## 5. File Reorganization & Path Mapping

| Current Location | Target Location | Type / Role |
| :--- | :--- | :--- |
| `lib/services/color_history_service.dart` | `lib/data/services/color_storage_service.dart`<br>`lib/data/repositories/color_history_repository.dart` | Service (Storage) + Repository |
| `lib/services/sensor_service.dart` | `lib/data/services/sensor_service.dart` | Hardware Service |
| `lib/services/haptic_service.dart` | `lib/data/services/haptic_service.dart` | Feedback Service |
| `lib/models/lighter_skin.dart` | `lib/domain/models/lighter_skin.dart`<br>`lib/data/repositories/lighter_skin_repository.dart` | Domain Model + Repository |
| `lib/models/flame_profile.dart` | `lib/domain/models/flame_profile.dart`<br>`lib/data/repositories/flame_profile_repository.dart`<br>`lib/domain/use_cases/generate_custom_flame_profile.dart` | Domain Model + Repository + Use Case |
| `lib/models/lighter_state.dart` | `lib/ui/features/concert_stage/view_models/concert_stage_view_model.dart` | ViewModel (UI Layer) |
| `lib/screens/concert_screen.dart` | `lib/ui/features/concert_stage/views/concert_screen.dart` | Feature View |
| `lib/widgets/lighter_body_widget.dart` | `lib/ui/features/concert_stage/views/lighter_body_widget.dart` | Feature Widget |
| `lib/widgets/customizer_sheet.dart` | `lib/ui/features/customizer/views/customizer_sheet.dart` | Feature View |
| `lib/widgets/color_dial_widget.dart` | `lib/ui/features/customizer/views/color_dial_widget.dart` | Feature Widget |
| `lib/widgets/adaptive_color_dial_dialog.dart` | `lib/ui/features/customizer/views/adaptive_color_dial_dialog.dart` | Feature Widget |
| `lib/widgets/flame_painter.dart` | `lib/ui/core/flame_painter.dart` | Core Renderer |
| `lib/widgets/flame_widget.dart` | `lib/ui/core/flame_widget.dart` | Core Widget |
| `lib/widgets/ambient_glow_widget.dart` | `lib/ui/core/ambient_glow_widget.dart` | Core Widget |
| `lib/widgets/lighter_lighting_overlay.dart` | `lib/ui/core/lighter_lighting_overlay.dart` | Core Widget |

---

## 6. Step-by-Step Phased Execution Plan

To guarantee zero regression and ensure existing tests remain green throughout the refactor, the executing agent must follow this 5-phase migration sequence.

```mermaid
flowchart TD
    P1["Phase 1: Data & Domain Layer<br/>(Repositories, Storage Service, Pure Domain Entities)"] --> P2["Phase 2: ViewModel Extraction<br/>(ConcertStageViewModel with DI)"]
    P2 --> P3["Phase 3: View Thinning<br/>(Remove Sensors & Storage from Views)"]
    P3 --> P4["Phase 4: Folder Restructuring<br/>(Move files to lib/data, lib/domain, lib/ui)"]
    P4 --> P5["Phase 5: Verification & Gate Check<br/>(100% tests pass, 0 analyzer issues)"]
```

### Phase 1: Data & Domain Layer Foundation
- **Goal:** Create the repository abstractions and split `ColorHistoryService` without breaking existing consumers.
- **Tasks:**
  1. Create `lib/data/services/color_storage_service.dart` wrapping `SharedPreferences`.
  2. Create `lib/data/repositories/color_history_repository.dart` implementing the 3-element queue deduplication.
  3. Create `lib/data/repositories/lighter_skin_repository.dart` and `lib/data/repositories/flame_profile_repository.dart`.
  4. Write unit tests for `DefaultColorHistoryRepository` with mock storage.
  5. Retain a backward-compatible adapter in `lib/services/color_history_service.dart` redirecting to the repository.
- **Verification:** `flutter test test/color_history_service_test.dart`.

### Phase 2: Presentation ViewModels Extraction
- **Goal:** Introduce `ConcertStageViewModel` in `lib/ui/features/concert_stage/view_models/` with injected repositories and sensor services.
- **Tasks:**
  1. Implement `ConcertStageViewModel` extending `ChangeNotifier`.
  2. Implement state getters: `tilt`, `isIgnited`, `isLidOpen`, `zoom`, `activeSkin`, `activeProfile`, `recentFlameColors`.
  3. Relocate gesture math & tilt resetting into the ViewModel.
  4. Alias/subclass `LighterState` to `ConcertStageViewModel` (or inherit) so all existing widget tests continue compiling during transition.
  5. Add unit tests in `test/concert_stage_view_model_test.dart` verifying state mutations, sensor reactivity, and persistence triggers.
- **Verification:** `flutter test test/concert_stage_view_model_test.dart` and `flutter test test/lighter_state_custom_color_test.dart`.

### Phase 3: View Thinning & Presentation Refactoring
- **Goal:** Purge hardware subscriptions and business logic from `ConcertScreen` and `CustomizerSheet`.
- **Tasks:**
  1. Refactor `ConcertScreen` (`lib/screens/concert_screen.dart`):
     - Remove direct `SensorService()` instantiation and stream subscriptions.
     - Delegate tilt, flick, ignition, and zoom commands to `ConcertStageViewModel`.
     - Retain only UI animations (`AnimationController`, `CurvedAnimation`) and layout painting.
  2. Refactor `CustomizerSheet`:
     - Bind directly to `ConcertStageViewModel` methods (`selectSkin`, `selectProfile`, `updateCustomColor`).
  3. Verify all 72 existing widget tests pass unchanged.
- **Verification:** `flutter test`.

### Phase 4: Directory Restructuring & Import Relocation
- **Goal:** Migrate files into the official hybrid directory hierarchy (`lib/data/`, `lib/domain/`, `lib/ui/core/`, `lib/ui/features/`).
- **Tasks:**
  1. Create directories:
     - `lib/data/models/`, `lib/data/repositories/`, `lib/data/services/`
     - `lib/domain/models/`, `lib/domain/use_cases/`
     - `lib/ui/core/`, `lib/ui/features/concert_stage/views/`, `lib/ui/features/concert_stage/view_models/`, `lib/ui/features/customizer/views/`
  2. Move files to target destinations.
  3. Update all import paths across `lib/` and `test/`.
  4. Ensure barrel export files or aliases are provided if needed for clean API exposure.
- **Verification:** `flutter analyze && flutter test`.

### Phase 5: Verification & Quality Gate
- **Goal:** Guarantee complete architectural compliance and code hygiene.
- **Tasks:**
  1. Run `flutter analyze` — ensure **0 warnings and 0 errors**.
  2. Run `dart format --output=none --set-exit-if-changed lib/ test/` — ensure standard formatting.
  3. Run full test suite: `flutter test` — all existing + new tests passing.
- **Verification:** 100% green pipeline.

---

## 7. Testing Strategy & Regression Matrix

| Test Suite | Targeted Layer | Test Double / Mocking |
| :--- | :--- | :--- |
| `test/data/color_history_repository_test.dart` | Data / Repository | Mock `ColorStorageService` |
| `test/data/skin_repository_test.dart` | Data / Repository | In-memory skin fixtures |
| `test/domain/flame_profile_custom_test.dart` | Domain / Model & Use Case | Pure Dart HSV assertion |
| `test/ui/concert_stage_view_model_test.dart` | Presentation / ViewModel | Fake `SensorService`, Mock Repositories |
| `test/ui/concert_screen_test.dart` | Presentation / View | `ChangeNotifierProvider<ConcertStageViewModel>` |
| `test/ui/customizer_test.dart` | Presentation / View | Mock ViewModel or in-memory ViewModel |

---

## 8. Acceptance Criteria

An executing agent will consider this architecture proposal fully implemented when:
1. `ConcertScreen` contains no direct calls to `SensorService()`, no sensor stream subscriptions, and no direct `SharedPreferences` access.
2. `ConcertStageViewModel` handles all state, sensor streams, and repository operations with zero UI layout code.
3. Repositories (`LighterSkinRepository`, `FlameProfileRepository`, `ColorHistoryRepository`) isolate domain models from raw storage and hardcoded lists.
4. The directory tree conforms strictly to the `data/`, `domain/`, and `ui/core|features` hybrid structure.
5. All test files pass (`flutter test`), static analysis has 0 issues (`flutter analyze`), and code passes `dart format`.
