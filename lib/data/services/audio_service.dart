// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:audioplayers/audioplayers.dart';
import '../../domain/models/lighter_skin.dart';

abstract class AudioService {
  bool get isMuted;
  set isMuted(bool value);

  Future<void> playClassicIgnite();
  Future<void> playFlipTopIgnite();
  Future<void> playIgniteForBodyType(LighterBodyType bodyType);
  Future<void> playFlipTopOpen();
  Future<void> playFlipTopClose();
  Future<void> playPiezoClick();
  Future<void> playCandleIgnite();
  Future<void> playFlameExtinguish();

  void dispose();
}

class FlutterAudioService implements AudioService {
  static const int defaultPoolSize = 3;

  final List<AudioPlayer> _players;
  int _nextPlayerIndex = 0;
  bool _isMuted = false;
  bool _isDisposed = false;

  // ponytail: Small 3-player round-robin pool prevents overlapping Flip-Top lid + ignite/extinguish cues from cutting each other off.
  FlutterAudioService({
    AudioPlayer? player,
    List<AudioPlayer>? players,
  }) : _players = players ??
            (player != null
                ? <AudioPlayer>[player]
                : List<AudioPlayer>.generate(
                    defaultPoolSize,
                    (_) => AudioPlayer(),
                  )) {
    for (final p in _players) {
      p.setPlayerMode(PlayerMode.lowLatency);
    }
  }

  @override
  bool get isMuted => _isMuted;

  @override
  set isMuted(bool value) {
    _isMuted = value;
  }

  Future<void> _playAsset(String path) async {
    if (_isMuted || _isDisposed || _players.isEmpty) return;
    final targetPlayer = _players[_nextPlayerIndex];
    _nextPlayerIndex = (_nextPlayerIndex + 1) % _players.length;
    try {
      await targetPlayer.play(AssetSource(path), mode: PlayerMode.lowLatency);
    } catch (_) {}
  }

  @override
  Future<void> playClassicIgnite() => _playAsset('audio/classic_ignite.mp3');

  @override
  Future<void> playFlipTopIgnite() => _playAsset('audio/flip_top_ignite.mp3');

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
  Future<void> playFlipTopOpen() => _playAsset('audio/flip_top_open.mp3');

  @override
  Future<void> playFlipTopClose() => _playAsset('audio/flip_top_close.mp3');

  @override
  Future<void> playPiezoClick() => _playAsset('audio/piezo_click.mp3');

  @override
  Future<void> playCandleIgnite() => _playAsset('audio/candle_ignite.mp3');

  @override
  Future<void> playFlameExtinguish() => _playAsset('audio/flame_extinguish.mp3');

  @override
  void dispose() {
    _isDisposed = true;
    for (final player in _players) {
      player.dispose();
    }
  }
}
