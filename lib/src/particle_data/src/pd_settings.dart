part of particle_studio;

/// How particles are composited over what is behind them.
enum ParticleBlend {
  /// Regular alpha blending.
  normal,

  /// Colors add up (glows, sparkles, fire).
  additive,

  /// Darkens: multiplies what is behind (shadows, soot).
  multiply,

  /// Lightens softly, never past white.
  screen,
}

/// Where particles live once emitted.
enum ParticleSpace {
  /// They move with the widget.
  local,

  /// They stay where they were born when the widget moves (trails behind
  /// moving emitters).
  world,
}

/// What happens when [PdSettings.maxParticles] is reached (Unity's Ring
/// Buffer Mode).
enum ParticleRingBuffer {
  /// New particles are skipped while the system is full.
  disabled,

  /// Particles stay frozen at the end of their life until a new one
  /// replaces the oldest.
  pauseUntilReplaced,

  /// Particles replay their lifetime until a new one replaces the oldest.
  loopUntilReplaced,
}

/// Unity's Color / Size / Rotation by Speed: curves evaluated with t = the
/// particle's speed mapped from [minSpeed]..[maxSpeed] (px/s) to 0..1.
class PdBySpeed {
  /// Speed mapped to the start of the curve.
  final double minSpeed;

  /// Speed mapped to the end of the curve.
  final double maxSpeed;

  /// Multiplies the color.
  final PColor? color;

  /// Multiplies the size (X, or both axes when [sizeY] is null).
  final PNum? size;

  /// Separate Y multiplier.
  final PNum? sizeY;

  /// Adds spin, in degrees per second.
  final PNum? rotation;

  /// Creates a mapping from speed to appearance.
  const PdBySpeed({
    this.minSpeed = 0,
    this.maxSpeed = 1000,
    this.color,
    this.size,
    this.sizeY,
    this.rotation,
  });

  /// [speed] (px/s) mapped to 0..1 over the speed range.
  double speedT(double speed) {
    if (maxSpeed <= minSpeed) return speed >= maxSpeed ? 1 : 0;
    return ParticleUtils.clamp01((speed - minSpeed) / (maxSpeed - minSpeed));
  }

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() {
    const d = PdBySpeed();
    return _dCall('PdBySpeed', [
      _named('minSpeed', _dDouble(minSpeed), _dDouble(d.minSpeed)),
      _named('maxSpeed', _dDouble(maxSpeed), _dDouble(d.maxSpeed)),
      _Arg.named('color', color?.toDart()),
      _Arg.named('size', size?.toDart()),
      _Arg.named('sizeY', sizeY?.toDart()),
      _Arg.named('rotation', rotation?.toDart()),
    ]);
  }

  /// A copy with the given fields replaced (nullable fields can't be cleared
  /// this way; build a new object for that).
  PdBySpeed copyWith({
    double? minSpeed,
    double? maxSpeed,
    PColor? color,
    PNum? size,
    PNum? sizeY,
    PNum? rotation,
  }) {
    return PdBySpeed(
      minSpeed: minSpeed ?? this.minSpeed,
      maxSpeed: maxSpeed ?? this.maxSpeed,
      color: color ?? this.color,
      size: size ?? this.size,
      sizeY: sizeY ?? this.sizeY,
      rotation: rotation ?? this.rotation,
    );
  }
}

/// Unity's 3D rotation of a flat particle (Start Rotation X/Y with
/// 3D Start Rotation, Rotation over Lifetime X/Y with Separate Axes),
/// projected on the screen: the quad turns out of the screen plane and is
/// drawn as the parallelogram it projects to (e.g. confetti flipping).
///
/// Angles follow Unity: degrees around Unity's X (right) and Y (up) axes,
/// applied with the particle's Z rotation in Unity's order (Z, X, Y). The
/// particle's own Z rotation stays [PdSettings.startRotation] /
/// [PdSettings.angularVelocity] (clockwise on screen).
class PdRotation3D {
  /// Start rotation around X / Y, in degrees.
  final PNum startX;

  /// Initial rotation about the vertical axis in degrees.
  final PNum startY;

  /// Spin around X / Y, in degrees per second.
  final PNum angularX;

  /// Angular velocity about the vertical axis in degrees per second.
  final PNum angularY;

