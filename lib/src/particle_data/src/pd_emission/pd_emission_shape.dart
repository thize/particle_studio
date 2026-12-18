part of particle_studio;

/// What the emitter knows when a particle is born; used by the arc modes.
class PdEmitContext {
  /// Creates a reusable context at the start of emission.
  PdEmitContext();

  /// Seconds since the system started emitting.
  double time = 0;

  /// Position within the current burst, and the burst's size.
  int index = 0;

  /// Total particles in the current burst.
  int count = 1;

  /// Generator of the system being emitted.
  Random random = ParticleUtils.random;

  /// Multiplies the particle's start speed; set by 3D shapes
  /// ([PdEmissionShapeSphere]) to the on-screen share of a 3D direction.
  /// Reset to 1 before every particle.
  double speedScale = 1;
}

/// Where particles are born and which way they start moving (Unity's Shape
/// module). Positions are relative to the emitter center.
abstract class PdEmissionShape {
  /// Blends the start direction toward a random one (0 = the shape's own
  /// direction, 1 = fully random).
  final double randomizeDirection;

  /// Moves the shape, in px (Unity's shape Position).
  final Offset offset;

  /// Turns the shape (positions and directions), in degrees clockwise.
  final double rotation;

  /// Scales the shape per axis (negative mirrors it).
  final double scaleX;

  /// Vertical scale of the spawn geometry, negative to mirror.
  final double scaleY;

  /// Moves each spawn point by up to this many px in x and y (Unity's
  /// Randomize Position).
  final double randomizePosition;

  /// Creates a shared transform for spawn geometry.
  const PdEmissionShape({
    this.randomizeDirection = 0,
    this.offset = Offset.zero,
    this.rotation = 0,
    this.scaleX = 1,
    this.scaleY = 1,
    this.randomizePosition = 0,
  });

  /// Generator of the particle being placed (set by [apply]; emission is
  /// single-threaded).
  static Random _active = ParticleUtils.random;
  Random get _random => _active;

  /// Draws the emission outline for debugging.
  void paint(Canvas canvas, Offset center, Paint paint, Size totalSize) {}

  /// Samples a transformed local spawn position and launch direction.
  (Offset position, Offset direction) apply(
    Size totalSize, [
    PdEmitContext? context,
  ]) {
    _active = context?.random ?? ParticleUtils.random;
    final (position, direction) = _sample(totalSize, context);
    var x = position.dx;
    var y = position.dy;
    var dir = _randomize(direction);
    if (randomizePosition > 0) {
      x += (_random.nextDouble() * 2 - 1) * randomizePosition;
      y += (_random.nextDouble() * 2 - 1) * randomizePosition;
    }
    if (scaleX != 1 || scaleY != 1) {
      x *= scaleX;
      y *= scaleY;
      final scaled = ParticleUtils.normalized(
        Offset(dir.dx * scaleX, dir.dy * scaleY),
      );
      if (scaled != Offset.zero) dir = scaled;
    }
    if (rotation != 0) {
      final radians = rotation * pi / 180;
      final c = cos(radians);
      final s = sin(radians);
      final rx = x * c - y * s;
      y = x * s + y * c;
      x = rx;
      dir = Offset(dir.dx * c - dir.dy * s, dir.dx * s + dir.dy * c);
    }
    return (Offset(x + offset.dx, y + offset.dy), dir);
  }

  (Offset, Offset) _sample(Size totalSize, PdEmitContext? context) {
    final position = _position(totalSize);
    return (position, _direction(position));
  }

  Offset _position(Size totalSize) => Offset.zero;

  Offset _direction(Offset position) => ParticleUtils.normalized(position);

  Offset _randomize(Offset direction) {
    if (randomizeDirection <= 0) return direction;
    final angle = _random.nextDouble() * 2 * pi;
    final mixed = Offset.lerp(
      direction,
      Offset(cos(angle), sin(angle)),
      ParticleUtils.clamp01(randomizeDirection),
    )!;
    return ParticleUtils.normalized(mixed);
  }

  /// Dart source that rebuilds this object (only non-default arguments).
  /// Subclasses outside this library have no source form: they get a
  /// placeholder comment instead.
  String toDart() => 'PdEmissionShapePoint() /* unknown shape: $runtimeType */';

