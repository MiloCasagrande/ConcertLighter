// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../l10n/l10n_extensions.dart';
import '../view_models/concert_stage_view_model.dart';

/// Modal dialog presented when camera permissions have been denied or permanently
/// denied, providing guidance and direct navigation to device app settings.
class CameraPermissionDialog extends StatelessWidget {
  /// Optional callback invoked when the user taps "Open Settings".
  ///
  /// If null, the dialog invokes [ConcertStageViewModel.openCameraSettings].
  final Future<void> Function()? onOpenSettings;

  /// Optional callback invoked when the user cancels or dismisses the dialog.
  final VoidCallback? onCancel;

  /// Creates a [CameraPermissionDialog].
  const CameraPermissionDialog({
    super.key,
    this.onOpenSettings,
    this.onCancel,
  });

  /// Convenience helper to display [CameraPermissionDialog] in a modal route.
  static Future<bool?> show(
    BuildContext context, {
    Future<void> Function()? onOpenSettings,
    VoidCallback? onCancel,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => CameraPermissionDialog(
        onOpenSettings: onOpenSettings,
        onCancel: onCancel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.cameraPermissionTitle),
      content: Text(l10n.cameraPermissionMessage),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop(false);
            onCancel?.call();
          },
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: () async {
            Navigator.of(context).pop(true);
            if (onOpenSettings != null) {
              await onOpenSettings!();
            } else {
              try {
                final vm =
                    Provider.of<ConcertStageViewModel>(context, listen: false);
                await vm.openCameraSettings();
              } catch (_) {
                // Fall back gracefully if ViewModel is not present in context.
              }
            }
          },
          child: Text(l10n.actionOpenSettings),
        ),
      ],
    );
  }
}
