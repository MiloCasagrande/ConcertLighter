// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'ConcertLighter';

  @override
  String get tooltipToggleFlame => 'Toggle Flame';

  @override
  String get tooltipToggleCamera => 'Toggle Camera Background';

  @override
  String get tooltipToggleMic => 'Toggle Microphone Blowout';

  @override
  String get tooltipToggleSound => 'Toggle Sound Effects';

  @override
  String get tooltipCustomizeLighter => 'Customize Lighter';

  @override
  String get stageTipIgnited => 'Tilt device or drag screen to sway flame';

  @override
  String get stageTipExtinguished => 'Tap spark wheel to ignite';

  @override
  String get stageTipExtinguishedCandle => 'Tap candle to light';

  @override
  String get micPermissionRequiredMessage =>
      'Microphone permission is required for Blow to Extinguish.';

  @override
  String get actionSettings => 'Settings';

  @override
  String get cameraPermissionTitle => 'Camera Access Required';

  @override
  String get cameraPermissionMessage =>
      'Camera access is required to use the stage pass-through background. Please enable camera permissions in your device settings.';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionDone => 'Done';

  @override
  String get actionOpenSettings => 'Open Settings';

  @override
  String get customizerSectionView => 'View';

  @override
  String get zoomFull => 'Full';

  @override
  String get zoomCloseUp => 'Close-Up';

  @override
  String get customizerSectionLighterType => 'Lighter Type';

  @override
  String get customizerSectionFuel => 'Fuel';

  @override
  String get customizerSectionFlameIntensity => 'Flame Intensity';

  @override
  String get customizerSectionStage => 'Stage';

  @override
  String get customFuelLabel => 'Custom';

  @override
  String get tooltipEditCustomFlameColor => 'Edit custom flame color';

  @override
  String get switchCameraBackgroundTitle => 'Camera Background';

  @override
  String get switchCameraBackgroundSubtitle =>
      'Show live venue background behind lighter';

  @override
  String get switchSoundEffectsTitle => 'Sound Effects';

  @override
  String get switchSoundEffectsSubtitle =>
      'Realistic lighter flint strikes, clinks, and flame audio';

  @override
  String get switchBlowToExtinguishTitle => 'Blow to Extinguish';

  @override
  String get switchBlowToExtinguishSubtitle =>
      'Puff air into the mic to extinguish flame. Real-time in-memory only.';

  @override
  String get customFlameColorDialogTitle => 'Custom Flame Color';

  @override
  String get colorDialRecentLabel => 'Recent';

  @override
  String get colorDialRecentColorTooltip => 'Recent color';

  @override
  String colorDialRecentColorSemantic(String hexColor) {
    return 'Recent color #$hexColor';
  }

  @override
  String get skinNameClassic => 'Classic';

  @override
  String get skinNameFlipTop => 'Flip-Top';

  @override
  String get skinNameUtilityWand => 'Utility Wand';

  @override
  String get skinNameCandle => 'Wax Candle';

  @override
  String get fuelNameButane => 'Butane';

  @override
  String get fuelNameNaphtha => 'Naphtha';

  @override
  String get fuelNameBoricAcid => 'Boric Acid';

  @override
  String get fuelNameStrontium => 'Strontium';

  @override
  String get fuelNameCopper => 'Copper';

  @override
  String get fuelNamePotassium => 'Potassium';

  @override
  String get fuelNameMagnesium => 'Magnesium';

  @override
  String get fuelNameSodium => 'Sodium';
}
