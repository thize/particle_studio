part of particle_studio;

/// A number that is constant, random per particle, or animated over the
/// particle's normalized lifetime `t` (0..1): Unity's MinMaxCurve.
///
/// `r` is the particle's random value for the property (0..1, drawn once at
/// spawn and stable for its whole life), so definitions can be `const`.
abstract class PNum {
  /// Creates a base for scalar particle properties.
  const PNum();

  /// Always [value].
  const factory PNum.constant(double value) = PNumConstant;

  /// Random between [min] and [max], drawn once per particle.
  const factory PNum.range(double min, double max) = PNumRange;

  /// From [from] to [to] over the lifetime, shaped by `curve`.
  const factory PNum.tween(double from, double to, {Curve curve}) = PNumTween;

  /// Like [PNum.tween], but each end can itself be random (both ends use the
  /// same per-particle random).
  const factory PNum.curve(PNum from, PNum to, {Curve curve}) = PNumCurve;

  /// Keyframes over the lifetime (Unity's AnimationCurve): [keys] sorted by
  /// time; each segment eases with its starting key's curve.
  const factory PNum.keys(List<PKey> keys) = PNumKeys;

  /// Random between two values or curves, per particle (Unity's Random
  /// Between Two Curves): `a` and `b` are evaluated at the lifetime and
  /// blended by the particle's random.
  const factory PNum.between(PNum a, PNum b) = PNumBetween;

  /// Keyframes with tangents, evaluated like Unity's AnimationCurve
  /// (cubic Hermite). Times are the normalized lifetime (0..1); tangents
  /// are value per unit of normalized time; an infinite tangent holds the
  /// value (Unity's constant keys). Values are multiplied by [multiplier]
  /// (Unity's curve multiplier).
  const factory PNum.hermite(List<PHermiteKey> keys, {double multiplier}) =
      PNumHermite;

  /// Samples at normalized age [t] using the stable random fraction [r].
  double eval(double t, double r);

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart();
}

/// [PNum.constant]; public so editors can read its fields.
class PNumConstant extends PNum {
  /// Scalar at this sample.
  final double value;

  /// Creates a fixed scalar.
  const PNumConstant(this.value);

  @override
  double eval(double t, double r) => value;

  @override
  String toDart() =>
      _dCall('PNum.constant', [_Arg.positional(_dDouble(value))]);
}

/// [PNum.range]; public so editors can read its fields.
class PNumRange extends PNum {
  /// Lower bound of the range.
  final double min;

  /// Upper bound of the range.
  final double max;

  /// Creates a range sampled once at birth.
  const PNumRange(this.min, this.max);

  @override
  double eval(double t, double r) => min + (max - min) * r;

  @override
  String toDart() => _dCall('PNum.range', [
    _Arg.positional(_dDouble(min)),
    _Arg.positional(_dDouble(max)),
  ]);
}

/// [PNum.tween]; public so editors can read its fields.
class PNumTween extends PNum {
  /// Value at the start of the lifetime.
  final double from;

  /// Value at the end of the lifetime.
  final double to;

  /// Easing applied to interpolation progress.
  final Curve curve;

  /// Creates a transition between two fixed values.
  const PNumTween(this.from, this.to, {this.curve = Curves.linear});

  @override
  double eval(double t, double r) {
    t = ParticleUtils.clamp01(t); // float error can leave t a hair outside 0..1
    return from + (to - from) * curve.transform(t);
  }

  @override
  String toDart() => _dCall('PNum.tween', [
    _Arg.positional(_dDouble(from)),
    _Arg.positional(_dDouble(to)),
    _named('curve', _dCurve(curve), 'Curves.linear'),
  ]);
}

/// [PNum.curve]; public so editors can read its fields.
class PNumCurve extends PNum {
  /// Value at the start of the lifetime.
  final PNum from;

  /// Value at the end of the lifetime.
  final PNum to;

  /// Easing applied to interpolation progress.
  final Curve curve;

  /// Creates a transition between two numeric sources.
  const PNumCurve(this.from, this.to, {this.curve = Curves.linear});

  @override
  double eval(double t, double r) {
    t = ParticleUtils.clamp01(t); // float error can leave t a hair outside 0..1
    final start = from.eval(t, r);
    return start + (to.eval(t, r) - start) * curve.transform(t);
  }

  @override
  String toDart() => _dCall('PNum.curve', [
    _Arg.positional(from.toDart()),
    _Arg.positional(to.toDart()),
    _named('curve', _dCurve(curve), 'Curves.linear'),
  ]);
}

