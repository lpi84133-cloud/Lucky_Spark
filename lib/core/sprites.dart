import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// A drawable sprite: a decoded image plus the fractional source rect to use
/// (many source assets pack several variants into one "set" image).
class Sprite {
  Sprite(this.image, this.frac);
  final ui.Image image;
  final Rect frac; // fractional rect (0..1) inside [image]

  Rect get src => Rect.fromLTWH(
        frac.left * image.width,
        frac.top * image.height,
        frac.width * image.width,
        frac.height * image.height,
      );

  double get aspect => src.width / src.height;
}

const _gp = 'assets/Lucky_Spark_gameplay_assets/';

/// Central sprite registry. Call [load] once (during the loading screen) and
/// then read the cached images synchronously from the game loop.
class Sprites {
  Sprites._();
  static final Sprites instance = Sprites._();

  final Map<String, ui.Image> _images = {};
  bool _loaded = false;
  bool get loaded => _loaded;

  /// Source assets are authored at ~768x1376. They are decoded down to the
  /// resolution the renderer actually needs, which keeps texture memory in a
  /// range that is safe on low-end phones. Multi-object "set" images keep a
  /// higher budget because only a quarter of them is drawn at a time.
  static const int _setWidth = 512;
  static const int _singleWidth = 340;
  static const int _bgWidth = 640;

  static const Map<String, int> _paths = {
    '${_gp}Main_Golden_Coin_asset.webp': _singleWidth,
    '${_gp}Alternate_Golden_Coin_asset.webp': _singleWidth,
    '${_gp}Golden_Coin_Set_asset.webp': _setWidth,
    '${_gp}Four_Leaf_Clover_asset.webp': _singleWidth,
    '${_gp}Neon_Star_Set_asset.webp': _setWidth,
    '${_gp}Energy_Crystal_Set_asset.webp': _setWidth,
    '${_gp}Fruit_Set_01_asset.webp': _setWidth,
    '${_gp}Berry_Set_asset.webp': _setWidth,
    '${_gp}Brand_R_Letter_asset.webp': _singleWidth,
    '${_gp}Neon_Barrier_Set_asset.webp': _setWidth,
    '${_gp}Rotating_Obstacle_Set_asset.webp': _setWidth,
    '${_gp}Laser_Obstacle_Set_asset.webp': _setWidth,
    '${_gp}Energy_Block_Set_asset.webp': _setWidth,
    '${_gp}Protective_Energy_Shield_asset.webp': _singleWidth,
    '${_gp}Lucky_Burst_Effect_asset.webp': _singleWidth,
    '${_gp}Neon_Energy_Ring_asset.webp': _singleWidth,
    '${_gp}Coin_Magnetic_Effect_asset.webp': _singleWidth,
    '${_gp}Neon_Garden_Background_asset.webp': _bgWidth,
    '${_gp}Ruby_Circuit_Background_asset.webp': _bgWidth,
    '${_gp}Star_District_Background_asset.webp': _bgWidth,
    '${_gp}Golden_Core_Background_asset.webp': _bgWidth,
  };

  /// Loads all sprites, reporting progress 0..1 through [onProgress].
  Future<void> load({void Function(double)? onProgress}) async {
    if (_loaded) {
      onProgress?.call(1);
      return;
    }
    var done = 0;
    for (final entry in _paths.entries) {
      _images[entry.key] = await _decode(entry.key, entry.value);
      done++;
      onProgress?.call(done / _paths.length);
    }
    _loaded = true;
  }

  Future<ui.Image> _decode(String path, int targetWidth) async {
    final ByteData data = await rootBundle.load(path);
    final buffer = await ui.ImmutableBuffer.fromUint8List(
        data.buffer.asUint8List());
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final codec = await descriptor.instantiateCodec(
      targetWidth: targetWidth.clamp(1, descriptor.width),
    );
    final frame = await codec.getNextFrame();
    descriptor.dispose();
    return frame.image;
  }

  ui.Image img(String path) => _images[path]!;

  // ---- Convenience sprite accessors ----
  static const _full = Rect.fromLTWH(0, 0, 1, 1);

  // 2x2 grid quadrants.
  static Rect _q(int col, int row) =>
      Rect.fromLTWH(col * 0.5, row * 0.5, 0.5, 0.5);

  // vertical 1x4 slices.
  static Rect _v(int i) => Rect.fromLTWH(0, i * 0.25, 1, 0.25);

  Sprite playerCoin(int skin) => skin == 1
      ? Sprite(img('${_gp}Alternate_Golden_Coin_asset.webp'), _full)
      : Sprite(img('${_gp}Main_Golden_Coin_asset.webp'), _full);

  /// Currency coin, drawn from the star coin in the coin set (top-left area).
  Sprite coin() => Sprite(
      img('${_gp}Golden_Coin_Set_asset.webp'),
      const Rect.fromLTRB(0.02, 0.06, 0.58, 0.40));

  Sprite clover() => Sprite(img('${_gp}Four_Leaf_Clover_asset.webp'), _full);
  Sprite rLetter() => Sprite(img('${_gp}Brand_R_Letter_asset.webp'), _full);
  Sprite shield() =>
      Sprite(img('${_gp}Protective_Energy_Shield_asset.webp'), _full);
  Sprite burst() => Sprite(img('${_gp}Lucky_Burst_Effect_asset.webp'), _full);
  Sprite ring() => Sprite(img('${_gp}Neon_Energy_Ring_asset.webp'), _full);
  Sprite magnet() => Sprite(img('${_gp}Coin_Magnetic_Effect_asset.webp'), _full);

  // Stars: 0 magenta,1 cyan,2 gold,3 green (2x2).
  Sprite star(int i) =>
      Sprite(img('${_gp}Neon_Star_Set_asset.webp'), _q(i % 2, i ~/ 2));

  // Crystals 2x2: 0 cyan,1 purple,2 green,3 gold.
  Sprite crystal(int i) =>
      Sprite(img('${_gp}Energy_Crystal_Set_asset.webp'), _q(i % 2, i ~/ 2));

  // Fruit 2x2: cherry, orange, plum, strawberry.
  Sprite fruit(int i) =>
      Sprite(img('${_gp}Fruit_Set_01_asset.webp'), _q(i % 2, i ~/ 2));

  // Berries scattered ~2x2.
  Sprite berry(int i) =>
      Sprite(img('${_gp}Berry_Set_asset.webp'), _q(i % 2, i ~/ 2));

  // Obstacles.
  Sprite barrier(int i) =>
      Sprite(img('${_gp}Neon_Barrier_Set_asset.webp'), _q(i % 2, i ~/ 2));
  Sprite rotating(int i) =>
      Sprite(img('${_gp}Rotating_Obstacle_Set_asset.webp'), _v(i));
  Sprite laser(int i) =>
      Sprite(img('${_gp}Laser_Obstacle_Set_asset.webp'), _q(i % 2, i ~/ 2));
  Sprite block(int i) =>
      Sprite(img('${_gp}Energy_Block_Set_asset.webp'), _q(i % 2, i ~/ 2));

  ui.Image background(String path) => img(path);
}
