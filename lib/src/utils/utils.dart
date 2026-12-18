part of particle_studio;

/// Numeric, geometry and noise helpers for particle simulation.
abstract final class ParticleUtils {
  /// Converts degrees to radians.
  static double toRadians(double degrees) => degrees * (pi / 180.0);

  /// Shared generator: creating a `Random()` per call allocates and reseeds.
  static final Random random = Random();

  /// Samples a uniform value between the supplied bounds.
  static double randomBetween(double min, double max) {
    return random.nextDouble() * (max - min) + min;
  }

  /// Random int in [min, max). Returns [min] when the range is empty
  /// (`Random.nextInt(0)` would throw).
  static int randomBetweenInt(int min, int max) {
    if (max <= min) return min;
    return random.nextInt(max - min) + min;
  }

  /// Derives another stable 0..1 value from the per-particle random [r], to
  /// decorrelate the components of one property (width/height, x/y).
  static double subRandom(double r, int salt) {
    final x = sin((r + salt) * 12.9898 + salt * 78.233) * 43758.5453;
    return x - x.floorToDouble();
  }

  /// Restricts a value to the closed unit interval.
  static double clamp01(double value) {
    if (value < 0) return 0;
    if (value > 1) return 1;
    return value;
  }

  /// Channel-wise linear interpolation of two ARGB32 colors.
  static int lerpArgb(int a, int b, double t) =>
      (_lerpChannel((a >> 24) & 0xff, (b >> 24) & 0xff, t) << 24) |
      (_lerpChannel((a >> 16) & 0xff, (b >> 16) & 0xff, t) << 16) |
      (_lerpChannel((a >> 8) & 0xff, (b >> 8) & 0xff, t) << 8) |
      _lerpChannel(a & 0xff, b & 0xff, t);

  static int _lerpChannel(int from, int to, double t) {
    final value = (from + (to - from) * t).round();
    if (value < 0) return 0;
    if (value > 255) return 255;
    return value;
  }

  /// Channel-wise product of two ARGB32 colors (tinting, fade-outs).
  static int multiplyArgb(int a, int b) => a == 0xffffffff
      ? b
      : b == 0xffffffff
      ? a
      : (((((a >> 24) & 0xff) * ((b >> 24) & 0xff) + 127) ~/ 255) << 24) |
            (((((a >> 16) & 0xff) * ((b >> 16) & 0xff) + 127) ~/ 255) << 16) |
            (((((a >> 8) & 0xff) * ((b >> 8) & 0xff) + 127) ~/ 255) << 8) |
            (((a & 0xff) * (b & 0xff) + 127) ~/ 255);

  /// Smooth 1D value noise in -1..1 (continuous, about one feature per
  /// unit of [x]).
  static double noise1(double x) {
    final i = x.floorToDouble();
    final f = x - i;
    final a = _lattice(i);
    final b = _lattice(i + 1);
    final u = f * f * (3 - 2 * f);
    return a + (b - a) * u;
  }

  static double _lattice(double i) {
    final h = sin(i * 127.1 + 311.7) * 43758.5453;
    return (h - h.floorToDouble()) * 2 - 1;
  }

  /// 2D gradient (Perlin) noise in about -1..1: smooth, and 0 on the
  /// integer lattice.
  static double perlin2(double x, double y) {
    final xf = x.floorToDouble();
    final yf = y.floorToDouble();
    final xi = xf.toInt();
    final yi = yf.toInt();
    final dx = x - xf;
    final dy = y - yf;
    final u = dx * dx * dx * (dx * (dx * 6 - 15) + 10);
    final v = dy * dy * dy * (dy * (dy * 6 - 15) + 10);
    final n00 = _gradient(xi, yi, dx, dy);
    final n10 = _gradient(xi + 1, yi, dx - 1, dy);
    final n01 = _gradient(xi, yi + 1, dx, dy - 1);
    final n11 = _gradient(xi + 1, yi + 1, dx - 1, dy - 1);
    final nx0 = n00 + (n10 - n00) * u;
    final nx1 = n01 + (n11 - n01) * u;
    // Unit gradients peak near ±0.71; scale to about ±1.
    final value = (nx0 + (nx1 - nx0) * v) * 1.4142;
    if (value < -1) return -1;
    if (value > 1) return 1;
    return value;
  }