  /// Tilt of the system itself, in degrees around Unity's X / Y (render
  /// alignment Local with a rotated transform): e.g. -90 around X lays the
  /// particles flat, seen edge-on until they turn.
  final double alignX;

  /// System tilt around the vertical axis in degrees.
  final double alignY;

  /// Share of each side still drawn when it is seen edge-on (0 = a flat
  /// quad vanishes; meshes with depth, like a twisted confetti strip, never
  /// fully do).
  final double thickness;

  /// Creates a rotation model for projected sprites.
  const PdRotation3D({
    this.startX = const PNum.constant(0),
    this.startY = const PNum.constant(0),
    this.angularX = const PNum.constant(0),
    this.angularY = const PNum.constant(0),
    this.alignX = 0,
    this.alignY = 0,
    this.thickness = 0,
  });

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() {
    const d = PdRotation3D();
    return _dCall('PdRotation3D', [
      _named('startX', startX.toDart(), d.startX.toDart()),
      _named('startY', startY.toDart(), d.startY.toDart()),
      _named('angularX', angularX.toDart(), d.angularX.toDart()),
      _named('angularY', angularY.toDart(), d.angularY.toDart()),
      _named('alignX', _dDouble(alignX), _dDouble(d.alignX)),
      _named('alignY', _dDouble(alignY), _dDouble(d.alignY)),
      _named('thickness', _dDouble(thickness), _dDouble(d.thickness)),
    ]);
  }

  /// A copy with the given fields replaced.
  PdRotation3D copyWith({
    PNum? startX,
    PNum? startY,
    PNum? angularX,
    PNum? angularY,
    double? alignX,
    double? alignY,
    double? thickness,
  }) {
    return PdRotation3D(
      startX: startX ?? this.startX,
      startY: startY ?? this.startY,
      angularX: angularX ?? this.angularX,
      angularY: angularY ?? this.angularY,
      alignX: alignX ?? this.alignX,
      alignY: alignY ?? this.alignY,
      thickness: thickness ?? this.thickness,
    );
  }
}

/// Main + "over lifetime" modules of Unity's Particle System. Start values
/// are drawn once per particle; the `...OverLifetime` values are evaluated
/// every frame over the normalized lifetime and multiply the start value
/// (rotation adds to it).
class PdSettings {
  /// Sprite (texture and optional sprite-sheet tiles).
  final PdShape shape;

  /// Loop duration, delays and particle lifetimes.
  final PdsTime time;

  /// Initial speed along the emission direction, in px/s.
  final PNum startSpeed;

  /// Multiplies [startSpeed] over the lifetime.
  final PNum speedOverLifetime;

  /// Initial size, in px (`PSize(width, height)` for separate axes).
  final PSize startSize;

  /// Multiplies [startSize] over the lifetime (X, or both axes when
  /// [sizeOverLifetimeY] is null).
  final PNum sizeOverLifetime;

  /// Separate Y multiplier over the lifetime (Unity's Separate Axes).
  final PNum? sizeOverLifetimeY;

  /// Initial rotation, in degrees.
  final PNum startRotation;

  /// Rotation added over the lifetime, in degrees (an absolute offset:
  /// `PNum.tween(0, 720)` spins two full turns along its curve).
  final PNum rotationOverLifetime;

  /// Spin speed in degrees per second, integrated over time.
  final PNum angularVelocity;

  /// Initial color; multiplies the texture.
  final PColor startColor;

  /// Multiplied with [startColor] over the lifetime (tints, fade-outs).
  final PColor? colorOverLifetime;

  /// Color, size and rotation driven by the particle's speed.
  final PdBySpeed? bySpeed;

  /// Compositing mode for overlapping sprites.
  final ParticleBlend blend;

  /// Particles alive at once; emission skips particles over the cap.
  final int maxParticles;

  /// Ring buffer mode: when full, the oldest particles are replaced instead of
  /// skipping new ones.
  final ParticleRingBuffer ringBuffer;

  /// Coordinate space used as the emitter moves.
  final ParticleSpace simulationSpace;

  /// Sprite ordering, stretching and filtering options.
  final PdRenderer renderer;

  /// Optional ribbon drawn behind moving particles.
  final PdTrail? trail;

  /// Turns each particle to face where it is moving (sprites drawn pointing
  /// up); adds to the other rotations.
  final bool alignToDirection;

  /// Fixed seed: the system plays exactly the same way every time (Unity's
  /// Random Seed with Auto Random Seed off). Null draws new randoms on every
  /// play.
  final int? randomSeed;

