// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/services.dart';

class HapticService {
  const HapticService();

  void igniteFeedback() {
    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}
  }

  void lightImpact() {
    lightClick();
  }

  void heavyImpact() {
    try {
      HapticFeedback.heavyImpact();
    } catch (_) {}
  }

  void lightClick() {
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
  }
}
