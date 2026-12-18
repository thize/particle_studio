part of particle_studio;

/// Particle size in px.
class PSize {
  final PNum? _width;
  final PNum? _height;
  final double _square;

  /// Independent [width] and [height] (each with its own random).
  const PSize(PNum width, PNum height)
    : _width = width,
      _height = height,
      _square = 0;

  /// Same value for both sides (keeps the sprite's proportions).
  const PSize.uniform(PNum size) : _width = size, _height = null, _square = 0;

  /// Constant square of [size] px.
  const PSize.square(double size)
    : _width = null,
      _height = null,
      _square = size;

  /// Both sides share one value (keeps the sprite's proportions).
  bool get isUniform => _height == null;

  /// The width value, or null for [PSize.square] (see [squareSize]).
  PNum? get width => _width;

  /// The height value, or null when it is the same as the width.
  PNum? get height => _height;

  /// The side of a [PSize.square]; null for every other size.
  double? get squareSize => _width == null ? _square : null;

  /// Samples the width component at the given lifetime and random fraction.
  double evalWidth(double t, double r) => _width?.eval(t, r) ?? _square;

  /// Samples the height component at the given lifetime and random fraction.
  double evalHeight(double t, double r) {
    final height = _height;
    if (height == null) return evalWidth(t, r);
    return height.eval(t, ParticleUtils.subRandom(r, 1));
  }

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() {
    final w = _width;
    final h = _height;
    if (w == null) {
      return _dCall('PSize.square', [_Arg.positional(_dDouble(_square))]);
    }
    if (h == null) {
      return _dCall('PSize.uniform', [_Arg.positional(w.toDart())]);
    }
    return _dCall('PSize', [
      _Arg.positional(w.toDart()),
      _Arg.positional(h.toDart()),
    ]);
  }
}