  /// The base arguments, leaving out the defaults of [d].
  List<_Arg> _baseArgs(PdEmissionShape d) => [
    _named(
      'randomizeDirection',
      _dDouble(randomizeDirection),
      _dDouble(d.randomizeDirection),
    ),
    _named('offset', _dOffset(offset), _dOffset(d.offset)),
    _named('rotation', _dDouble(rotation), _dDouble(d.rotation)),
    _named('scaleX', _dDouble(scaleX), _dDouble(d.scaleX)),
    _named('scaleY', _dDouble(scaleY), _dDouble(d.scaleY)),
    _named(
      'randomizePosition',
      _dDouble(randomizePosition),
      _dDouble(d.randomizePosition),
    ),
  ];
}

/// Which part of a rectangle emits.
enum PdEmitFrom {
  /// Samples throughout the interior.
  area,

  /// Samples only along the boundary.
  edge,
}

/// How [PdEmissionShapeCircle] picks a spot on its arc (Unity's Arc Mode).
enum PdArcMode {
  /// Anywhere on the arc.
  random,

  /// Sweeps around the arc, [PdEmissionShapeCircle.arcSpeed] times per
  /// second.
  loop,

  /// Sweeps back and forth.
  pingPong,

  /// Spreads each burst evenly over the arc.
  burstSpread,
}

/// Spawns particles at a single point.
class PdEmissionShapePoint extends PdEmissionShape {
  /// Creates a point emitter with random launch directions.
  const PdEmissionShapePoint({
    super.randomizeDirection,
    super.offset,
    super.rotation,
    super.scaleX,
    super.scaleY,
    super.randomizePosition,
  });

  @override
  Offset _direction(Offset position) {
    // Random angle: a random point in a square biases toward the diagonals.
    final angle = _random.nextDouble() * 2 * pi;
    return Offset(cos(angle), sin(angle));
  }

  @override
  void paint(Canvas canvas, Offset center, Paint paint, Size totalSize) {
    paint.strokeWidth = 3;
    canvas.drawCircle(center, 2, paint);
  }

  @override
  String toDart() {
    const d = PdEmissionShapePoint();
    return _dCall('PdEmissionShapePoint', _baseArgs(d));
  }
}

/// Circle, ring or arc, emitting outward.
class PdEmissionShapeCircle extends PdEmissionShape {
  /// Outer radius in logical pixels.
  final double radius;

  /// Use half the widget's shortest side as the radius.
  final bool fitRect;

  /// Emitting band from the edge inward: 0 = only the edge, 1 = the whole
  /// area.
  final double radiusThickness;

  /// Arc in degrees (360 = full circle).
  final double arc;

  /// Where the arc is centered, in degrees clockwise from "up".
  final double arcRotation;

  /// How successive particles sample the arc.
  final PdArcMode arcMode;

  /// Sweeps per second for [PdArcMode.loop] and [PdArcMode.pingPong].
  final double arcSpeed;

  /// Snaps spots to steps of this fraction of the arc (0 = continuous;
  /// 0.25 = only 0, 25, 50, 75 and 100%).
  final double arcSpread;

  /// Creates a circular emitter with a configurable arc.
  const PdEmissionShapeCircle({
    this.radius = 50,
    this.fitRect = false,
    this.radiusThickness = 1,
    this.arc = 360,
    this.arcRotation = 0,
    this.arcMode = PdArcMode.random,
    this.arcSpeed = 1,
    this.arcSpread = 0,
    super.randomizeDirection,
    super.offset,
    super.rotation,
    super.scaleX,
    super.scaleY,
    super.randomizePosition,
  });

  double _radius(Size totalSize) =>
      fitRect ? min(totalSize.width, totalSize.height) / 2 : radius;

  /// 0..1 along the arc for the particle being born.
  double _arcPosition(PdEmitContext? context) {
    final time = context?.time ?? 0;
    var u = switch (arcMode) {
      PdArcMode.random => _random.nextDouble(),
      PdArcMode.loop => _fract(time * arcSpeed),
      PdArcMode.pingPong => 1 - (_fract(time * arcSpeed / 2) * 2 - 1).abs(),
      PdArcMode.burstSpread => _spread(context),
    };
    if (arcSpread > 0) u = (u / arcSpread).floorToDouble() * arcSpread;
    return ParticleUtils.clamp01(u);
  }