  /// Fraction of the emitter's own velocity given to each particle at birth
  /// (Unity's Inherit Velocity, Initial mode). Mostly useful with world
  /// simulation space.
  final PNum? inheritVelocity;

  /// Turns the particles out of the screen plane (see [PdRotation3D]).
  final PdRotation3D? rotation3D;

  /// Share (0..1) of the particles whose rotation (start, over lifetime,
  /// spin; 3D included) goes the other way (Unity's Flip Rotation).
  final double randomizeRotationDirection;

  /// Creates a configuration for timing and appearance.
  const PdSettings({
    this.shape = const PdShapeCircle(),
    this.time = const PdsTime(),
    this.startSpeed = const PNum.constant(200),
    this.speedOverLifetime = const PNum.constant(1),
    this.startSize = const PSize.square(40),
    this.sizeOverLifetime = const PNum.constant(1),
    this.sizeOverLifetimeY,
    this.startRotation = const PNum.constant(0),
    this.rotationOverLifetime = const PNum.constant(0),
    this.angularVelocity = const PNum.constant(0),
    this.startColor = const PColor.solid(Color(0xFFFFFFFF)),
    this.colorOverLifetime,
    this.bySpeed,
    this.blend = ParticleBlend.normal,
    this.maxParticles = 1000,
    this.ringBuffer = ParticleRingBuffer.disabled,
    this.simulationSpace = ParticleSpace.local,
    this.renderer = const PdRenderer(),
    this.trail,
    this.alignToDirection = false,
    this.randomSeed,
    this.inheritVelocity,
    this.rotation3D,
    this.randomizeRotationDirection = 0,
  });

  /// Drawn as textured quads (non-uniform scale) instead of atlas sprites:
  /// needed for stretching, flipping and separate size axes.
  bool get usesQuads =>
      renderer.stretch != null ||
      renderer.flipX > 0 ||
      renderer.flipY > 0 ||
      sizeOverLifetimeY != null ||
      !startSize.isUniform ||
      bySpeed?.sizeY != null ||
      rotation3D != null;

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() {
    const d = PdSettings();
    return _dCall('PdSettings', [
      _named('shape', shape.toDart(), d.shape.toDart()),
      _named('time', time.toDart(), d.time.toDart()),
      _named('startSpeed', startSpeed.toDart(), d.startSpeed.toDart()),
      _named(
        'speedOverLifetime',
        speedOverLifetime.toDart(),
        d.speedOverLifetime.toDart(),
      ),
      _named('startSize', startSize.toDart(), d.startSize.toDart()),
      _named(
        'sizeOverLifetime',
        sizeOverLifetime.toDart(),
        d.sizeOverLifetime.toDart(),
      ),
      _Arg.named('sizeOverLifetimeY', sizeOverLifetimeY?.toDart()),
      _named('startRotation', startRotation.toDart(), d.startRotation.toDart()),
      _named(
        'rotationOverLifetime',
        rotationOverLifetime.toDart(),
        d.rotationOverLifetime.toDart(),
      ),
      _named(
        'angularVelocity',
        angularVelocity.toDart(),
        d.angularVelocity.toDart(),
      ),
      _named('startColor', startColor.toDart(), d.startColor.toDart()),
      _Arg.named('colorOverLifetime', colorOverLifetime?.toDart()),
      _Arg.named('bySpeed', bySpeed?.toDart()),
      _named('blend', _dEnum(blend), _dEnum(d.blend)),
      _named('maxParticles', '$maxParticles', '${d.maxParticles}'),
      _named('ringBuffer', _dEnum(ringBuffer), _dEnum(d.ringBuffer)),
      _named(
        'simulationSpace',
        _dEnum(simulationSpace),
        _dEnum(d.simulationSpace),
      ),
      _named('renderer', renderer.toDart(), d.renderer.toDart()),
      _Arg.named('trail', trail?.toDart()),
      _named('alignToDirection', '$alignToDirection', '${d.alignToDirection}'),
      _Arg.named('randomSeed', randomSeed?.toString()),
      _Arg.named('inheritVelocity', inheritVelocity?.toDart()),
      _Arg.named('rotation3D', rotation3D?.toDart()),
      _named(
        'randomizeRotationDirection',
        _dDouble(randomizeRotationDirection),
        _dDouble(d.randomizeRotationDirection),
      ),
    ]);
  }

