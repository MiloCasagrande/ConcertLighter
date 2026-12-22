// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:concert_lighter/data/services/audio_service.dart';
import 'package:concert_lighter/domain/models/lighter_skin.dart';

/// In-memory fake implementation of [AudioService] for unit testing.
class FakeAudioService implements AudioService {
  @override
  bool isMuted = false;

  bool isDisposed = false;
  int disposeCallCount = 0;

  final List<String> playedSounds = [];
  final List<String> totalInvocations = [];

  int classicIgniteCount = 0;
  int flipTopIgniteCount = 0;
  int flipTopOpenCount = 0;
  int flipTopCloseCount = 0;
  int piezoClickCount = 0;
  int candleIgniteCount = 0;
  int flameExtinguishCount = 0;

  @override
  Future<void> playClassicIgnite() async {
    totalInvocations.add('classic_ignite');
    if (isMuted) return;
    classicIgniteCount++;
    playedSounds.add('classic_ignite');
  }

  @override
  Future<void> playFlipTopIgnite() async {
    totalInvocations.add('flip_top_ignite');
    if (isMuted) return;
    flipTopIgniteCount++;
    playedSounds.add('flip_top_ignite');
  }

  @override
  Future<void> playIgniteForBodyType(LighterBodyType bodyType) {
    switch (bodyType) {
      case LighterBodyType.flipTop:
        return playFlipTopIgnite();
      case LighterBodyType.utility:
        return playPiezoClick();
      case LighterBodyType.candle:
        return playCandleIgnite();
      case LighterBodyType.classic:
        return playClassicIgnite();
    }
  }

  @override
  Future<void> playFlipTopOpen() async {
    totalInvocations.add('flip_top_open');
    if (isMuted) return;
    flipTopOpenCount++;
    playedSounds.add('flip_top_open');
  }

  @override
  Future<void> playFlipTopClose() async {
    totalInvocations.add('flip_top_close');
    if (isMuted) return;
    flipTopCloseCount++;
    playedSounds.add('flip_top_close');
  }

  @override
  Future<void> playPiezoClick() async {
    totalInvocations.add('piezo_click');
    if (isMuted) return;
    piezoClickCount++;
    playedSounds.add('piezo_click');
  }

  @override
  Future<void> playCandleIgnite() async {
    totalInvocations.add('candle_ignite');
    if (isMuted) return;
    candleIgniteCount++;
    playedSounds.add('candle_ignite');
  }

  @override
  Future<void> playFlameExtinguish() async {
    totalInvocations.add('flame_extinguish');
    if (isMuted) return;
    flameExtinguishCount++;
    playedSounds.add('flame_extinguish');
  }

  @override
  void dispose() {
    isDisposed = true;
    disposeCallCount++;
  }

  void reset() {
    playedSounds.clear();
    totalInvocations.clear();
    classicIgniteCount = 0;
    flipTopIgniteCount = 0;
    flipTopOpenCount = 0;
    flipTopCloseCount = 0;
    piezoClickCount = 0;
    candleIgniteCount = 0;
    flameExtinguishCount = 0;
  }
}
