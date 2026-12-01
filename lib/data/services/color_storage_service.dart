// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:shared_preferences/shared_preferences.dart';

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
