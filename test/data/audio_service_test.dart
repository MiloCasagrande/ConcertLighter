// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_lighter/data/services/audio_service.dart';
import 'package:concert_lighter/domain/models/lighter_skin.dart';
import '../test_helpers/fake_audio_service.dart';

class _SpyAudioPlayer extends Fake implements AudioPlayer {
  final List<String> playedAssetPaths = [];
  int stopCallCount = 0;
  int disposeCallCount = 0;
  PlayerMode? configuredMode;

  @override
  Future<void> setPlayerMode(PlayerMode mode) async {
    configuredMode = mode;
  }

  @override
  Future<void> stop() async {
    stopCallCount++;
  }

  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    if (source is AssetSource) {
      playedAssetPaths.add(source.path);
    }
  }

  @override
  Future<void> dispose() async {
    disposeCallCount++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (MethodCall call) async => 1,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (MethodCall call) async => 1,
    );
  });

  group('FakeAudioService', () {
    late FakeAudioService service;

    setUp(() {
      service = FakeAudioService();
    });

    test('initializes with isMuted = false and zero counts', () {
      expect(service.isMuted, isFalse);
      expect(service.classicIgniteCount, 0);
      expect(service.flipTopIgniteCount, 0);
      expect(service.flipTopOpenCount, 0);
      expect(service.flipTopCloseCount, 0);
      expect(service.piezoClickCount, 0);
      expect(service.candleIgniteCount, 0);
      expect(service.flameExtinguishCount, 0);
      expect(service.playedSounds, isEmpty);
      expect(service.isDisposed, isFalse);
    });

    test('plays sounds and records events when not muted', () async {
      await service.playClassicIgnite();
      await service.playFlipTopIgnite();
      await service.playIgniteForBodyType(LighterBodyType.classic);
      await service.playIgniteForBodyType(LighterBodyType.flipTop);
      await service.playIgniteForBodyType(LighterBodyType.utility);
      await service.playIgniteForBodyType(LighterBodyType.candle);
      await service.playFlipTopOpen();
      await service.playFlipTopClose();
      await service.playPiezoClick();
      await service.playCandleIgnite();
      await service.playFlameExtinguish();

      expect(service.classicIgniteCount, 2);
      expect(service.flipTopIgniteCount, 2);
      expect(service.flipTopOpenCount, 1);
      expect(service.flipTopCloseCount, 1);
      expect(service.piezoClickCount, 2);
      expect(service.candleIgniteCount, 2);
      expect(service.flameExtinguishCount, 1);
      expect(service.playedSounds, [
        'classic_ignite',
        'flip_top_ignite',
        'classic_ignite',
        'flip_top_ignite',
        'piezo_click',
        'candle_ignite',
        'flip_top_open',
        'flip_top_close',
        'piezo_click',
        'candle_ignite',
        'flame_extinguish',
      ]);
    });

    test('suppresses sound playback when muted', () async {
      service.isMuted = true;

      await service.playClassicIgnite();
      await service.playFlipTopIgnite();
      await service.playFlipTopOpen();
      await service.playFlipTopClose();
      await service.playPiezoClick();
      await service.playCandleIgnite();
      await service.playFlameExtinguish();

      expect(service.classicIgniteCount, 0);
      expect(service.flipTopIgniteCount, 0);
      expect(service.flipTopOpenCount, 0);
      expect(service.flipTopCloseCount, 0);
      expect(service.piezoClickCount, 0);
      expect(service.candleIgniteCount, 0);
      expect(service.flameExtinguishCount, 0);
      expect(service.playedSounds, isEmpty);
      // Invocations are still tracked for auditing
      expect(service.totalInvocations.length, 7);
    });

    test('dispose marks service as disposed', () {
      service.dispose();
      expect(service.isDisposed, isTrue);
      expect(service.disposeCallCount, 1);
    });

    test('reset clears counts and played sounds', () async {
      await service.playClassicIgnite();
      await service.playFlipTopIgnite();
      expect(service.classicIgniteCount, 1);
      expect(service.flipTopIgniteCount, 1);

      service.reset();
      expect(service.classicIgniteCount, 0);
      expect(service.flipTopIgniteCount, 0);
      expect(service.playedSounds, isEmpty);
    });
  });

  group('FlutterAudioService', () {
    test('initializes and toggles isMuted', () {
      final service = FlutterAudioService();
      expect(service.isMuted, isFalse);

      service.isMuted = true;
      expect(service.isMuted, isTrue);

      service.isMuted = false;
      expect(service.isMuted, isFalse);

      service.dispose();
    });

    test('play methods do not throw even without platform audio backend', () async {
      final service = FlutterAudioService();

      expect(() => service.playClassicIgnite(), returnsNormally);
      expect(() => service.playFlipTopIgnite(), returnsNormally);
      expect(() => service.playIgniteForBodyType(LighterBodyType.classic), returnsNormally);
      expect(() => service.playIgniteForBodyType(LighterBodyType.flipTop), returnsNormally);
      expect(() => service.playIgniteForBodyType(LighterBodyType.utility), returnsNormally);
      expect(() => service.playIgniteForBodyType(LighterBodyType.candle), returnsNormally);
      expect(() => service.playFlipTopOpen(), returnsNormally);
      expect(() => service.playFlipTopClose(), returnsNormally);
      expect(() => service.playPiezoClick(), returnsNormally);
      expect(() => service.playCandleIgnite(), returnsNormally);
      expect(() => service.playFlameExtinguish(), returnsNormally);

      service.dispose();
    });

    test('playIgniteForBodyType(LighterBodyType.utility) plays piezo_click', () async {
      final player = _SpyAudioPlayer();
      final service = FlutterAudioService(player: player);

      await service.playIgniteForBodyType(LighterBodyType.utility);
      expect(player.playedAssetPaths, ['audio/piezo_click.mp3']);

      service.dispose();
      expect(player.disposeCallCount, 1);
    });

    test('playIgniteForBodyType(LighterBodyType.candle) plays candle_ignite', () async {
      final player = _SpyAudioPlayer();
      final service = FlutterAudioService(player: player);

      await service.playIgniteForBodyType(LighterBodyType.candle);
      expect(player.playedAssetPaths, ['audio/candle_ignite.mp3']);

      service.dispose();
      expect(player.disposeCallCount, 1);
    });

    test('back-to-back playFlipTopClose and playFlameExtinguish dispatch to separate players without stopping the first player', () async {
      final p1 = _SpyAudioPlayer();
      final p2 = _SpyAudioPlayer();
      final p3 = _SpyAudioPlayer();
      final service = FlutterAudioService(players: [p1, p2, p3]);

      await service.playFlipTopClose();
      await service.playFlameExtinguish();

      expect(p1.playedAssetPaths, ['audio/flip_top_close.mp3']);
      expect(p1.stopCallCount, 0);
      expect(p2.playedAssetPaths, ['audio/flame_extinguish.mp3']);
      expect(p2.stopCallCount, 0);
      expect(p3.playedAssetPaths, isEmpty);

      service.dispose();
      expect(p1.disposeCallCount, 1);
      expect(p2.disposeCallCount, 1);
      expect(p3.disposeCallCount, 1);
    });
  });
}
