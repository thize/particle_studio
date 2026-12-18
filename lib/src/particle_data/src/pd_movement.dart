part of particle_studio;

/// Velocity, forces and procedural motion for a particle system.
class PdMovement {
  /// Pulls particles toward a target (a widget or a point).
  final PdMovementAttractor? attractor;

  /// Extra velocity in px/s (screen coordinates: +y is down).
  final PVec2? velocity;

  /// Gravity in px/s² (positive pulls down the screen).
  final PNum? gravity;

  /// Orbit around the emitter center, in degrees per second.
  final PNum? vortex;

  /// Turbulence: each particle drifts along its own smooth random path.
  final PdMovementNoise? noise;

  /// Air resistance in 1/s: velocity decays by e^(-drag·t) (terminal speed
  /// under gravity = gravity / drag).
  final PNum? drag;

  /// Caps the speed (Unity's Limit Velocity over Lifetime).
  final PdLimitVelocity? limitVelocity;

  /// Constant force in px/s² (screen coordinates, +y down), like a wind
  /// (Unity's Force over Lifetime).
  final PVec2? force;

  /// Speed in px/s away from the emitter center (negative pulls inward;
  /// Unity's Radial velocity).
  final PNum? radial;

  /// Creates a motion model from optional forces and constraints.
  const PdMovement({
    this.attractor,
    this.velocity,
    this.gravity,
    this.vortex,
    this.noise,
    this.drag,
    this.limitVelocity,
    this.force,
    this.radial,
  });

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() {
    return _dCall('PdMovement', [
      if (attractor != null && attractor!.targetKey == null)
        _Arg.named(
          'attractor',
          'PdMovementAttractor.fixed(${_dOffset(attractor!.targetOffset!)}, lerp: ${attractor!.lerp.toDart()})',
        )
      else if (attractor != null)
        _Arg.comment(
          'attractor: PdMovementAttractor needs a BuildContext; '
          'set it in code',
        ),
      _Arg.named('velocity', velocity?.toDart()),
      _Arg.named('gravity', gravity?.toDart()),
      _Arg.named('vortex', vortex?.toDart()),
      _Arg.named('noise', noise?.toDart()),
      _Arg.named('drag', drag?.toDart()),
      _Arg.named('limitVelocity', limitVelocity?.toDart()),
      _Arg.named('force', force?.toDart()),
      _Arg.named('radial', radial?.toDart()),
    ]);
  }

  /// A copy with the given fields replaced (nullable fields can't be cleared
  /// this way; build a new object for that).
  PdMovement copyWith({
    PdMovementAttractor? attractor,
    PVec2? velocity,
    PNum? gravity,
    PNum? vortex,
    PdMovementNoise? noise,
    PNum? drag,
    PdLimitVelocity? limitVelocity,
    PVec2? force,
    PNum? radial,
  }) {
    return PdMovement(
      attractor: attractor ?? this.attractor,
      velocity: velocity ?? this.velocity,
      gravity: gravity ?? this.gravity,
      vortex: vortex ?? this.vortex,
      noise: noise ?? this.noise,
      drag: drag ?? this.drag,
      limitVelocity: limitVelocity ?? this.limitVelocity,
      force: force ?? this.force,
      radial: radial ?? this.radial,
    );
  }
}

/// Unity's Limit Velocity over Lifetime: speed above [limit] is removed.
class PdLimitVelocity {
  /// Speed limit in px/s; can change over the lifetime.
  final PNum limit;

  /// Fraction (0..1) of the excess speed removed: 1 clamps at once, lower
  /// values slow particles down gradually.
  final double dampen;

  /// How many times a second [dampen] is applied. Unity applies it once per
  /// rendered frame, so the same config slows particles more at higher
  /// frame rates; this fixes the rate (30 = a 30 fps game).
  final double frameRate;

  /// Unity's Drag (in this module): linear drag in 1/s, applied to the
  /// whole velocity whether or not it is over the limit.
  final PNum? drag;

  /// Scales [drag] by the particle's size (in Unity units: px / 100).
  final bool multiplyDragBySize;

