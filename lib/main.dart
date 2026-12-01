// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'data/repositories/color_history_repository.dart';
import 'data/repositories/flame_profile_repository.dart';
import 'data/repositories/lighter_skin_repository.dart';
import 'data/repositories/stage_preferences_repository.dart';
import 'data/services/audio_service.dart';
import 'data/services/breath_detection_service.dart';
import 'data/services/camera_service.dart';
import 'data/services/color_storage_service.dart';
import 'data/services/haptic_service.dart';
import 'data/services/sensor_service.dart';
import 'data/services/wakelock_service.dart';
import 'domain/models/flame_profile.dart';
import 'domain/models/lighter_skin.dart';
import 'l10n/app_localizations.dart';
import 'l10n/l10n_extensions.dart';
import 'ui/features/concert_stage/view_models/concert_stage_view_model.dart';
import 'ui/features/concert_stage/views/concert_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const ConcertLighterApp());
}

class ConcertLighterApp extends StatelessWidget {
  final ConcertStageViewModel? concertStageViewModel;

  const ConcertLighterApp({
    super.key,
    this.concertStageViewModel,
  });

  @override
  Widget build(BuildContext context) {
    if (concertStageViewModel != null) {
      return ChangeNotifierProvider<ConcertStageViewModel>.value(
        value: concertStageViewModel!,
        child: MaterialApp(
          onGenerateTitle: (context) => context.l10n.appTitle,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: Brightness.dark,
            useMaterial3: true,
            fontFamily: 'sans-serif',
          ),
          home: const ConcertScreen(),
        ),
      );
    }

    LighterSkin? initialSkin;
    FlameProfile? initialProfile;

    try {
      final query = Uri.base.queryParameters;
      final skinParam = query['skin']?.toLowerCase();
      if (skinParam != null) {
        initialSkin =
            const StaticLighterSkinRepository().findSkinByIdOrName(skinParam);
      }
      final profileParam = query['profile']?.toLowerCase();
      if (profileParam != null) {
        initialProfile = const StaticFlameProfileRepository()
            .findProfileByIdOrName(profileParam);
      }
    } catch (_) {}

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
        Provider<CameraService>(
          create: (_) => FlutterCameraService(),
          dispose: (_, service) => service.dispose(),
        ),
        Provider<AudioService>(
          create: (_) => FlutterAudioService(),
          dispose: (_, service) => service.dispose(),
        ),
        Provider<BreathDetectionService>(
          create: (_) => FlutterBreathDetectionService(),
          dispose: (_, service) => service.dispose(),
        ),
        Provider<WakelockService>(
          create: (_) => FlutterWakelockService(),
        ),

        // 2. Repositories
        Provider<LighterSkinRepository>(
          create: (_) => const StaticLighterSkinRepository(),
        ),
        Provider<FlameProfileRepository>(
          create: (_) => const StaticFlameProfileRepository(),
        ),
        ProxyProvider<ColorStorageService, ColorHistoryRepository>(
          update: (_, storage, __) =>
              DefaultColorHistoryRepository(storageService: storage),
        ),
        Provider<StagePreferencesRepository>(
          create: (_) => DefaultStagePreferencesRepository(),
        ),

        // 3. ViewModels (ponytail: clean single-instantiation ViewModel creation)
        ChangeNotifierProvider<ConcertStageViewModel>(
          create: (ctx) => ConcertStageViewModel(
            skinRepository: ctx.read<LighterSkinRepository>(),
            profileRepository: ctx.read<FlameProfileRepository>(),
            colorHistoryRepository: ctx.read<ColorHistoryRepository>(),
            preferencesRepository: ctx.read<StagePreferencesRepository>(),
            sensorService: ctx.read<SensorService>(),
            hapticService: ctx.read<HapticService>(),
            cameraService: ctx.read<CameraService>(),
            audioService: ctx.read<AudioService>(),
            breathService: ctx.read<BreathDetectionService>(),
            wakelockService: ctx.read<WakelockService>(),
            initialSkin: initialSkin,
            initialProfile: initialProfile,
          )..loadPreferences(),
        ),
      ],
      child: MaterialApp(
        onGenerateTitle: (context) => context.l10n.appTitle,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          useMaterial3: true,
          fontFamily: 'sans-serif',
        ),
        home: const ConcertScreen(),
      ),
    );
  }
}