/// One keyframe of [PNum.keys]: [value] at normalized lifetime [time];
/// [curve] shapes the segment that starts here.
class PKey {
  /// Key position in normalized lifetime units.
  final double time;

  /// Scalar at this sample.
  final double value;

  /// Easing applied to interpolation progress.
  final Curve curve;

  /// Creates a key with easing for the segment that follows.
  const PKey(this.time, this.value, {this.curve = Curves.linear});

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() => _dCall('PKey', [
    _Arg.positional(_dDouble(time)),
    _Arg.positional(_dDouble(value)),
    _named('curve', _dCurve(curve), 'Curves.linear'),
  ]);
}

/// [PNum.keys]; public so editors can read its fields.
class PNumKeys extends PNum {
  /// Keyframes in ascending time order.
  final List<PKey> keys;

  /// Creates a piecewise curve through ordered keys.
  const PNumKeys(this.keys);

  @override
  double eval(double t, double r) {
    if (keys.isEmpty) return 0;
    if (t <= keys.first.time) return keys.first.value;
    for (var i = 0; i < keys.length - 1; i++) {
      final a = keys[i];
      final b = keys[i + 1];
      if (t <= b.time) {
        final span = b.time - a.time;
        final local = span <= 0 ? 1.0 : (t - a.time) / span;
        return a.value + (b.value - a.value) * a.curve.transform(local);
      }
    }
    return keys.last.value;
  }

  @override
  String toDart() => _dCall('PNum.keys', [
    _Arg.positional(_dList([for (final k in keys) k.toDart()])),
  ]);
}

/// [PNum.between]; public so editors can read its fields.
class PNumBetween extends PNum {
  /// Endpoint selected at a random fraction of zero.
  final PNum a;

  /// Endpoint selected at a random fraction of one.
  final PNum b;

  /// Creates a per-particle blend of two numeric sources.
  const PNumBetween(this.a, this.b);

  @override
  double eval(double t, double r) {
    final from = a.eval(t, r);
    return from + (b.eval(t, r) - from) * r;
  }

  @override
  String toDart() => _dCall('PNum.between', [
    _Arg.positional(a.toDart()),
    _Arg.positional(b.toDart()),
  ]);
}

/// One keyframe of [PNum.hermite] (Unity's Keyframe).
class PHermiteKey {
  /// Key position in normalized lifetime units.
  final double time;

  /// Scalar at this sample.
  final double value;

  /// Incoming slope per unit of normalized time.
  final double inTangent;

  /// Outgoing slope per unit of normalized time.
  final double outTangent;

  /// Creates a key with independent incoming and outgoing slopes.
  const PHermiteKey(
    this.time,
    this.value, {
    this.inTangent = 0,
    this.outTangent = 0,
  });

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() => _dCall('PHermiteKey', [
    _Arg.positional(_dDouble(time)),
    _Arg.positional(_dDouble(value)),
    _named('inTangent', _dDouble(inTangent), '0'),
    _named('outTangent', _dDouble(outTangent), '0'),
  ]);
}

/// [PNum.hermite]; public so editors can read its fields.
class PNumHermite extends PNum {
  /// Keyframes in ascending time order.
  final List<PHermiteKey> keys;

  /// Scale applied to the interpolated curve.
  final double multiplier;

  /// Creates a cubic Hermite curve with an output multiplier.
  const PNumHermite(this.keys, {this.multiplier = 1});

  @override
  double eval(double t, double r) => _at(t) * multiplier;

  @override
  String toDart() => _dCall('PNum.hermite', [
    _Arg.positional(_dList([for (final k in keys) k.toDart()])),
    _named('multiplier', _dDouble(multiplier), '1'),
  ]);

  double _at(double t) {
    if (keys.isEmpty) return 0;
    final first = keys.first;
    if (keys.length == 1 || t <= first.time) return first.value;
    final last = keys.last;
    if (t >= last.time) return last.value;
    for (var i = 0; i < keys.length - 1; i++) {
      final a = keys[i];
      final b = keys[i + 1];
      if (t > b.time) continue;
      if (a.outTangent.isInfinite || b.inTangent.isInfinite) return a.value;
      final dt = b.time - a.time;
      if (dt <= 0) return b.value;
      final s = (t - a.time) / dt;
      final s2 = s * s;
      final s3 = s2 * s;
      return (2 * s3 - 3 * s2 + 1) * a.value +
          (s3 - 2 * s2 + s) * a.outTangent * dt +
          (-2 * s3 + 3 * s2) * b.value +
          (s3 - s2) * b.inTangent * dt;
    }
    return last.value;
  }
}