  /// A copy with the given fields replaced (nullable fields can't be cleared
  /// this way; build a new object for that).
  PdSettings copyWith({
    PdShape? shape,
    PdsTime? time,
    PNum? startSpeed,
    PNum? speedOverLifetime,
    PSize? startSize,
    PNum? sizeOverLifetime,
    PNum? sizeOverLifetimeY,
    PNum? startRotation,
    PNum? rotationOverLifetime,
    PNum? angularVelocity,
    PColor? startColor,
    PColor? colorOverLifetime,
    PdBySpeed? bySpeed,
    ParticleBlend? blend,
    int? maxParticles,
    ParticleRingBuffer? ringBuffer,
    ParticleSpace? simulationSpace,
    PdRenderer? renderer,
    PdTrail? trail,
    bool? alignToDirection,
    int? randomSeed,
    PNum? inheritVelocity,
    PdRotation3D? rotation3D,
    double? randomizeRotationDirection,
  }) {
    return PdSettings(
      shape: shape ?? this.shape,
      time: time ?? this.time,
      startSpeed: startSpeed ?? this.startSpeed,
      speedOverLifetime: speedOverLifetime ?? this.speedOverLifetime,
      startSize: startSize ?? this.startSize,
      sizeOverLifetime: sizeOverLifetime ?? this.sizeOverLifetime,
      sizeOverLifetimeY: sizeOverLifetimeY ?? this.sizeOverLifetimeY,
      startRotation: startRotation ?? this.startRotation,
      rotationOverLifetime: rotationOverLifetime ?? this.rotationOverLifetime,
      angularVelocity: angularVelocity ?? this.angularVelocity,
      startColor: startColor ?? this.startColor,
      colorOverLifetime: colorOverLifetime ?? this.colorOverLifetime,
      bySpeed: bySpeed ?? this.bySpeed,
      blend: blend ?? this.blend,
      maxParticles: maxParticles ?? this.maxParticles,
      ringBuffer: ringBuffer ?? this.ringBuffer,
      simulationSpace: simulationSpace ?? this.simulationSpace,
      renderer: renderer ?? this.renderer,
      trail: trail ?? this.trail,
      alignToDirection: alignToDirection ?? this.alignToDirection,
      randomSeed: randomSeed ?? this.randomSeed,
      inheritVelocity: inheritVelocity ?? this.inheritVelocity,
      rotation3D: rotation3D ?? this.rotation3D,
      randomizeRotationDirection:
          randomizeRotationDirection ?? this.randomizeRotationDirection,
    );
  }
}

/// Timing of emission loops and individual particle lifetimes.
class PdsTime {
  /// Whether emission repeats after each duration.
  final bool loop;

  /// Starts a looping system as if it had already run one full [duration].
  final bool prewarm;

  /// Wait before the first emission (only once, not every loop).
  final Duration startDelay;

  /// How long the system emits (one loop when [loop] is true).
  final Duration duration;

  /// Particle lifetime, in seconds.
  final PNum lifetime;

  /// Creates a playback schedule and particle lifetime distribution.
  const PdsTime({
    this.loop = true,
    this.prewarm = false,
    this.startDelay = Duration.zero,
    this.duration = const Duration(seconds: 5),
    this.lifetime = const PNum.constant(1),
  });

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() {
    const d = PdsTime();
    return _dCall('PdsTime', [
      _named('loop', '$loop', '${d.loop}'),
      _named('prewarm', '$prewarm', '${d.prewarm}'),
      _named('startDelay', _dDuration(startDelay), _dDuration(d.startDelay)),
      _named('duration', _dDuration(duration), _dDuration(d.duration)),
      _named('lifetime', lifetime.toDart(), d.lifetime.toDart()),
    ]);
  }

  /// A copy with the given fields replaced (nullable fields can't be cleared
  /// this way; build a new object for that).
  PdsTime copyWith({
    bool? loop,
    bool? prewarm,
    Duration? startDelay,
    Duration? duration,
    PNum? lifetime,
  }) {
    return PdsTime(
      loop: loop ?? this.loop,
      prewarm: prewarm ?? this.prewarm,
      startDelay: startDelay ?? this.startDelay,
      duration: duration ?? this.duration,
      lifetime: lifetime ?? this.lifetime,
    );
  }
}