  /// Scales [drag] by the particle's speed (in Unity units: px/s / 100),
  /// which makes it quadratic.
  final bool multiplyDragByVelocity;

  /// Creates a speed limit with damping and optional drag.
  const PdLimitVelocity({
    required this.limit,
    this.dampen = 1,
    this.frameRate = 30,
    this.drag,
    this.multiplyDragBySize = false,
    this.multiplyDragByVelocity = false,
  });

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() {
    const d = PdLimitVelocity(limit: PNum.constant(0));
    return _dCall('PdLimitVelocity', [
      _Arg.named('limit', limit.toDart()),
      _named('dampen', _dDouble(dampen), _dDouble(d.dampen)),
      _named('frameRate', _dDouble(frameRate), _dDouble(d.frameRate)),
      _Arg.named('drag', drag?.toDart()),
      _named(
        'multiplyDragBySize',
        '$multiplyDragBySize',
        '${d.multiplyDragBySize}',
      ),
      _named(
        'multiplyDragByVelocity',
        '$multiplyDragByVelocity',
        '${d.multiplyDragByVelocity}',
      ),
    ]);
  }

  /// A copy with the given fields replaced (nullable fields can't be cleared
  /// this way; build a new object for that).
  PdLimitVelocity copyWith({
    PNum? limit,
    double? dampen,
    double? frameRate,
    PNum? drag,
    bool? multiplyDragBySize,
    bool? multiplyDragByVelocity,
  }) {
    return PdLimitVelocity(
      limit: limit ?? this.limit,
      dampen: dampen ?? this.dampen,
      frameRate: frameRate ?? this.frameRate,
      drag: drag ?? this.drag,
      multiplyDragBySize: multiplyDragBySize ?? this.multiplyDragBySize,
      multiplyDragByVelocity:
          multiplyDragByVelocity ?? this.multiplyDragByVelocity,
    );
  }
}

/// Pulls particles toward a fixed position or a widget target.
class PdMovementAttractor {
  /// Context for resolving the target in overlay coordinates.
  final BuildContext? context;

  /// Identifies the widget to attract particles toward.
  final GlobalKey? targetKey;

  /// Explicit attraction point when targeting a position.
  final Offset? targetOffset;

  /// How far each particle is pulled onto the target over its lifetime:
  /// 0 = free movement, 1 = on the target. Usually `PNum.tween(0, 1, curve:)`.
  final PNum lerp;

  /// Creates an attractor resolved relative to a widget tree.
  const PdMovementAttractor({
    required BuildContext this.context,
    required this.lerp,
    this.targetKey,
    this.targetOffset,
  }) : assert(targetKey != null || targetOffset != null);

  /// A fixed overlay position that can be saved without a widget reference.
  const PdMovementAttractor.fixed(Offset point, {required this.lerp})
    : targetOffset = point,
      context = null,
      targetKey = null;

  /// Target center in root-overlay coordinates.
  Offset target() {
    final key = targetKey;
    if (key == null) return targetOffset ?? Offset.zero;
    final (Offset offset, Size size) = ParticleUtils.getOffsetAndSizefromKey(
      key,
      context!,
    );
    return Offset(offset.dx + size.width / 2, offset.dy + size.height / 2);
  }
}

/// Unity's Noise module: a smooth 2D noise field (Perlin, with octaves)
/// that particles drift through. Nearby particles move alike, and the field
/// can scroll over time.
class PdMovementNoise {
  /// Drift speed in px/s at full noise (X, or both axes); can change over
  /// the lifetime.
  final PNum strength;

  /// Separate Y strength (Unity's Separate Axes); null uses [strength].
  final PNum? strengthY;

  /// Field features per 100 px: low = wide smooth swirls, high = jitter.
  final double frequency;

  /// How fast the field scrolls, in noise units per second (0 = static).
  final double scrollSpeed;

  /// Makes the strength proportional to [frequency] (Unity's Damping).
  final bool damping;

  /// Noise layers (1..4), each [octaveScale] times finer and
  /// [octaveMultiplier] times weaker.
  final int octaves;