  static const double _diagonal = 0.7071067811865476;
  static const List<double> _gradientX = [
    1, -1, 0, 0, _diagonal, -_diagonal, _diagonal, -_diagonal, //
  ];
  static const List<double> _gradientY = [
    0, 0, 1, -1, _diagonal, _diagonal, -_diagonal, -_diagonal, //
  ];

  /// Dot product of the lattice point's gradient (one of 8 unit vectors,
  /// picked by a well-mixed hash so neighbours are uncorrelated) with the
  /// offset ([dx], [dy]).
  static double _gradient(int x, int y, double dx, double dy) {
    var h = (x * 0x27d4eb2d + y * 0x165667b1) & 0xffffffff;
    h = ((h ^ (h >> 15)) * 0x2c1b3c6d) & 0xffffffff;
    h = ((h ^ (h >> 12)) * 0x297a2d39) & 0xffffffff;
    final i = ((h ^ (h >> 15)) >> 7) & 7;
    return _gradientX[i] * dx + _gradientY[i] * dy;
  }

  /// [octaves] layers of [perlin2], each [octaveScale] times finer and
  /// [octaveMultiplier] times weaker, normalized to about -1..1.
  static double fbm2(
    double x,
    double y,
    int octaves,
    double octaveMultiplier,
    double octaveScale,
  ) {
    if (octaves == 1) return perlin2(x, y);
    var sum = 0.0;
    var total = 0.0;
    var amplitude = 1.0;
    var frequency = 1.0;
    for (var i = 0; i < octaves; i++) {
      sum +=
          perlin2(x * frequency + i * 19.19, y * frequency + i * 7.77) *
          amplitude;
      total += amplitude;
      amplitude *= octaveMultiplier;
      frequency *= octaveScale;
    }
    return total == 0 ? 0 : sum / total;
  }

  /// Returns a unit direction or zero for a zero vector.
  static Offset normalized(Offset offset) {
    final length = sqrt(offset.dx * offset.dx + offset.dy * offset.dy);
    if (length == 0) {
      return Offset.zero;
    }
    return offset / length;
  }

  /// Interpolates offsets and allows extrapolation beyond either endpoint.
  static Offset lerpUnclamped(Offset a, Offset b, double t) {
    final x = a.dx + (b.dx - a.dx) * t;
    final y = a.dy + (b.dy - a.dy) * t;
    return Offset(x, y);
  }

  /// Resolves a widget position and size, falling back to zeros.
  static (Offset, Size) getOffsetAndSizefromKey(
    GlobalKey key,
    BuildContext context,
  ) {
    // Fall back to the caller's own context when the key isn't attached to
    // the tree yet, instead of silently ignoring `context`.
    final RenderObject? renderObject =
        key.currentContext?.findRenderObject() ?? context.findRenderObject();
    final RenderBox? renderBox = renderObject is RenderBox
        ? renderObject
        : null;
    if (renderBox != null) {
      // Measure against the root overlay, not the screen: when the app is
      // wrapped in a scaling transform, screen coordinates don't match the
      // space particles are laid out in.
      final overlayContext = key.currentContext ?? context;
      final ancestor = Overlay.maybeOf(
        overlayContext,
        rootOverlay: true,
      )?.context.findRenderObject();
      final Offset position = renderBox.localToGlobal(
        Offset.zero,
        ancestor: ancestor != null && ancestor.attached ? ancestor : null,
      );
      return (position, renderBox.size);
    }
    return (Offset.zero, Size.zero);
  }

  /// Rotates a point around the origin by an angle in degrees.
  static Offset rotatePointAroundCenter(Offset point, double angle) {
    final x = point.dx;
    final y = point.dy;
    final radians = toRadians(angle);
    final cosTheta = cos(radians);
    final sinTheta = sin(radians);
    final xRotated = x * cosTheta - y * sinTheta;
    final yRotated = x * sinTheta + y * cosTheta;
    return Offset(xRotated, yRotated);
  }
}