  double _spread(PdEmitContext? context) {
    final count = context?.count ?? 1;
    final index = context?.index ?? 0;
    // A full circle would put the first and last particle on the same spot.
    if (arc >= 360) return count <= 0 ? 0 : index / count;
    return count <= 1 ? 0.5 : index / (count - 1);
  }

  static double _fract(double x) => x - x.floorToDouble();

  @override
  (Offset, Offset) _sample(Size totalSize, PdEmitContext? context) {
    final outer = _radius(totalSize);
    final inner = outer * (1 - ParticleUtils.clamp01(radiusThickness));
    // Uniform over the ring's area.
    final r = sqrt(
      inner * inner + _random.nextDouble() * (outer * outer - inner * inner),
    );
    final degrees = -90 + arcRotation - arc / 2 + _arcPosition(context) * arc;
    final angle = degrees * pi / 180;
    final direction = Offset(cos(angle), sin(angle));
    return (direction * r, direction);
  }

  @override
  void paint(Canvas canvas, Offset center, Paint paint, Size totalSize) {
    final r = _radius(totalSize);
    if (arc >= 360) {
      canvas.drawCircle(center, r, paint);
      return;
    }
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      (-90 + arcRotation - arc / 2) * pi / 180,
      arc * pi / 180,
      true,
      paint,
    );
  }

  @override
  String toDart() {
    const d = PdEmissionShapeCircle();
    return _dCall('PdEmissionShapeCircle', [
      _named('radius', _dDouble(radius), _dDouble(d.radius)),
      _named('fitRect', '$fitRect', '${d.fitRect}'),
      _named(
        'radiusThickness',
        _dDouble(radiusThickness),
        _dDouble(d.radiusThickness),
      ),
      _named('arc', _dDouble(arc), _dDouble(d.arc)),
      _named('arcRotation', _dDouble(arcRotation), _dDouble(d.arcRotation)),
      _named('arcMode', _dEnum(arcMode), _dEnum(d.arcMode)),
      _named('arcSpeed', _dDouble(arcSpeed), _dDouble(d.arcSpeed)),
      _named('arcSpread', _dDouble(arcSpread), _dDouble(d.arcSpread)),
      ..._baseArgs(d),
    ]);
  }
}

/// Unity's Sphere / Hemisphere shapes, seen through the screen: particles
/// are born in a ball (or its shell, [radiusThickness] 0) and leave along
/// a random 3D direction from its center. Only the screen-plane part of
/// that direction shows, so each particle's start speed is scaled by its
/// length (a uniform 3D direction has a uniform depth component): a burst
/// fills a disc instead of drawing a ring.
///
/// [hemisphere]: Unity's hemisphere points along its local +Z (toward the
/// camera when untilted), so on screen it looks like the full sphere; kept
/// for the converter and the editor.
class PdEmissionShapeSphere extends PdEmissionShape {
  /// Outer radius in logical pixels.
  final double radius;

  /// Emitting band from the surface inward: 0 = only the shell, 1 = the
  /// whole volume.
  final double radiusThickness;

  /// Whether to restrict sampling to a hemisphere.
  final bool hemisphere;

  /// Creates a projected spherical emitter.
  const PdEmissionShapeSphere({
    this.radius = 50,
    this.radiusThickness = 1,
    this.hemisphere = false,
    super.randomizeDirection,
    super.offset,
    super.rotation,
    super.scaleX,
    super.scaleY,
    super.randomizePosition,
  });

  @override
  (Offset, Offset) _sample(Size totalSize, PdEmitContext? context) {
    // Uniform direction on the sphere: uniform z, uniform angle around it.
    var z = _random.nextDouble() * 2 - 1;
    if (hemisphere) z = z.abs();
    final planar = sqrt(max(0.0, 1 - z * z));
    final angle = _random.nextDouble() * 2 * pi;
    final dx = cos(angle) * planar;
    final dy = sin(angle) * planar;
    // Uniform over the shell's volume.
    final inner = 1 - ParticleUtils.clamp01(radiusThickness);
    final u =
        inner * inner * inner +
        _random.nextDouble() * (1 - inner * inner * inner);
    final r = radius * pow(u, 1 / 3).toDouble();
    context?.speedScale = planar;
    final direction = planar > 1e-9
        ? Offset(dx / planar, dy / planar)
        : const Offset(0, -1);
    return (Offset(dx * r, dy * r), direction);
  }

