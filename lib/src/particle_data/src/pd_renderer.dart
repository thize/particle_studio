part of particle_studio;

/// Draw order of particles within a system.
enum ParticleSortMode {
  /// Newest particles drawn on top (spawn order).
  youngestOnTop,

  /// Oldest particles drawn on top.
  oldestOnTop,
}

/// Stretches particles along their velocity (Unity's Stretched Billboard):
/// drawn length = size × [lengthScale] + speed (px/s) × [speedScale].
class PdStretch {
  /// Contribution of sprite size to the stretched length.
  final double lengthScale;

  /// Contribution of speed in pixels per second to the stretched length.
  final double speedScale;

  /// Creates a velocity-dependent stretch along the direction of travel.
  const PdStretch({this.lengthScale = 1, this.speedScale = 0.05});

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() {
    const d = PdStretch();
    return _dCall('PdStretch', [
      _named('lengthScale', _dDouble(lengthScale), _dDouble(d.lengthScale)),
      _named('speedScale', _dDouble(speedScale), _dDouble(d.speedScale)),
    ]);
  }

  /// A copy with the given fields replaced (nullable fields can't be cleared
  /// this way; build a new object for that).
  PdStretch copyWith({double? lengthScale, double? speedScale}) {
    return PdStretch(
      lengthScale: lengthScale ?? this.lengthScale,
      speedScale: speedScale ?? this.speedScale,
    );
  }
}

/// Unity's Renderer module.
class PdRenderer {
  /// Which particles appear in front when sprites overlap.
  final ParticleSortMode sortMode;

  /// Non-null to draw particles stretched along their velocity.
  final PdStretch? stretch;

  /// Fraction (0..1) of particles drawn mirrored left-right (Unity's Flip).
  final double flipX;

  /// Fraction (0..1) of particles drawn mirrored upside down.
  final double flipY;

  /// Texture sampling (FilterQuality.medium smooths big textures drawn
  /// small; none keeps pixel art crisp).
  final FilterQuality filterQuality;

  /// Largest drawn side in px; bigger particles shrink, keeping their
  /// aspect (Unity's Max Particle Size, in px).
  final double? maxSize;

  /// Systems with a higher order are drawn on top (Unity's Order in
  /// Layer); equal orders keep their list order.
  final int sortingOrder;

  /// Creates a set of sprite drawing options.
  const PdRenderer({
    this.sortMode = ParticleSortMode.youngestOnTop,
    this.stretch,
    this.flipX = 0,
    this.flipY = 0,
    this.filterQuality = FilterQuality.low,
    this.maxSize,
    this.sortingOrder = 0,
  });

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() {
    const d = PdRenderer();
    final maxPx = maxSize;
    return _dCall('PdRenderer', [
      _named('sortMode', _dEnum(sortMode), _dEnum(d.sortMode)),
      _Arg.named('stretch', stretch?.toDart()),
      _named('flipX', _dDouble(flipX), _dDouble(d.flipX)),
      _named('flipY', _dDouble(flipY), _dDouble(d.flipY)),
      _named('filterQuality', _dEnum(filterQuality), _dEnum(d.filterQuality)),
      _Arg.named('maxSize', maxPx == null ? null : _dDouble(maxPx)),
      _named('sortingOrder', '$sortingOrder', '${d.sortingOrder}'),
    ]);
  }

  /// A copy with the given fields replaced (nullable fields can't be cleared
  /// this way; build a new object for that).
  PdRenderer copyWith({
    ParticleSortMode? sortMode,
    PdStretch? stretch,
    double? flipX,
    double? flipY,
    FilterQuality? filterQuality,
    double? maxSize,
    int? sortingOrder,
  }) {
    return PdRenderer(
      sortMode: sortMode ?? this.sortMode,
      stretch: stretch ?? this.stretch,
      flipX: flipX ?? this.flipX,
      flipY: flipY ?? this.flipY,
      filterQuality: filterQuality ?? this.filterQuality,
      maxSize: maxSize ?? this.maxSize,
      sortingOrder: sortingOrder ?? this.sortingOrder,
    );
  }
}
