part of particle_studio;

/// Output of [PdShape.computeImage]: the source rect inside the texture,
/// in px, and the scale that draws it at the particle's size. Reused per
/// particle (no allocation per frame).
class SpriteFrame {
  /// Creates a mutable frame for a sprite sheet lookup.
  SpriteFrame();

  /// Source rectangle left edge in texture pixels.
  double left = 0;

  /// Source rectangle top edge in texture pixels.
  double top = 0;

  /// Source rectangle width in texture pixels.
  double width = 0;

  /// Source rectangle height in texture pixels.
  double height = 0;

  /// Uniform scale from source pixels to draw size.
  double scale = 1;
}

/// The particle sprite: a texture, optionally split into tiles.
abstract class PdShape {
  /// Asset key of the primary sprite.
  String get shapePath;

  /// Optional frame selection and animation settings.
  final PdTile? tile;

  static const _shapeSpriteSheetPath =
      'packages/particle_studio/assets/images/default.webp';

  /// Creates a sprite definition with optional frame selection.
  const PdShape({this.tile});

  /// Every texture the particles may use (one per particle).
  List<String> get texturePaths => [shapePath];

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart();

  /// Writes into [out] the source rect inside [image] for [frame] and the
  /// scale that draws it [width] px wide. With [crop] the rect is cropped to
  /// the particle's aspect ratio (atlas sprites only scale uniformly).
  void computeImage(
    ui.Image image,
    double width,
    double height,
    int frame,
    SpriteFrame out, {
    bool crop = true,
  }) {
    final aspectRatio = height != 0 ? width / height : 1.0;
    final columns = tile?.columns ?? 1;
    final rows = tile?.rows ?? 1;
    final tileWidth = image.width / columns;
    final tileHeight = image.height / rows;
    final column = tile?.columnByFrame(frame) ?? 0;
    final row = tile?.rowByFrame(frame) ?? 0;
    final tileAspectRatio = tileHeight != 0 ? tileWidth / tileHeight : 1.0;

    var cropWidth = tileWidth;
    var cropHeight = tileHeight;
    if (!crop) {
      // Quads scale non-uniformly: keep the whole tile.
    } else if (aspectRatio > tileAspectRatio) {
      cropHeight = cropWidth / aspectRatio;
    } else {
      cropWidth = cropHeight * aspectRatio;
    }

    var left = column * tileWidth;
    var top = row * tileHeight;
    if (columns > 1 || rows > 1) {
      // Sprite sheet: sample half a texel inside the tile on every side.
      // Bilinear filtering otherwise blends in the neighbouring tile, which
      // shows as thin lines at the tile edges (e.g. the left edge of smoke
      // puffs). A single texture keeps its full rect.
      left += 0.5;
      top += 0.5;
      cropWidth = max(1.0, cropWidth - 1);
      cropHeight = max(1.0, cropHeight - 1);
    }

    // Step by the full tile size: the crop is smaller when the aspect
    // ratios differ.
    out
      ..left = left
      ..top = top
      ..width = cropWidth
      ..height = cropHeight
      ..scale = cropWidth != 0 ? width / cropWidth : 1.0;
  }
}

/// A round sprite from the bundled texture.
class PdShapeCircle extends PdShape {
  /// Creates a circle using the bundled sprite sheet.
  const PdShapeCircle()
    : super(tile: const PdTileStatic(columns: 2, startFrame: PNum.constant(1)));

  @override
  String get shapePath => PdShape._shapeSpriteSheetPath;

  @override
  String toDart() => 'PdShapeCircle()';
}

/// A square sprite from the bundled texture.
class PdShapeSquare extends PdShape {
  /// Creates a square using the bundled sprite sheet.
  const PdShapeSquare() : super(tile: const PdTileStatic(columns: 2));

  @override
  String get shapePath => PdShape._shapeSpriteSheetPath;

  @override
  String toDart() => 'PdShapeSquare()';
}

/// A sprite loaded from an asset, optionally animated.
class PdShapeImage extends PdShape {
  @override
  final String shapePath;

  /// Creates a sprite backed by the specified asset.
  const PdShapeImage(this.shapePath, {super.tile});

  @override
  String toDart() => _dCall('PdShapeImage', [
    _Arg.positional(_dString(shapePath)),
    _Arg.named('tile', tile?.toDart()),
  ]);
}

/// Each particle picks one of [shapePaths] (drawn in one batch per texture).
class PdShapeRandomImage extends PdShape {
  /// Asset keys from which a particle selects its sprite.
  final List<String> shapePaths;

  /// Creates a pool of sprite assets sampled at birth.
  const PdShapeRandomImage(this.shapePaths, {super.tile});

  @override
  String get shapePath => shapePaths.first;

  @override
  List<String> get texturePaths => shapePaths;

  @override
  String toDart() => _dCall('PdShapeRandomImage', [
    _Arg.positional(_dList(shapePaths.map(_dString).toList())),
    _Arg.named('tile', tile?.toDart()),
  ]);
}
