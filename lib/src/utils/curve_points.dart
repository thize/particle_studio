part of particle_studio;

/// A Bézier easing curve defined by weighted ordinates.
class CurvePoints extends Curve {
  /// The points this curve was built from (kept for `toDart`).
  final List<CurvePoint> points;

  /// Expanded ordinates, including repeated control points.
  final List<double> controlPoints;

  /// Bernstein weights: binomial(n, i) * controlPoints[i], computed once.
  late final List<double> _weights;

  /// Scratch powers of (1 - t), reused by every transform.
  late final Float64List _uPowers;

  /// Creates a curve from a snapshot of the supplied points.
  CurvePoints(List<CurvePoint> points)
    : points = List.unmodifiable(points),
      controlPoints = points.expand((e) => e.toList).toList() {
    final n = controlPoints.length - 1;
    _weights = List<double>.generate(controlPoints.length, (i) {
      // C(n, i) as a running product, so no factorials overflow.
      var binomial = 1.0;
      for (var j = 1; j <= i; j++) {
        binomial = binomial * (n - i + j) / j;
      }
      return binomial * controlPoints[i];
    });
    _uPowers = Float64List(controlPoints.length);
  }

  @override
  double transformInternal(double t) {
    final n = controlPoints.length - 1;
    if (n < 0) return 0;
    if (n == 0) return controlPoints[0];

    final u = 1 - t;
    final uPowers = _uPowers;
    uPowers[0] = 1;
    for (var i = 1; i <= n; i++) {
      uPowers[i] = uPowers[i - 1] * u;
    }
    var yVal = 0.0;
    var tPow = 1.0;
    for (var i = 0; i <= n; i++) {
      yVal += _weights[i] * tPow * uPowers[n - i];
      tPow *= t;
    }
    return yVal;
  }
}

/// An ordinate repeated according to its weight.
class CurvePoint {
  /// Number of times to repeat this ordinate.
  final int force;

  /// Output value of this control point.
  final double y;

  /// Creates a weighted control point.
  const CurvePoint({this.force = 1, required this.y});

  /// Returns the repeated ordinates used to construct the curve.
  List<double> get toList {
    return List.filled(force, y);
  }
}
