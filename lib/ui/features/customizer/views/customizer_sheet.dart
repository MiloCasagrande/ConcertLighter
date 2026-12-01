// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'adaptive_color_dial_dialog.dart';
import '../../../../domain/models/flame_profile.dart';
import '../../../../domain/models/lighter_skin.dart';
import '../../../../domain/models/lighter_zoom.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../concert_stage/view_models/concert_stage_view_model.dart';

class CustomizerSheet extends StatefulWidget {
  const CustomizerSheet({super.key});

  @override
  State<CustomizerSheet> createState() => _CustomizerSheetState();
}

class _CustomizerSheetState extends State<CustomizerSheet> {
  final ScrollController _skinScrollController = ScrollController();
  final ScrollController _profileScrollController = ScrollController();
  final GlobalKey _selectedProfileKey = GlobalKey();
  final GlobalKey _selectedSkinKey = GlobalKey();
  bool _isOpeningDialog = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _scrollToSelected(animate: false));
  }

  void _scrollToSelected({bool animate = true}) {
    if (!mounted) return;

    if (_selectedProfileKey.currentContext != null) {
      Scrollable.ensureVisible(
        _selectedProfileKey.currentContext!,
        alignment: 0.5,
        duration: animate ? const Duration(milliseconds: 250) : Duration.zero,
        curve: Curves.easeInOut,
      );
    }

    if (_selectedSkinKey.currentContext != null) {
      Scrollable.ensureVisible(
        _selectedSkinKey.currentContext!,
        alignment: 0.5,
        duration: animate ? const Duration(milliseconds: 250) : Duration.zero,
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _openColorDialDialog(
      BuildContext context, ConcertStageViewModel vm) async {
    if (_isOpeningDialog) return;
    _isOpeningDialog = true;
    try {
      final newColor = await showAdaptiveColorDialDialog(
        context: context,
        currentColor: vm.customFlameColor,
        recentColors: vm.recentFlameColors,
      );
      if (newColor != null) {
        await vm.updateCustomColor(newColor);
      }
    } finally {
      _isOpeningDialog = false;
    }
  }

  @override
  void dispose() {
    _skinScrollController.dispose();
    _profileScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ponytail: exclude sensor tilt and flicker intensity from customizer sheet rebuilds
    return Selector<ConcertStageViewModel, _CustomizerState>(
      selector: (_, m) => _CustomizerState(
        zoom: m.zoom,
        activeSkin: m.activeSkin,
        allSkins: m.allSkins,
        activeProfile: m.activeProfile,
        allProfiles: m.allProfiles,
        isCustomProfileActive: m.isCustomProfileActive,
        customFlameColor: m.customFlameColor,
        isCameraBackgroundEnabled: m.isCameraBackgroundEnabled,
        isSoundEnabled: m.isSoundEnabled,
        isMicBlowoutEnabled: m.isMicBlowoutEnabled,
      ),
      builder: (context, state, _) {
        final vm = context.read<ConcertStageViewModel>();
        final l10n = context.l10n;

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              color: const Color(0xCC1E1E1E),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white30,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Text(
                    l10n.customizerSectionView,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      ChoiceChip(
                        label: Text(l10n.zoomFull),
                        selected: state.zoom == LighterZoom.full,
                        selectedColor: Colors.white24,
                        labelStyle: TextStyle(
                          color: state.zoom == LighterZoom.full
                              ? Colors.white
                              : Colors.white70,
                          fontWeight: state.zoom == LighterZoom.full
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                        backgroundColor: Colors.white10,
                        onSelected: (_) {
                          if (state.zoom != LighterZoom.full) {
                            vm.setZoom(LighterZoom.full);
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(l10n.zoomCloseUp),
                        selected: state.zoom == LighterZoom.closeUp,
                        selectedColor: Colors.white24,
                        labelStyle: TextStyle(
                          color: state.zoom == LighterZoom.closeUp
                              ? Colors.white
                              : Colors.white70,
                          fontWeight: state.zoom == LighterZoom.closeUp
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                        backgroundColor: Colors.white10,
                        onSelected: (_) {
                          if (state.zoom != LighterZoom.closeUp) {
                            vm.setZoom(LighterZoom.closeUp);
                          }
                        },
                      ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                l10n.customizerSectionLighterType,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 48,
                child: SingleChildScrollView(
                  controller: _skinScrollController,
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (int i = 0; i < state.allSkins.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Builder(
                          builder: (context) {
                            final skin = state.allSkins[i];
                            final isSelected = skin.id == state.activeSkin.id;
                            return ChoiceChip(
                              key: isSelected ? _selectedSkinKey : null,
                              label: Text(l10n.localizedSkinName(skin)),
                              selected: isSelected,
                              selectedColor:
                                  skin.primaryColor.withValues(alpha: 0.8),
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.white : Colors.white70,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              backgroundColor: Colors.white10,
                              onSelected: (_) {
                                vm.selectSkin(skin);
                                WidgetsBinding.instance.addPostFrameCallback(
                                    (_) => _scrollToSelected(animate: true));
                              },
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.customizerSectionFuel,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 52,
                child: SingleChildScrollView(
                  controller: _profileScrollController,
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (int i = 0; i < state.allProfiles.length; i++) ...[
                        if (i > 0) const SizedBox(width: 10),
                        Builder(
                          builder: (context) {
                            final profile = state.allProfiles[i];
                            final isSelected =
                                profile.id == state.activeProfile.id;
                            return InkWell(
                              key: isSelected ? _selectedProfileKey : null,
                              borderRadius: BorderRadius.circular(26),
                              onTap: () {
                                vm.selectProfile(profile);
                                WidgetsBinding.instance.addPostFrameCallback(
                                    (_) => _scrollToSelected(animate: true));
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? profile.mainBodyColor
                                          .withValues(alpha: 0.25)
                                      : Colors.white10,
                                  borderRadius: BorderRadius.circular(26),
                                  border: Border.all(
                                    color: isSelected
                                        ? profile.mainBodyColor
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                        radius: 8,
                                        backgroundColor: profile.mainBodyColor),
                                    const SizedBox(width: 8),
                                    Text(
                                      l10n.localizedProfileName(profile),
                                      style: TextStyle(
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.white70,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                      const SizedBox(width: 10),
                      Builder(
                        builder: (context) {
                          final isCustomSelected = state.isCustomProfileActive;
                          return InkWell(
                            key: const Key('custom_fuel_chip'),
                            borderRadius: BorderRadius.circular(26),
                            onTap: () {
                              if (!isCustomSelected) {
                                vm.selectCustomProfile();
                                WidgetsBinding.instance.addPostFrameCallback(
                                    (_) => _scrollToSelected(animate: true));
                              } else {
                                _openColorDialDialog(context, vm);
                              }
                            },
                            child: Container(
                              key: isCustomSelected ? _selectedProfileKey : null,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: isCustomSelected
                                    ? state.customFlameColor
                                        .withValues(alpha: 0.25)
                                    : Colors.white10,
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(
                                  color: isCustomSelected
                                      ? state.customFlameColor
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                      radius: 8,
                                      backgroundColor: state.customFlameColor),
                                  const SizedBox(width: 8),
                                  Text(
                                    l10n.customFuelLabel,
                                    style: TextStyle(
                                      color: isCustomSelected
                                          ? Colors.white
                                          : Colors.white70,
                                      fontWeight: isCustomSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                  if (isCustomSelected) ...[
                                    const SizedBox(width: 6),
                                    Tooltip(
                                      message: l10n.tooltipEditCustomFlameColor,
                                      child: Semantics(
                                        button: true,
                                        label: l10n.tooltipEditCustomFlameColor,
                                        child: GestureDetector(
                                          key: const Key(
                                              'custom_fuel_edit_button'),
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () {
                                            _openColorDialDialog(context, vm);
                                          },
                                          child: const Padding(
                                            padding: EdgeInsets.all(6),
                                            child: Icon(
                                              Icons.edit,
                                              size: 14,
                                              color: Colors.white70,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.customizerSectionFlameIntensity,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Selector<ConcertStageViewModel, double>(
                selector: (_, m) => m.flickerIntensity,
                builder: (context, intensity, _) => Slider(
                  key: const Key('flame_intensity_slider'),
                  min: 0.5,
                  max: 1.4,
                  value: intensity.clamp(0.5, 1.4),
                  activeColor: Colors.amber,
                  inactiveColor: Colors.white24,
                  onChanged: vm.setFlickerIntensity,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.customizerSectionStage,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  key: const Key('camera_background_switch'),
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(
                    state.isCameraBackgroundEnabled
                        ? Icons.videocam
                        : Icons.videocam_off_outlined,
                    color: state.isCameraBackgroundEnabled
                        ? Colors.white
                        : Colors.white60,
                  ),
                  title: Text(
                    l10n.switchCameraBackgroundTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    l10n.switchCameraBackgroundSubtitle,
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                  value: state.isCameraBackgroundEnabled,
                  onChanged: (_) => vm.toggleCameraBackground(),
                ),
              ),
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  key: const Key('sound_effects_switch'),
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(
                    state.isSoundEnabled
                        ? Icons.volume_up
                        : Icons.volume_off_outlined,
                    color: state.isSoundEnabled
                        ? Colors.white
                        : Colors.white60,
                  ),
                  title: Text(
                    l10n.switchSoundEffectsTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    l10n.switchSoundEffectsSubtitle,
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                  value: state.isSoundEnabled,
                  onChanged: (_) => vm.toggleSound(),
                ),
              ),
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  key: const Key('mic_blowout_switch'),
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(
                    state.isMicBlowoutEnabled
                        ? Icons.air
                        : Icons.air_outlined,
                    color: state.isMicBlowoutEnabled
                        ? Colors.white
                        : Colors.white60,
                  ),
                  title: Text(
                    l10n.switchBlowToExtinguishTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    l10n.switchBlowToExtinguishSubtitle,
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                  value: state.isMicBlowoutEnabled,
                  onChanged: (val) async {
                    final granted = await vm.toggleMicBlowout(val);
                    if (val && !granted && context.mounted) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            key: const Key('mic_permission_snackbar'),
                            content: Text(l10n.micPermissionRequiredMessage),
                            action: SnackBarAction(
                              label: l10n.actionSettings,
                              onPressed: vm.openCameraSettings,
                            ),
                          ),
                        );
                    }
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
      ),
    );
      },
    );
  }
}

@immutable
class _CustomizerState {
  final LighterZoom zoom;
  final LighterSkin activeSkin;
  final List<LighterSkin> allSkins;
  final FlameProfile activeProfile;
  final List<FlameProfile> allProfiles;
  final bool isCustomProfileActive;
  final Color customFlameColor;
  final bool isCameraBackgroundEnabled;
  final bool isSoundEnabled;
  final bool isMicBlowoutEnabled;

  const _CustomizerState({
    required this.zoom,
    required this.activeSkin,
    required this.allSkins,
    required this.activeProfile,
    required this.allProfiles,
    required this.isCustomProfileActive,
    required this.customFlameColor,
    required this.isCameraBackgroundEnabled,
    required this.isSoundEnabled,
    required this.isMicBlowoutEnabled,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _CustomizerState &&
          zoom == other.zoom &&
          activeSkin.id == other.activeSkin.id &&
          activeProfile.id == other.activeProfile.id &&
          isCustomProfileActive == other.isCustomProfileActive &&
          customFlameColor == other.customFlameColor &&
          isCameraBackgroundEnabled == other.isCameraBackgroundEnabled &&
          isSoundEnabled == other.isSoundEnabled &&
          isMicBlowoutEnabled == other.isMicBlowoutEnabled;

  @override
  int get hashCode => Object.hash(
        zoom,
        activeSkin.id,
        activeProfile.id,
        isCustomProfileActive,
        customFlameColor,
        isCameraBackgroundEnabled,
        isSoundEnabled,
        isMicBlowoutEnabled,
      );
}
