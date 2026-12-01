// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:material_ui/material_ui.dart';
import '../services/color_storage_service.dart';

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