  @override
  void paint(Canvas canvas, Offset center, Paint paint, Size totalSize) {
    canvas.drawCircle(center, radius, paint);
  }

  @override
  String toDart() {
    const d = PdEmissionShapeSphere();
    return _dCall('PdEmissionShapeSphere', [
      _named('radius', _dDouble(radius), _dDouble(d.radius)),
      _named(
        'radiusThickness',
        _dDouble(radiusThickness),
        _dDouble(d.radiusThickness),
      ),
      _named('hemisphere', '$hemisphere', '${d.hemisphere}'),
      ..._baseArgs(d),
    ]);
  }
}

/// Samples a rectangular area or its perimeter.
class PdEmissionShapeRectangle extends PdEmissionShape {
  /// Dimensions of the rectangular spawn region.
  final Size size;

  /// Use the widget's size.
  final bool fitRect;

  /// Region of the rectangle to sample.
  final PdEmitFrom emitFrom;

  /// Creates a rectangular spawn region.
  const PdEmissionShapeRectangle({
    this.size = const Size(100, 100),
    this.fitRect = false,
    this.emitFrom = PdEmitFrom.area,
    super.randomizeDirection,
    super.offset,
    super.rotation,
    super.scaleX,
    super.scaleY,
    super.randomizePosition,
  });

  @override
  Offset _position(Size totalSize) {
    final toUseSize = fitRect ? totalSize : size;
    return emitFrom == PdEmitFrom.area
        ? _applyOnSurface(toUseSize)
        : _applyOnBounds(toUseSize);
  }

  Offset _applyOnSurface(Size size) {
    final x = _random.nextDouble() * size.width - size.width / 2;
    final y = _random.nextDouble() * size.height - size.height / 2;
    return Offset(x, y);
  }

  Offset _applyOnBounds(Size size) {
    // Pick a point along the perimeter so longer edges get proportionally
    // more particles.
    final w = size.width;
    final h = size.height;
    final perimeter = 2 * (w + h);
    if (perimeter <= 0) return Offset.zero;
    final d = _random.nextDouble() * perimeter;
    double x, y;
    if (d < w) {
      x = d; // Top edge
      y = 0;
    } else if (d < w + h) {
      x = w; // Right edge
      y = d - w;
    } else if (d < 2 * w + h) {
      x = w - (d - w - h); // Bottom edge
      y = h;
    } else {
      x = 0; // Left edge
      y = h - (d - 2 * w - h);
    }
    return Offset(x - w / 2, y - h / 2);
  }

  @override
  void paint(Canvas canvas, Offset center, Paint paint, Size totalSize) {
    final toUseSize = fitRect ? totalSize : size;
    canvas.drawRect(
      Rect.fromCenter(
        center: center,
        width: toUseSize.width,
        height: toUseSize.height,
      ),
      paint,
    );
  }

  @override
  String toDart() {
    const d = PdEmissionShapeRectangle();
    return _dCall('PdEmissionShapeRectangle', [
      _named('size', _dSize(size), _dSize(d.size)),
      _named('fitRect', '$fitRect', '${d.fitRect}'),
      _named('emitFrom', _dEnum(emitFrom), _dEnum(d.emitFrom)),
      ..._baseArgs(d),
    ]);
  }
}

/// A horizontal line emitting upward.
class PdEmissionShapeLine extends PdEmissionShape {
  /// Span of the emission line in logical pixels.
  final double length;

  /// Use the widget's width.
  final bool fitRect;

  /// Creates a line of spawn positions.
  const PdEmissionShapeLine({
    this.length = 100,
    this.fitRect = false,
    super.randomizeDirection,
    super.offset,
    super.rotation,
    super.scaleX,
    super.scaleY,
    super.randomizePosition,
  });

  @override
  Offset _direction(Offset position) => const Offset(0, -1);

  @override
  Offset _position(Size totalSize) {
    final toUseLength = fitRect ? totalSize.width : length;
    final x = _random.nextDouble() * toUseLength - toUseLength / 2;
    return Offset(x, 0);
  }

  @override
  void paint(Canvas canvas, Offset center, Paint paint, Size totalSize) {
    final toUseLength = fitRect ? totalSize.width : length;
    final mid = Offset(toUseLength / 2, 0);
    canvas.drawLine(center - mid, center + mid, paint);
  }

