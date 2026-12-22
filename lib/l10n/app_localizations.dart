import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// Application title
  ///
  /// In en, this message translates to:
  /// **'ConcertLighter'**
  String get appTitle;

  /// Tooltip for the top-bar button that ignites or extinguishes the flame
  ///
  /// In en, this message translates to:
  /// **'Toggle Flame'**
  String get tooltipToggleFlame;

  /// Tooltip for the top-bar button that toggles the live camera background
  ///
  /// In en, this message translates to:
  /// **'Toggle Camera Background'**
  String get tooltipToggleCamera;

  /// Tooltip for the top-bar button that toggles blow-to-extinguish microphone detection
  ///
  /// In en, this message translates to:
  /// **'Toggle Microphone Blowout'**
  String get tooltipToggleMic;

  /// Tooltip for the top-bar button that mutes or unmutes sound effects
  ///
  /// In en, this message translates to:
  /// **'Toggle Sound Effects'**
  String get tooltipToggleSound;

  /// Tooltip for the top-bar button that opens the customizer bottom sheet
  ///
  /// In en, this message translates to:
  /// **'Customize Lighter'**
  String get tooltipCustomizeLighter;

  /// Bottom hint shown while the lighter flame is lit
  ///
  /// In en, this message translates to:
  /// **'Tilt device or drag screen to sway flame'**
  String get stageTipIgnited;

  /// Bottom hint shown while the lighter flame is extinguished
  ///
  /// In en, this message translates to:
  /// **'Tap spark wheel to ignite'**
  String get stageTipExtinguished;

  /// Bottom hint shown while the wax candle flame is extinguished
  ///
  /// In en, this message translates to:
  /// **'Tap candle to light'**
  String get stageTipExtinguishedCandle;

  /// Snackbar message shown when microphone permission is denied
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is required for Blow to Extinguish.'**
  String get micPermissionRequiredMessage;

  /// Short action label to open device settings from a snackbar
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get actionSettings;

  /// Title of the modal dialog shown when camera permission is denied
  ///
  /// In en, this message translates to:
  /// **'Camera Access Required'**
  String get cameraPermissionTitle;

  /// Body text of the modal dialog shown when camera permission is denied
  ///
  /// In en, this message translates to:
  /// **'Camera access is required to use the stage pass-through background. Please enable camera permissions in your device settings.'**
  String get cameraPermissionMessage;

  /// Generic cancel button label
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// Generic confirm/done button label
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get actionDone;

  /// Button label to open device app settings
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get actionOpenSettings;

  /// Section heading for zoom/view controls in the customizer sheet
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get customizerSectionView;

  /// Chip label for full lighter view
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get zoomFull;

  /// Chip label for close-up flame view
  ///
  /// In en, this message translates to:
  /// **'Close-Up'**
  String get zoomCloseUp;

  /// Section heading for lighter skin selection in the customizer sheet
  ///
  /// In en, this message translates to:
  /// **'Lighter Type'**
  String get customizerSectionLighterType;

  /// Section heading for flame color / fuel profile selection in the customizer sheet
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get customizerSectionFuel;

  /// Section heading for the flame intensity slider in the customizer sheet
  ///
  /// In en, this message translates to:
  /// **'Flame Intensity'**
  String get customizerSectionFlameIntensity;

  /// Section heading for stage environment toggles in the customizer sheet
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get customizerSectionStage;

  /// Chip label for the user-selected custom flame color
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customFuelLabel;

  /// Tooltip and semantics label for the edit icon on the custom fuel chip
  ///
  /// In en, this message translates to:
  /// **'Edit custom flame color'**
  String get tooltipEditCustomFlameColor;

  /// Title of the camera pass-through toggle in the customizer sheet
  ///
  /// In en, this message translates to:
  /// **'Camera Background'**
  String get switchCameraBackgroundTitle;

  /// Subtitle of the camera pass-through toggle in the customizer sheet
  ///
  /// In en, this message translates to:
  /// **'Show live venue background behind lighter'**
  String get switchCameraBackgroundSubtitle;

  /// Title of the sound effects toggle in the customizer sheet
  ///
  /// In en, this message translates to:
  /// **'Sound Effects'**
  String get switchSoundEffectsTitle;

  /// Subtitle of the sound effects toggle in the customizer sheet
  ///
  /// In en, this message translates to:
  /// **'Realistic lighter flint strikes, clinks, and flame audio'**
  String get switchSoundEffectsSubtitle;

  /// Title of the microphone breath blowout toggle in the customizer sheet
  ///
  /// In en, this message translates to:
  /// **'Blow to Extinguish'**
  String get switchBlowToExtinguishTitle;

  /// Subtitle of the microphone breath blowout toggle in the customizer sheet
  ///
  /// In en, this message translates to:
  /// **'Puff air into the mic to extinguish flame. Real-time in-memory only.'**
  String get switchBlowToExtinguishSubtitle;

  /// Title of the custom flame color picker dialog
  ///
  /// In en, this message translates to:
  /// **'Custom Flame Color'**
  String get customFlameColorDialogTitle;

  /// Label above recent color swatches in the color dial
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get colorDialRecentLabel;

  /// Tooltip for a recent color swatch in the color dial
  ///
  /// In en, this message translates to:
  /// **'Recent color'**
  String get colorDialRecentColorTooltip;

  /// Accessibility label for a recent color swatch
  ///
  /// In en, this message translates to:
  /// **'Recent color #{hexColor}'**
  String colorDialRecentColorSemantic(String hexColor);

  /// Display name for the Classic lighter skin
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get skinNameClassic;

  /// Display name for the Brushed Flip-Top lighter skin
  ///
  /// In en, this message translates to:
  /// **'Flip-Top'**
  String get skinNameFlipTop;

  /// Display name for the Utility Wand lighter skin
  ///
  /// In en, this message translates to:
  /// **'Utility Wand'**
  String get skinNameUtilityWand;

  /// Display name for the Wax Candle skin
  ///
  /// In en, this message translates to:
  /// **'Wax Candle'**
  String get skinNameCandle;

  /// Display name for the Butane flame profile
  ///
  /// In en, this message translates to:
  /// **'Butane'**
  String get fuelNameButane;

  /// Display name for the Naphtha flame profile
  ///
  /// In en, this message translates to:
  /// **'Naphtha'**
  String get fuelNameNaphtha;

  /// Display name for the Boric Acid (green) flame profile
  ///
  /// In en, this message translates to:
  /// **'Boric Acid'**
  String get fuelNameBoricAcid;

  /// Display name for the Strontium (red) flame profile
  ///
  /// In en, this message translates to:
  /// **'Strontium'**
  String get fuelNameStrontium;

  /// Display name for the Copper (blue) flame profile
  ///
  /// In en, this message translates to:
  /// **'Copper'**
  String get fuelNameCopper;

  /// Display name for the Potassium (purple) flame profile
  ///
  /// In en, this message translates to:
  /// **'Potassium'**
  String get fuelNamePotassium;

  /// Display name for the Magnesium (white) flame profile
  ///
  /// In en, this message translates to:
  /// **'Magnesium'**
  String get fuelNameMagnesium;

  /// Display name for the Sodium (amber) flame profile
  ///
  /// In en, this message translates to:
  /// **'Sodium'**
  String get fuelNameSodium;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
