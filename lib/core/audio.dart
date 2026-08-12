import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import 'game_data.dart';

/// Lightweight SFX manager. Uses a small pool of low-latency players so several
/// short effects can overlap during gameplay. All audio is bundled and plays
/// fully offline.
class Sfx {
  Sfx._();
  static final Sfx instance = Sfx._();

  static const _dir = 'Lucky_Spark_sounds_assets/';

  static const String buttonClick = '${_dir}Button_Click_asset.mp3';
  static const String menuOpen = '${_dir}Menu_Open_asset.mp3';
  static const String menuClose = '${_dir}Menu_Close_asset.mp3';
  static const String reward = '${_dir}Reward_Received_asset.mp3';
  static const String coin = '${_dir}Golden_Coin_Collection_asset.mp3';
  static const String clover = '${_dir}Clover_Collection_asset.mp3';
  static const String star = '${_dir}Star_Collection_asset.mp3';
  static const String collision = '${_dir}Collision_asset.mp3';
  static const String defeat = '${_dir}Defeat_asset.mp3';
  static const String victory = '${_dir}Victory_asset.mp3';
  static const String luckyCharge = '${_dir}Lucky_Charge_asset.mp3';
  static const String luckyBurst = '${_dir}Lucky_Burst_asset.mp3';
  static const String magnet = '${_dir}Magnet_Activation_asset.mp3';
  static const String shield = '${_dir}Shield_Activation_asset.mp3';
  static const String portal = '${_dir}Portal_Activation_asset.mp3';

  final List<AudioPlayer> _pool = [];
  int _next = 0;
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    for (var i = 0; i < 5; i++) {
      final p = AudioPlayer(playerId: 'sfx_$i');
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setPlayerMode(PlayerMode.lowLatency);
      _pool.add(p);
    }
    _ready = true;
  }

  void play(String asset, {double volume = 1.0}) {
    if (!_ready || !GameData.instance.soundOn) return;
    final p = _pool[_next];
    _next = (_next + 1) % _pool.length;
    // Fire and forget: a failing sound effect must never interrupt the run.
    unawaited(
      p.play(AssetSource(asset), volume: volume).catchError((Object _) {}),
    );
  }

  Future<void> dispose() async {
    for (final p in _pool) {
      await p.dispose();
    }
    _pool.clear();
    _ready = false;
  }
}
