// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';

enum LighterBodyType { classic, flipTop, utility, candle }

class LighterSkin {
  final String id;
  final String name;
  final String description;
  final LighterBodyType bodyType;
  final Color primaryColor;
  final Color secondaryColor;
  final Offset wickAnchorRatio; // (x, y) relative to bounds (0.0 to 1.0)
  final String? imageAssetPath;
  final String? lidImageAssetPath;
  final double
      flameBaseWidth; // Base width scaling (1.0 for narrow Classic nozzle, 2.2 for broad Flip-Top chimney)
  final double bodyAspectRatio; // Natural width / height ratio of lighter body
  final String defaultProfileId;

  const LighterSkin({
    required this.id,
    required this.name,
    required this.description,
    required this.bodyType,
    required this.primaryColor,
    required this.secondaryColor,
    required this.wickAnchorRatio,
    this.imageAssetPath,
    this.lidImageAssetPath,
    this.flameBaseWidth = 1.0,
    this.bodyAspectRatio = 0.558,
    this.defaultProfileId = 'flame_classic_orange',
  });

  /// Legacy static default skins for backward compatibility.
  static const List<LighterSkin> defaultSkins = [
    LighterSkin(
      id: 'skin_classic',
      name: 'Classic',
      description:
          'Ultra-realistic molded semi-gloss resin with chrome steel hood',
      bodyType: LighterBodyType.classic,
      primaryColor: Color(0xFFD32F2F),
      secondaryColor: Color(0xFFCFD8DC),
      wickAnchorRatio: Offset(0.455, 0.125),
      imageAssetPath: 'assets/images/lighter_classic.png',
      flameBaseWidth: 1.0,
      bodyAspectRatio: 768.0 / 1376.0,
      defaultProfileId: 'flame_classic_orange',
    ),
    LighterSkin(
      id: 'skin_flip_top',
      name: 'Flip-Top',
      description:
          'Photorealistic brushed stainless steel with open lid and perforated chimney',
      bodyType: LighterBodyType.flipTop,
      primaryColor: Color(0xFFB0BEC5),
      secondaryColor: Color(0xFF78909C),
      wickAnchorRatio: Offset(0.664, 0.324),
      imageAssetPath: 'assets/images/lighter_flip_top_body.png',
      lidImageAssetPath: 'assets/images/lighter_flip_top_lid.png',
      flameBaseWidth: 2.2,
      bodyAspectRatio: 1.0,
      defaultProfileId: 'flame_naphtha',
    ),
    LighterSkin(
      id: 'skin_wand',
      name: 'Utility Wand',
      description:
          'Long-reach utility lighter with extended steel neck and spark trigger',
      bodyType: LighterBodyType.utility,
      primaryColor: Color(0xFF37474F),
      secondaryColor: Color(0xFFCFD8DC),
      wickAnchorRatio: Offset(0.50, 0.08),
      imageAssetPath: 'assets/images/lighter_wand.png',
      flameBaseWidth: 0.9,
      bodyAspectRatio: 0.38,
      defaultProfileId: 'flame_classic_orange',
    ),
    LighterSkin(
      id: 'skin_candle',
      name: 'Wax Candle',
      description:
          'Photorealistic classic ivory paraffin wax candle with melted pool',
      bodyType: LighterBodyType.candle,
      primaryColor: Color(0xFFD7B889),
      secondaryColor: Color(0xFFF3EAD8),
      wickAnchorRatio: Offset(0.5132, 0.0693),
      imageAssetPath: 'assets/images/lighter_candle.png',
      flameBaseWidth: 0.95,
      bodyAspectRatio: 768.0 / 1376.0,
      defaultProfileId: 'flame_naphtha',
    ),
  ];
}
