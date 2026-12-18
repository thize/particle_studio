part of particle_studio;

/// A color that is constant, random per particle, or animated over the
/// normalized lifetime. Evaluates to an ARGB32 int (no allocation per frame).
abstract class PColor {
  /// Creates a base for color sources.
  const PColor();

  /// Always [color].
  const factory PColor.solid(Color color) = PColorSolid;

  /// Random blend between [a] and [b], drawn once per particle.
  const factory PColor.range(Color a, Color b) = PColorRange;

  /// One of [colors], picked once per particle.
  const factory PColor.pick(List<Color> colors) = PColorPick;

  /// [colors] over the lifetime. `stops` (ascending, same length as
  /// [colors]) default to evenly spaced; `curve` reshapes the lifetime.
  const factory PColor.gradient(
    List<Color> colors, {
    List<double>? stops,
    Curve curve,
  }) = PColorGradient;

  /// Random blend between [a] and [b], drawn once per particle (Unity's
  /// Random Between Two Gradients).
  const factory PColor.between(PColor a, PColor b) = PColorBetween;

  /// One color picked from a gradient per particle (Unity's Random Color).
  const factory PColor.randomFromGradient(
    List<Color> colors, {
    List<double>? stops,
  }) = PColorRandomGradient;

  /// Samples at normalized age [t] using the stable random fraction [r].
  int eval(double t, double r);

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart();
}

/// [PColor.solid]; public so editors can read its fields.
class PColorSolid extends PColor {
  /// Fixed tint returned at every age.
  final Color color;

  /// Creates a fixed particle tint.
  const PColorSolid(this.color);

  @override
  int eval(double t, double r) => color.toARGB32();

  @override
  String toDart() => _dCall('PColor.solid', [_Arg.positional(_dColor(color))]);
}

/// [PColor.range]; public so editors can read its fields.
class PColorRange extends PColor {
  /// Endpoint selected at a random fraction of zero.
  final Color a;

  /// Endpoint selected at a random fraction of one.
  final Color b;

  /// Creates a random tint between two endpoint colors.
  const PColorRange(this.a, this.b);

  @override
  int eval(double t, double r) =>
      ParticleUtils.lerpArgb(a.toARGB32(), b.toARGB32(), r);

  @override
  String toDart() => _dCall('PColor.range', [
    _Arg.positional(_dColor(a)),
    _Arg.positional(_dColor(b)),
  ]);
}

/// [PColor.pick]; public so editors can read its fields.
class PColorPick extends PColor {
  /// Ordered palette to sample from.
  final List<Color> colors;

  /// Creates a palette sampled once per particle.
  const PColorPick(this.colors);

  @override
  int eval(double t, double r) {
    if (colors.isEmpty) return 0xFFFFFFFF;
    final index = min((r * colors.length).floor(), colors.length - 1);
    return colors[index].toARGB32();
  }

  @override
  String toDart() => _dCall('PColor.pick', [
    _Arg.positional(_dList(colors.map(_dColor).toList())),
  ]);
}

/// [PColor.gradient]; public so editors can read its fields.
class PColorGradient extends PColor {
  /// Ordered palette to sample from.
  final List<Color> colors;

  /// Normalized palette positions, evenly spaced when omitted.
  final List<double>? stops;

  /// Easing applied to interpolation progress.
  final Curve curve;

  /// Creates a lifetime gradient with optional stop positions.
  const PColorGradient(this.colors, {this.stops, this.curve = Curves.linear});

  @override
  int eval(double t, double r) {
    t = ParticleUtils.clamp01(t); // float error can leave t a hair outside 0..1
    if (colors.isEmpty) return 0xFFFFFFFF;
    final last = colors.length - 1;
    if (last == 0) return colors.first.toARGB32();
    final ct = curve.transform(t);
    final stops = this.stops;
    for (var i = 0; i < last; i++) {
      final s0 = stops?[i] ?? i / last;
      final s1 = stops?[i + 1] ?? (i + 1) / last;
      if (ct <= s1 || i == last - 1) {
        final span = s1 - s0;
        final local = span <= 0 ? 1.0 : ParticleUtils.clamp01((ct - s0) / span);
        return ParticleUtils.lerpArgb(
          colors[i].toARGB32(),
          colors[i + 1].toARGB32(),
          local,
        );
      }
    }
    return colors[last].toARGB32();
  }

  @override
  String toDart() {
    final s = stops;
    return _dCall('PColor.gradient', [
      _Arg.positional(_dList(colors.map(_dColor).toList())),
      _Arg.named('stops', s == null ? null : _dList(s.map(_dDouble).toList())),
      _named('curve', _dCurve(curve), 'Curves.linear'),
    ]);
  }
}

/// [PColor.between]; public so editors can read its fields.
class PColorBetween extends PColor {
  /// Endpoint selected at a random fraction of zero.
  final PColor a;

  /// Endpoint selected at a random fraction of one.
  final PColor b;

  /// Creates a per-particle blend between two color sources.
  const PColorBetween(this.a, this.b);

  @override
  int eval(double t, double r) =>
      ParticleUtils.lerpArgb(a.eval(t, r), b.eval(t, r), r);

  @override
  String toDart() => _dCall('PColor.between', [
    _Arg.positional(a.toDart()),
    _Arg.positional(b.toDart()),
  ]);
}

/// [PColor.randomFromGradient]; public so editors can read its fields.
class PColorRandomGradient extends PColor {
  /// Ordered palette to sample from.
  final List<Color> colors;

  /// Normalized palette positions, evenly spaced when omitted.
  final List<double>? stops;

  /// Creates a gradient sampled at a random position per particle.
  const PColorRandomGradient(this.colors, {this.stops});

  @override
  int eval(double t, double r) =>
      PColorGradient(colors, stops: stops).eval(r, r);

  @override
  String toDart() {
    final s = stops;
    return _dCall('PColor.randomFromGradient', [
      _Arg.positional(_dList(colors.map(_dColor).toList())),
      _Arg.named('stops', s == null ? null : _dList(s.map(_dDouble).toList())),
    ]);
  }
}