  @override
  String toDart() {
    const d = PdEmissionShapeLine();
    return _dCall('PdEmissionShapeLine', [
      _named('length', _dDouble(length), _dDouble(d.length)),
      _named('fitRect', '$fitRect', '${d.fitRect}'),
      ..._baseArgs(d),
    ]);
  }
}

/// A cone from the center, [angle] degrees wide, pointing up.
class PdEmissionShapeDirectional extends PdEmissionShape {
  /// Full opening angle of the cone in degrees.
  final double angle;

  /// Half-width of the cone's base, in px (Unity's cone Radius): particles
  /// start along the base and fan out by where they start.
  final double radius;

  /// Creates a cone of launch directions.
  const PdEmissionShapeDirectional({
    this.angle = 45,
    this.radius = 0,
    super.randomizeDirection,
    super.offset,
    super.rotation,
    super.scaleX,
    super.scaleY,
    super.randomizePosition,
  });

  @override
  Offset _direction(Offset position) {
    final randomAngle = _random.nextDouble() * angle - (angle / 2);
    final radiansAngle = _toRadians(randomAngle - 90);
    return Offset(cos(radiansAngle), sin(radiansAngle));
  }

  @override
  (Offset, Offset) _sample(Size totalSize, PdEmitContext? context) {
    if (radius <= 0) return super._sample(totalSize, context);
    final u = _random.nextDouble() * 2 - 1;
    final radians = (u * angle / 2 - 90) * pi / 180;
    return (Offset(u * radius, 0), Offset(cos(radians), sin(radians)));
  }

  @override
  void paint(Canvas canvas, Offset center, Paint paint, Size totalSize) {
    const double length = 100;
    final centerX = center.dx;
    final centerY = center.dy;
    final halfAngle = angle / 2;
    final startAngle = _toRadians(-90 - halfAngle);
    final sweepAngle = _toRadians(halfAngle) * 2;
    if (radius > 0) {
      // The base spans the emitting line; both edges leave from its ends.
      final leftX = centerX - radius;
      final rightX = centerX + radius;
      final endAngle = startAngle + sweepAngle;
      final path = Path()
        ..moveTo(leftX, centerY)
        ..lineTo(rightX, centerY)
        ..moveTo(leftX, centerY)
        ..lineTo(
          leftX + cos(startAngle) * length,
          centerY + sin(startAngle) * length,
        )
        ..moveTo(rightX, centerY)
        ..lineTo(
          rightX + cos(endAngle) * length,
          centerY + sin(endAngle) * length,
        );
      canvas.drawPath(path, paint);
      return;
    }
    final rect = Rect.fromCircle(
      center: Offset(centerX, centerY),
      radius: length,
    );
    canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
    final path = Path()
      ..moveTo(centerX, centerY)
      ..lineTo(
        centerX + cos(startAngle) * length,
        centerY + sin(startAngle) * length,
      )
      ..moveTo(
        centerX + cos(startAngle + sweepAngle) * length,
        centerY + sin(startAngle + sweepAngle) * length,
      )
      ..lineTo(centerX, centerY);
    canvas.drawPath(path, paint);
  }

  double _toRadians(double degrees) => degrees * (pi / 180);

  @override
  String toDart() {
    const d = PdEmissionShapeDirectional();
    return _dCall('PdEmissionShapeDirectional', [
      _named('angle', _dDouble(angle), _dDouble(d.angle)),
      _named('radius', _dDouble(radius), _dDouble(d.radius)),
      ..._baseArgs(d),
    ]);
  }
}

/// Draws the spawn region of a particle system.
class EmissionDebugPainter extends CustomPainter {
  /// System whose spawn geometry is outlined.
  final ParticleData particle;

  /// Layout dimensions used to resolve the spawn geometry.
  final Size totalSize;

  /// Creates a painter for one emission region.
  const EmissionDebugPainter({required this.particle, required this.totalSize});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xff6FFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final center = size.center(Offset.zero);
    final shape = particle.emission.shape;
    canvas
      ..save()
      ..translate(center.dx + shape.offset.dx, center.dy + shape.offset.dy)
      ..rotate(shape.rotation * pi / 180)
      ..scale(shape.scaleX, shape.scaleY);
    shape.paint(canvas, Offset.zero, paint, totalSize);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
