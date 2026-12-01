// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/l10n_extensions.dart';
import 'color_dial_widget.dart';

/// Displays a platform-adaptive dialog allowing the user to select a flame color
/// using an interactive color dial.
///
/// Returns the selected [Color] if the user confirmed ("Done"), or `null` if cancelled.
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
        final l10n = dialogContext.l10n;
        return CupertinoAlertDialog(
          title: Text(l10n.customFlameColorDialogTitle),
          content: Padding(
            padding: const EdgeInsets.only(top: 12.0),
            child: Material(
              type: MaterialType.transparency,
              child: ColorDialWidget(
                initialColor: currentColor,
                recentColors: recentColors,
                onColorChanged: (c) => selectedColor = c,
              ),
            ),
          ),
          actions: [
            CupertinoDialogAction(
              child: Text(l10n.actionCancel),
              onPressed: () => Navigator.of(dialogContext).pop(null),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              child: Text(l10n.actionDone),
              onPressed: () => Navigator.of(dialogContext).pop(selectedColor),
            ),
          ],
        );
      },
    );
  }

  return showDialog<Color>(
    context: context,
    builder: (BuildContext dialogContext) {
      final l10n = dialogContext.l10n;
      return AlertDialog(
        backgroundColor: const Color(0xFF262626),
        title: Text(
          l10n.customFlameColorDialogTitle,
          style: const TextStyle(color: Colors.white, fontSize: 18),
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
            child: Text(
              l10n.actionCancel,
              style: const TextStyle(color: Colors.white70),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(null),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE040FB),
            ),
            child: Text(l10n.actionDone),
            onPressed: () => Navigator.of(dialogContext).pop(selectedColor),
          ),
        ],
      );
    },
  );
}