  /// Amplitude multiplier between successive noise octaves.
  final double octaveMultiplier;

  /// Frequency multiplier between successive noise octaves.
  final double octaveScale;

  /// Remaps the noise: evaluated with t = (noise + 1) / 2, returns the new
  /// value (-1..1).
  final PNum? remap;

  /// How much the noise moves particles (1 = [strength] px/s).
  final double positionAmount;

  /// Spin in degrees per second at full noise.
  final double rotationAmount;

  /// Size change at full noise (0.5 = ±50%).
  final double sizeAmount;

  /// Creates a procedural field with configurable noise octaves.
  const PdMovementNoise({
    this.strength = const PNum.constant(30),
    this.strengthY,
    this.frequency = 0.5,
    this.scrollSpeed = 0,
    this.damping = false,
    this.octaves = 1,
    this.octaveMultiplier = 0.5,
    this.octaveScale = 2,
    this.remap,
    this.positionAmount = 1,
    this.rotationAmount = 0,
    this.sizeAmount = 0,
  });

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() {
    const d = PdMovementNoise();
    return _dCall('PdMovementNoise', [
      _named('strength', strength.toDart(), d.strength.toDart()),
      _Arg.named('strengthY', strengthY?.toDart()),
      _named('frequency', _dDouble(frequency), _dDouble(d.frequency)),
      _named('scrollSpeed', _dDouble(scrollSpeed), _dDouble(d.scrollSpeed)),
      _named('damping', '$damping', '${d.damping}'),
      _named('octaves', '$octaves', '${d.octaves}'),
      _named(
        'octaveMultiplier',
        _dDouble(octaveMultiplier),
        _dDouble(d.octaveMultiplier),
      ),
      _named('octaveScale', _dDouble(octaveScale), _dDouble(d.octaveScale)),
      _Arg.named('remap', remap?.toDart()),
      _named(
        'positionAmount',
        _dDouble(positionAmount),
        _dDouble(d.positionAmount),
      ),
      _named(
        'rotationAmount',
        _dDouble(rotationAmount),
        _dDouble(d.rotationAmount),
      ),
      _named('sizeAmount', _dDouble(sizeAmount), _dDouble(d.sizeAmount)),
    ]);
  }

  /// A copy with the given fields replaced (nullable fields can't be cleared
  /// this way; build a new object for that).
  PdMovementNoise copyWith({
    PNum? strength,
    PNum? strengthY,
    double? frequency,
    double? scrollSpeed,
    bool? damping,
    int? octaves,
    double? octaveMultiplier,
    double? octaveScale,
    PNum? remap,
    double? positionAmount,
    double? rotationAmount,
    double? sizeAmount,
  }) {
    return PdMovementNoise(
      strength: strength ?? this.strength,
      strengthY: strengthY ?? this.strengthY,
      frequency: frequency ?? this.frequency,
      scrollSpeed: scrollSpeed ?? this.scrollSpeed,
      damping: damping ?? this.damping,
      octaves: octaves ?? this.octaves,
      octaveMultiplier: octaveMultiplier ?? this.octaveMultiplier,
      octaveScale: octaveScale ?? this.octaveScale,
      remap: remap ?? this.remap,
      positionAmount: positionAmount ?? this.positionAmount,
      rotationAmount: rotationAmount ?? this.rotationAmount,
      sizeAmount: sizeAmount ?? this.sizeAmount,
    );
  }

  /// Noise (about -1..1) at local point ([x], [y]) and [time] seconds, on
  /// one of several independent [channel]s.
  double sample(double x, double y, double time, int channel) {
    final scroll = time * scrollSpeed;
    final scale = frequency / 100;
    final value = ParticleUtils.fbm2(
      x * scale + scroll + channel * 31.7,
      y * scale + scroll + channel * 17.3,
      max(1, octaves),
      octaveMultiplier,
      octaveScale,
    );
    final remap = this.remap;
    return remap == null ? value : remap.eval((value + 1) / 2, 0);
  }
}
