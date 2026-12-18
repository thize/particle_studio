part of particle_studio;

/// A single particle. Instances are pooled per emitter and re-initialized by
/// [setInitialData], which draws every per-particle random; the configs
/// ([ParticleData]) stay immutable and can be `const`.
class Particle {
  /// Configuration that produced this particle.
  ParticleData data;

  /// Called once when the particle dies; [expired] is false when it was
  /// removed early (ParticleController.kill, widget disposed).
  void Function(bool expired)? onDead;

  /// Simulation owning the particles being drawn.
  ParticleEmitter? emitter;

  /// Rotation of the entire effect in degrees.
  double widgetRotation;

  /// Creates a reusable particle for the supplied system.
  Particle({
    required this.data,
    this.onDead,
    this.emitter,
    this.widgetRotation = 0,
  });

  // One random (0..1) per property, drawn at spawn and stable for the whole
  // life of the particle (Unity's per-particle MinMaxCurve random).
  static const int _rLifetime = 0;
  static const int _rStartSpeed = 1;
  static const int _rSpeedOverLifetime = 2;
  static const int _rStartSize = 3;
  static const int _rSizeOverLifetime = 4;
  static const int _rStartRotation = 5;
  static const int _rRotationOverLifetime = 6;
  static const int _rAngularVelocity = 7;
  static const int _rStartColor = 8;
  static const int _rColorOverLifetime = 9;
  static const int _rGravity = 10;
  static const int _rVelocity = 11;
  static const int _rVortex = 12;
  static const int _rAttractor = 13;
  static const int _rFrame = 14;
  static const int _rNoise = 15;
  static const int _rDrag = 16;
  static const int _rTexture = 17;
  static const int _rTrail = 18;
  static const int _rBySpeed = 19;
  static const int _rLimit = 20;
  static const int _rForce = 21;
  static const int _rRadial = 22;
  static const int _rInherit = 23;
  static const int _rFlip = 24;
  static const int _randomCount = 25;
  final _random = Float64List(_randomCount);

  // Start values, drawn at spawn.
  double _lifetimeMs = 0;
  double _startSpeed = 0;
  double _startWidth = 0;
  double _startHeight = 0;
  double _startRotation = 0;
  int _startColor = 0xFFFFFFFF;

  /// Rotation accumulated from `angularVelocity` (and by-speed / noise
  /// spin), in degrees.
  double _spin = 0;

  /// -1 when this particle's rotation goes the other way
  /// (PdSettings.randomizeRotationDirection), else 1.
  double _rotationSign = 1;

  /// 3D rotation (PdRotation3D): start and accumulated spin around X / Y,
  /// in degrees.
  double _startX = 0;
  double _startY = 0;
  double _spinX = 0;
  double _spinY = 0;

  /// Product of the drag decay so far (1 = no drag).
  double _dragFactor = 1;

  /// Size factor from the noise module (1 = none).
  double _noiseSize = 1;

  /// X size multiplier (size over lifetime, by speed) times the noise size,
  /// before the max size cap; scales the trail width when sizeAffectsWidth.
  double _sizeMultiplier = 1;

  /// Movement direction as a sprite angle (radians, sprite "up" forward).
  double _alignAngle = 0;

  /// Root-overlay position of the emitter origin at spawn (world space).
  Offset _worldOrigin = Offset.zero;

  // Render data, read by ParticleDraw.
  /// Scaled cosine for the atlas transform.
  double scos = 0;

  /// Scaled sine for the atlas transform.
  double ssin = 0;

  /// Horizontal translation for the atlas transform.
  double tx = 0;

  /// Vertical translation for the atlas transform.
  double ty = 0;

  /// Packed ARGB tint for the current frame.
  int colorValue = 0;

  /// Center where the particle is drawn (local coordinates).
  double renderX = 0;

  /// Vertical draw position in local coordinates.
  double renderY = 0;

  /// Drawn rotation in radians and size in px (stretch included).
  double angle = 0;

  /// Rendered sprite width in logical pixels.
  double drawWidth = 0;

  /// Rendered sprite height in logical pixels.
  double drawHeight = 0;

  /// With a 3D rotation: the quad's projected half axes on screen (its
  /// right side and its "up" side), drawn as a parallelogram.
  bool projected3D = false;

  /// The x component of projected sprite axis A.
  double axisAx = 0;

  /// The y component of projected sprite axis A.
  double axisAy = 0;

  /// The x component of projected sprite axis B.
  double axisBx = 0;

  /// The y component of projected sprite axis B.
  double axisBy = 0;

  /// Which of the shape's textures it uses.
  int textureIndex = 0;

  /// Whether this particle was selected to leave a ribbon.
  bool hasTrail = false;

  /// Drawn mirrored (PdRenderer.flipX / flipY).
  bool flipX = false;

  /// Whether the texture is mirrored vertically.
  bool flipY = false;
  final SpriteFrame _sprite = SpriteFrame();

  /// The config's draw, cached at spawn (set in setInitialData).
  ParticleDraw? _draw;
  late _ParticlePlan _plan;

  /// Spawn order within its system.
  int index = 0;

  /// Normalized age: 0 at spawn, 1 at the end of the lifetime.
  double progress = 0;

  /// Local spawn point before motion.
  Offset startPosition = Offset.zero;

  // Integrated position (before the attractor) and drawn position.
  double _px = 0;
  double _py = 0;
  double _nx = 0;
  double _ny = 0;

  /// Start direction (unit vector).
  double _dirX = 0;
  double _dirY = 0;

  /// Velocity from gravity, kept separately so drag decays it.
  double _gvx = 0;
  double _gvy = 0;

  /// Velocity over the last update, in px/s (attractor included).
  double _vx = 0;
  double _vy = 0;

  /// Noise drift of the current update, in px/s.
  double _noiseVx = 0;
  double _noiseVy = 0;
  double _startMs = 0;
  double _nowMs = 0;
  _TrailBuffer? _trail;

  /// Whether this particle has been killed.
  bool isDead = false;

  /// Rolled at birth against PdSubEmitters.probability.
  bool _triggersSubs = true;

  /// Fractional sub-particles owed by each continuous birth sub-emitter.
  List<double>? _subCarry;

  /// Whether normalized lifetime progress has reached one.
  bool get isDone => progress == 1;

  /// Seconds since this particle was emitted.
  double get age => (_nowMs - _startMs) / 1000;

  /// Where it is drawn (local coordinates).
  Offset get position => Offset(renderX, renderY);

  /// Velocity over the last update, in px/s (attractor included).
  Offset get velocity => Offset(_vx, _vy);

  /// Speed over the last update, in px/s.
  double get speed => math.sqrt(_vx * _vx + _vy * _vy);

  /// Source rect of its sprite inside the texture.
  Rect get spriteRect =>
      Rect.fromLTWH(_sprite.left, _sprite.top, _sprite.width, _sprite.height);

  /// Initializes spawn state, including when reusing a pooled particle.
  void setInitialData({
    required num totalElapsedMillis,
    required ParticleEmitter? emitter,
    required double widgetRotation,
    required ParticleData data,
    Offset? origin,
    Offset? worldOrigin,
    int index = 0,
    Random? random,
    Particle? parent,
    Set<PdSubInherit> inherit = const {},
  }) {
    this.emitter = emitter;
    this.widgetRotation = widgetRotation;
    this.data = data;
    _draw = emitter?.particlesDraw[data];
    _plan = _draw?._plan ?? _ParticlePlan(data.settings);
    this.index = index;
    progress = 0;
    isDead = false;
    _subCarry?.clear();
    final r = random ?? ParticleUtils.random;
    for (var i = 0; i < _randomCount; i++) {
      _random[i] = r.nextDouble();
    }
    final settings = data.settings;
    _startMs = totalElapsedMillis.toDouble();
    _nowMs = _startMs;
    _lifetimeMs = settings.time.lifetime.eval(0, _random[_rLifetime]) * 1000;
    _startSpeed = settings.startSpeed.eval(0, _random[_rStartSpeed]);
    _startWidth = settings.startSize.evalWidth(0, _random[_rStartSize]);
    _startHeight = settings.startSize.evalHeight(0, _random[_rStartSize]);
    _rotationSign =
        settings.randomizeRotationDirection > 0 &&
            _rotationRandom() < settings.randomizeRotationDirection
        ? -1
        : 1;
    _startRotation =
        settings.startRotation.eval(0, _random[_rStartRotation]) *
        _rotationSign;
    final rotation3D = settings.rotation3D;
    if (rotation3D != null) {
      final r = _rotation3DRandom();
      _startX =
          rotation3D.startX.eval(0, ParticleUtils.subRandom(r, 1)) *
          _rotationSign;
      _startY =
          rotation3D.startY.eval(0, ParticleUtils.subRandom(r, 2)) *
          _rotationSign;
    }
    _spinX = 0;
    _spinY = 0;
    _startColor = settings.startColor.eval(0, _random[_rStartColor]);
    _spin = 0;
    _dragFactor = 1;
    _noiseSize = 1;
    _gvx = 0;
    _gvy = 0;
    final inheritVelocity = settings.inheritVelocity;
    if (inheritVelocity != null) {
      final k = inheritVelocity.eval(0, _random[_rInherit]);
      final e = emitter!;
      _gvx += e._emitterVx * k;
      _gvy += e._emitterVy * k;
    }
    final pathCount =
        _draw?.images.length ?? settings.shape.texturePaths.length;
    textureIndex = pathCount <= 1
        ? 0
        : min((_random[_rTexture] * pathCount).floor(), pathCount - 1);
    final trail = settings.trail;
    hasTrail = trail != null && _random[_rTrail] < trail.ratio;
    final renderer = settings.renderer;
    flipX = _random[_rFlip] < renderer.flipX;
    flipY = ParticleUtils.subRandom(_random[_rFlip], 3) < renderer.flipY;
    if (hasTrail) {
      (_trail ??= _TrailBuffer()).clear();
    } else {
      _trail = null;
    }
    _worldOrigin = emitter!.globalOrigin;
    if (worldOrigin != null) _worldOrigin = worldOrigin;

    // Get a new position and direction for each particle
    final context = emitter._emitContext..speedScale = 1;
    var (Offset position, Offset direction) = data.emission.shape.apply(
      emitter.size,
      context,
    );
    // 3D shapes: only the on-screen part of the direction shows.
    _startSpeed *= context.speedScale;
    context.speedScale = 1;
    position = position + (origin ?? emitter.size.center(Offset.zero));
    final dir = ParticleUtils.normalized(direction);
    _dirX = dir.dx;
    _dirY = dir.dy;
    _vx = _dirX * _startSpeed;
    _vy = _dirY * _startSpeed;
    _alignAngle = !_plan.align || (_dirX == 0 && _dirY == 0)
        ? 0
        : math.atan2(_dirY, _dirX) + math.pi / 2;
    startPosition = position;
    _px = position.dx;
    _py = position.dy;
    _nx = _px;
    _ny = _py;
    if (parent != null && inherit.isNotEmpty) {
      if (inherit.contains(PdSubInherit.color)) {
        _startColor = ParticleUtils.multiplyArgb(
          _startColor,
          parent.colorValue,
        );
      }
      if (inherit.contains(PdSubInherit.size)) {
        final k = parent.drawWidth / 100;
        _startWidth *= k;
        _startHeight *= k;
      }
      if (inherit.contains(PdSubInherit.rotation)) {
        _startRotation += parent.angle * (180 / math.pi);
      }
      if (inherit.contains(PdSubInherit.lifetime)) {
        _lifetimeMs *= 1 - parent.progress;
      }
    }
    _applyColor();
    _applyTransformAndRect();
  }

  /// Advances motion and computes draw parameters for the current age.
  void update(num totalElapsedMillis) {
    if (isDone) {
      switch (data.settings.ringBuffer) {
        case ParticleRingBuffer.disabled:
          kill(expired: true);
          return;
        case ParticleRingBuffer.pauseUntilReplaced:
          // Frozen at the end of its life until replaced.
          _nowMs = totalElapsedMillis.toDouble();
          return;
        case ParticleRingBuffer.loopUntilReplaced:
          if (_lifetimeMs <= 0) {
            kill(expired: true);
            return;
          }
          final now = totalElapsedMillis.toDouble();
          while (now - _startMs >= _lifetimeMs) {
            _startMs += _lifetimeMs;
          }
          progress = 0;
      }
    }
    final now = totalElapsedMillis.toDouble();
    final dt = (now - _nowMs) / 1000;
    _nowMs = now;
    _updateProgress();
    final previousX = _nx;
    final previousY = _ny;
    final settings = data.settings;

    if (_plan.animateColor) _applyColor();
    if (data.movement.drag != null) _applyDrag(dt);
    _applyGravity(dt);
    if (data.movement.vortex != null) _applyVortex(dt);
    _applyVelocity(dt);
    if (_plan.spin) {
      _spin +=
          settings.angularVelocity.eval(progress, _random[_rAngularVelocity]) *
          dt *
          _rotationSign;
    }
    final rotation3D = settings.rotation3D;
    if (rotation3D != null) {
      final r = _rotation3DRandom();
      _spinX +=
          rotation3D.angularX.eval(progress, ParticleUtils.subRandom(r, 3)) *
          dt *
          _rotationSign;
      _spinY +=
          rotation3D.angularY.eval(progress, ParticleUtils.subRandom(r, 4)) *
          dt *
          _rotationSign;
    }
    final bySpeed = settings.bySpeed;
    final bySpeedRotation = bySpeed?.rotation;
    if (bySpeedRotation != null) {
      _spin +=
          bySpeedRotation.eval(bySpeed!.speedT(speed), _random[_rBySpeed]) * dt;
    }
    if (!_applyAttractor()) {
      _nx = _px;
      _ny = _py;
    }
    if (dt > 0) {
      final mx = _nx - previousX;
      final my = _ny - previousY;
      _vx = mx / dt;
      _vy = my / dt;
      if (_plan.align && mx * mx + my * my > 1e-6) {
        _alignAngle = math.atan2(my, mx) + math.pi / 2;
      }
    }
    _applyTransformAndRect();
    _updateTrail();
  }

  // Derived from existing slots (not new ones) so seeded systems keep the
  // same random sequence.
  double _rotationRandom() =>
      ParticleUtils.subRandom(_random[_rStartRotation], 11);
  double _rotation3DRandom() =>
      ParticleUtils.subRandom(_random[_rRotationOverLifetime], 13);

  void _updateProgress() {
    // A zero lifetime would divide by zero and leave progress as NaN, so
    // the particle would never be considered done.
    if (_lifetimeMs <= 0) {
      progress = 1;
      return;
    }
    progress = (_nowMs - _startMs) / _lifetimeMs;
    if (progress >= 1) progress = 1;
  }

  void _applyColor() {
    final settings = data.settings;
    var color = _startColor;
    final overLifetime = settings.colorOverLifetime;
    if (overLifetime != null) {
      color = ParticleUtils.multiplyArgb(
        color,
        _plan.fade?.at(progress) ??
            overLifetime.eval(progress, _random[_rColorOverLifetime]),
      );
    }
    final bySpeed = settings.bySpeed;
    final bySpeedColor = bySpeed?.color;
    if (bySpeedColor != null) {
      color = ParticleUtils.multiplyArgb(
        color,
        bySpeedColor.eval(bySpeed!.speedT(speed), _random[_rBySpeed]),
      );
    }
    colorValue = color;
  }

  void _applyDrag(double dt) {
    final drag = data.movement.drag;
    if (drag == null) return;
    final factor = math.exp(-drag.eval(progress, _random[_rDrag]) * dt);
    _dragFactor *= factor;
    _gvx *= factor;
    _gvy *= factor;
  }

  void _applyGravity(double dt) {
    final gravity = data.movement.gravity;
    if (gravity != null) {
      final delta = gravity.eval(progress, _random[_rGravity]) * dt;
      if (widgetRotation == 0) {
        _gvy += delta;
      } else {
        // Counter-rotate so gravity keeps pulling down the screen when the
        // widget itself is rotated.
        final radians = widgetRotation * (math.pi / 180.0);
        _gvx += delta * math.sin(radians);
        _gvy += delta * math.cos(radians);
      }
    }
    final force = data.movement.force;
    if (force != null) {
      final r = _random[_rForce];
      final fx = force.evalX(progress, r) * dt;
      final fy = force.evalY(progress, r) * dt;
      if (widgetRotation == 0) {
        _gvx += fx;
        _gvy += fy;
      } else {
        // Counter-rotated like gravity.
        final radians = widgetRotation * (math.pi / 180.0);
        final c = math.cos(radians);
        final s = math.sin(radians);
        _gvx += fx * c + fy * s;
        _gvy += -fx * s + fy * c;
      }
    }
  }

  void _applyVortex(double dt) {
    final vortex = data.movement.vortex;
    if (vortex == null) return;
    final degrees = vortex.eval(progress, _random[_rVortex]) * dt;
    // Positions are local to the widget (origin at its top-left corner), so
    // rotate around the emitter center instead of the origin.
    final size = emitter!.size;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radians = degrees * (math.pi / 180.0);
    final c = math.cos(radians);
    final s = math.sin(radians);
    final rx = _px - cx;
    final ry = _py - cy;
    _px = cx + rx * c - ry * s;
    _py = cy + rx * s + ry * c;
  }

  void _applyVelocity(double dt) {
    final speed =
        _startSpeed *
        data.settings.speedOverLifetime.eval(
          progress,
          _random[_rSpeedOverLifetime],
        ) *
        _dragFactor;
    var vx = _dirX * speed + _gvx;
    var vy = _dirY * speed + _gvy;
    final extra = data.movement.velocity;
    if (extra != null) {
      final r = _random[_rVelocity];
      vx += extra.evalX(progress, r) * _dragFactor;
      vy += extra.evalY(progress, r) * _dragFactor;
    }
    final radial = data.movement.radial;
    if (radial != null) {
      final size = emitter!.size;
      final rx = _px - size.width / 2;
      final ry = _py - size.height / 2;
      final length = math.sqrt(rx * rx + ry * ry);
      if (length > 1e-6) {
        final radialSpeed = radial.eval(progress, _random[_rRadial]) / length;
        vx += rx * radialSpeed;
        vy += ry * radialSpeed;
      }
    }
    final noise = data.movement.noise;
    if (noise != null) {
      _applyNoise(noise, dt);
      vx += _noiseVx;
      vy += _noiseVy;
    }
    final limit = data.movement.limitVelocity;
    if (limit != null && dt > 0) {
      var current = math.sqrt(vx * vx + vy * vy);
      final drag = limit.drag;
      if (drag != null && current > 0) {
        // Unity's Limit Velocity drag, optionally scaled by size and speed
        // (in Unity units: 100 px).
        var k = drag.eval(
          progress,
          ParticleUtils.subRandom(_random[_rLimit], 1),
        );
        if (limit.multiplyDragBySize) {
          k *= math.max(drawWidth.abs(), drawHeight.abs()) / 100;
        }
        if (limit.multiplyDragByVelocity) k *= current / 100;
        final factor = math.exp(-k * dt);
        vx *= factor;
        vy *= factor;
        _dragFactor *= factor;
        _gvx *= factor;
        _gvy *= factor;
        current *= factor;
      }
      final cap = limit.limit.eval(progress, _random[_rLimit]);
      if (current > cap && current > 0) {
        // Unity removes `dampen` of the excess once per frame; the rate is
        // fixed by `frameRate` so the result doesn't depend on ours.
        final kept = math.pow(
          1 - ParticleUtils.clamp01(limit.dampen),
          dt * limit.frameRate,
        );
        final factor = (cap + (current - cap) * kept) / current;
        vx *= factor;
        vy *= factor;
        // Keep it slowed down: every velocity source is scaled.
        _dragFactor *= factor;
        _gvx *= factor;
        _gvy *= factor;
      }
    }
    _px += vx * dt;
    _py += vy * dt;
  }

  /// Samples the noise field where the particle is: sets its drift velocity
  /// (`_noiseVx`, `_noiseVy`) and applies the spin and size effects.
  void _applyNoise(PdMovementNoise noise, double dt) {
    final x = _px;
    final y = _py;
    final time = _nowMs / 1000;
    if (noise.rotationAmount != 0) {
      _spin += noise.sample(x, y, time, 2) * noise.rotationAmount * dt;
    }
    if (noise.sizeAmount != 0) {
      final size = 1 + noise.sample(x, y, time, 3) * noise.sizeAmount;
      _noiseSize = size < 0 ? 0 : size;
    }
    if (noise.positionAmount == 0) {
      _noiseVx = 0;
      _noiseVy = 0;
      return;
    }
    final r = _random[_rNoise];
    var strengthX = noise.strength.eval(progress, r);
    var strengthY = noise.strengthY?.eval(progress, r) ?? strengthX;
    if (noise.damping) {
      strengthX *= noise.frequency;
      strengthY *= noise.frequency;
    }
    _noiseVx = strengthX == 0
        ? 0
        : noise.sample(x, y, time, 0) * strengthX * noise.positionAmount;
    _noiseVy = strengthY == 0
        ? 0
        : noise.sample(x, y, time, 1) * strengthY * noise.positionAmount;
  }

  bool _applyAttractor() {
    final attractor = data.movement.attractor;
    if (attractor == null) {
      return false;
    }
    final target = emitter!.attractorTarget(data);
    final t = attractor.lerp.eval(progress, _random[_rAttractor]);
    _nx = _px + (target.dx - _px) * t;
    _ny = _py + (target.dy - _py) * t;
    return true;
  }

  void _applyTransformAndRect() {
    final settings = data.settings;
    var sizeX = settings.sizeOverLifetime.eval(
      progress,
      _random[_rSizeOverLifetime],
    );
    var sizeY =
        settings.sizeOverLifetimeY?.eval(
          progress,
          _random[_rSizeOverLifetime],
        ) ??
        sizeX;
    final bySpeed = settings.bySpeed;
    if (bySpeed != null && (bySpeed.size != null || bySpeed.sizeY != null)) {
      final t = bySpeed.speedT(speed);
      final r = _random[_rBySpeed];
      final byX = bySpeed.size?.eval(t, r) ?? 1;
      sizeX *= byX;
      sizeY *= bySpeed.sizeY?.eval(t, r) ?? byX;
    }
    _sizeMultiplier = sizeX * _noiseSize;
    drawWidth = _startWidth * sizeX * _noiseSize;
    drawHeight = _startHeight * sizeY * _noiseSize;
    final maxSize = settings.renderer.maxSize;
    if (maxSize != null) {
      final largest = math.max(drawWidth.abs(), drawHeight.abs());
      if (largest > maxSize && largest > 0) {
        final k = maxSize / largest;
        drawWidth *= k;
        drawHeight *= k;
      }
    }
    final quads = _plan.quads;
    // The built-in square tiles never change frame or aspect ratio.
    final fixed = _plan.fixedSprite;
    if (fixed != null && (quads || drawWidth == drawHeight)) {
      _sprite
        ..left = fixed.left
        ..top = fixed.top
        ..width = fixed.width
        ..height = fixed.height
        ..scale = drawWidth / fixed.width;
    } else {
      final frame =
          settings.shape.tile?.frame(age, progress, _random[_rFrame]) ?? 0;
      final images = (_draw ??= emitter!.particlesDraw[data]!).images;
      settings.shape.computeImage(
        images[min(textureIndex, images.length - 1)],
        drawWidth,
        drawHeight,
        frame,
        _sprite,
        crop: !quads,
      );
    }

    final degrees =
        _startRotation +
        settings.rotationOverLifetime.eval(
              progress,
              _random[_rRotationOverLifetime],
            ) *
            _rotationSign +
        _spin;
    var radians = degrees * (math.pi / 180.0);
    final stretch = settings.renderer.stretch;
    if (stretch != null) {
      // Stretched billboards always point along the movement.
      radians = _alignAngle;
      drawHeight =
          drawHeight * stretch.lengthScale + speed * stretch.speedScale;
    } else if (settings.alignToDirection) {
      radians += _alignAngle;
    }
    angle = radians;
    final rotation3D = settings.rotation3D;
    projected3D = rotation3D != null && stretch == null;
    if (projected3D) _project3D(rotation3D!, radians);

    var x = _nx;
    var y = _ny;
    if (settings.simulationSpace == ParticleSpace.world) {
      final e = emitter!;
      final dx = _worldOrigin.dx - e.globalOrigin.dx;
      final dy = _worldOrigin.dy - e.globalOrigin.dy;
      x += dx * e._ga + dy * e._gc;
      y += dx * e._gb + dy * e._gd;
    }
    renderX = x;
    renderY = y;

    final scale = _sprite.scale;
    final anchorX = _sprite.width / 2;
    final anchorY = _sprite.height / 2;
    if (radians == 0) {
      scos = scale;
      ssin = 0;
    } else {
      scos = math.cos(radians) * scale;
      ssin = math.sin(radians) * scale;
    }
    tx = x - scos * anchorX + ssin * anchorY;
    ty = y - ssin * anchorX - scos * anchorY;
  }

  /// Projects the quad turned by Unity's Euler rotation (Z, then X, then
  /// Y; then the system's own tilt) onto the screen: its two half axes.
  void _project3D(PdRotation3D rotation, double screenRadians) {
    const toRadians = math.pi / 180;
    // Unity's z is counter-clockwise with y up: the opposite of ours.
    final z = -screenRadians;
    final x = (_startX + _spinX) * toRadians;
    final y = (_startY + _spinY) * toRadians;
    final tiltX = rotation.alignX * toRadians;
    final tiltY = rotation.alignY * toRadians;
    (double, double) axis(double vx, double vy) {
      var px = vx, py = vy, pz = 0.0;
      // Rz
      var c = math.cos(z), s = math.sin(z);
      (px, py) = (px * c - py * s, px * s + py * c);
      // Rx
      c = math.cos(x);
      s = math.sin(x);
      (py, pz) = (py * c - pz * s, py * s + pz * c);
      // Ry
      c = math.cos(y);
      s = math.sin(y);
      (px, pz) = (px * c + pz * s, -px * s + pz * c);
      // The system's tilt: Rx then Ry.
      c = math.cos(tiltX);
      s = math.sin(tiltX);
      (py, pz) = (py * c - pz * s, py * s + pz * c);
      c = math.cos(tiltY);
      s = math.sin(tiltY);
      px = px * c + pz * s;
      // Screen: y down.
      return (px, -py);
    }

    final hw = drawWidth / 2;
    final hh = drawHeight / 2;
    var (aX, aY) = axis(hw, 0);
    var (bX, bY) = axis(0, hh);
    final thickness = ParticleUtils.clamp01(rotation.thickness);
    if (thickness > 0) {
      (aX, aY) = _thicken(aX, aY, hw.abs(), thickness, bY, -bX);
      (bX, bY) = _thicken(bX, bY, hh.abs(), thickness, -aY, aX);
    }
    axisAx = aX;
    axisAy = aY;
    axisBx = bX;
    axisBy = bY;
  }

  /// Keeps at least [thickness] of a side of length [full] visible; a side
  /// seen exactly edge-on takes the direction ([fx], [fy]).
  static (double, double) _thicken(
    double x,
    double y,
    double full,
    double thickness,
    double fx,
    double fy,
  ) {
    if (full <= 0) return (x, y);
    final length = math.sqrt(x * x + y * y);
    final wanted = full * (thickness + (1 - thickness) * (length / full));
    if (length > 1e-6) {
      final k = wanted / length;
      return (x * k, y * k);
    }
    final f = math.sqrt(fx * fx + fy * fy);
    if (f <= 1e-6) return (wanted, 0);
    return (fx / f * wanted, fy / f * wanted);
  }

  /// Where this particle's trail point is now: root-overlay px for a
  /// world-space trail, local px otherwise.
  Offset _trailPoint(PdTrail trail) => trail.worldSpace
      ? emitter!._localToGlobal(renderX, renderY)
      : Offset(renderX, renderY);

  void _updateTrail() {
    if (!hasTrail) return;
    final trail = data.settings.trail!;
    final points = _trail!;
    final last = points.length - 1;
    final minDistance = trail.minVertexDistance;
    final point = trail.worldSpace
        ? emitter!._localToGlobal(renderX, renderY)
        : null;
    final x = point?.dx ?? renderX, y = point?.dy ?? renderY;
    if (last < 0) {
      points.add(x, y, _nowMs);
    } else {
      final dx = x - points.x(last);
      final dy = y - points.y(last);
      if (dx * dx + dy * dy >= minDistance * minDistance) {
        points.add(x, y, _nowMs);
      }
    }
    points.dropBefore(_nowMs - trail.lifetime * 1000);
  }

  /// Writes this particle's trail ribbon, from its oldest point to itself.
  void _appendTrail(_VertexBuilder out) {
    final trail = data.settings.trail;
    if (trail == null) return;
    var points = _trail!;
    var hx = renderX, hy = renderY;
    var world = trail.worldSpace ? emitter : null;
    // Keep simulation history intact. All particles in this batch reuse one
    // local scratch buffer, including when the source points are world-space.
    if ((trail.rearOffset > 0 || trail.minLength > 0) && points.length > 0) {
      final speed2 = _vx * _vx + _vy * _vy;
      if (speed2 > 1e-8) {
        // At launch a subpixel gravity drift can briefly point backwards.
        // Bias only this visual tangent until the initial push takes over.
        final launch = trail.minLength > 0 && _startSpeed > 0
            ? math.max(0.0, 1 - progress * 2.5) * math.min(16.0, _startSpeed)
            : 0.0;
        final vx = _vx + launch * _dirX, vy = _vy + launch * _dirY;
        final inv = 1 / math.sqrt(math.max(1e-12, vx * vx + vy * vy));
        final ux = vx * inv, uy = vy * inv;
        final shift =
            trail.rearOffset * math.max(drawWidth.abs(), drawHeight.abs()) * .5;
        hx -= ux * shift;
        hy -= uy * shift;
        final local = out.adjustedTrail..clear();
        var length = 0.0;
        var px = hx, py = hy;
        for (var i = points.length - 1; i >= 0; i--) {
          var x = points.x(i), y = points.y(i);
          if (world != null) {
            final dx = x - world.globalOrigin.dx,
                dy = y - world.globalOrigin.dy;
            x = dx * world._ga + dy * world._gc;
            y = dx * world._gb + dy * world._gd;
          }
          x -= ux * shift;
          y -= uy * shift;
          final dx = x - px, dy = y - py;
          if (dx * dx + dy * dy < 1e-10) continue;
          length += math.sqrt(dx * dx + dy * dy);
          local.prepend(x, y, points.time(i));
          px = x;
          py = y;
        }
        // Extend only the missing length. Reserve the oldest part of the
        // gradient for the virtual tip even during very slow launches.
        if (length < trail.minLength) {
          if (length < 1) {
            local.clear();
            px = hx;
            py = hy;
            length = 0;
          }
          final gap = trail.minLength - length;
          final fraction = length / trail.minLength;
          for (int i = 0; i < local.length; i++) {
            local._t[local._at(i)] =
                _nowMs - (_nowMs - local.time(i)) * fraction;
          }
          final oldest = local.length == 0 ? _nowMs : local.time(0);
          final end = _nowMs - trail.lifetime * 1000;
          for (var j = 1; j <= 4; j++) {
            final t = j * .25;
            local.prepend(
              px - ux * gap * t,
              py - uy * gap * t,
              oldest + (end - oldest) * t,
            );
          }
        }
        points = local;
        world = null;
      }
    }
    _appendRibbon(
      out,
      trail,
      points,
      now: _nowMs,
      random: _random[_rTrail],
      color: colorValue,
      headX: hx,
      headY: hy,
      widthScale: trail.sizeAffectsWidth ? _sizeMultiplier : 1,
      texture: _draw?.trailImage,
      textureMode: trail.textureMode,
      tileLength: trail.tileLength,
      worldEmitter: world,
    );
  }

  /// Copies the trail (ending where the particle is) so it can keep fading
  /// after the particle is recycled.
  _OrphanTrail _detachTrail() {
    final trail = data.settings.trail!;
    final head = _trailPoint(trail);
    return _OrphanTrail(
      _trail!.copyWithHead(head.dx, head.dy, _nowMs),
      _random[_rTrail],
      colorValue,
      trail.sizeAffectsWidth ? _sizeMultiplier : 1,
    );
  }

  /// Marks this particle dead and runs its death callback once.
  void kill({bool expired = false}) {
    if (isDead) return;
    isDead = true;
    progress = 1;
    // Before hiding it: onDead may keep its trail (with its color).
    onDead?.call(expired);
    colorValue &= 0x00FFFFFF;
  }
}

/// Decisions shared by all particles using the same immutable settings.
class _ParticlePlan {
  _ParticlePlan(PdSettings settings, [ui.Image? image])
    : align = settings.alignToDirection || settings.renderer.stretch != null,
      quads = settings.usesQuads,
      spin =
          settings.angularVelocity is! PNumConstant ||
          (settings.angularVelocity as PNumConstant).value != 0,
      animateColor =
          settings.colorOverLifetime != null || settings.bySpeed?.color != null,
      trailFade = _LinearFade.from(settings.trail?.colorOverTrail),
      fade = _LinearFade.from(settings.colorOverLifetime) {
    final shape = settings.shape;
    if (image != null &&
        image.width == 2 * image.height &&
        (shape.runtimeType == PdShapeCircle ||
            shape.runtimeType == PdShapeSquare)) {
      final frame = SpriteFrame();
      shape.computeImage(
        image,
        1,
        1,
        shape is PdShapeCircle ? 1 : 0,
        frame,
        crop: !quads,
      );
      fixedSprite = frame;
    }
  }
  final bool align, quads, spin, animateColor;
  final _LinearFade? fade, trailFade;
  SpriteFrame? fixedSprite;
}

/// Exact two-stop fades need only one channel interpolation.
class _LinearFade {
  _LinearFade(this.rgb, this.start, this.delta);
  final int rgb, start, delta;
  static _LinearFade? from(PColor? value) {
    if (value is! PColorGradient ||
        value.colors.length != 2 ||
        value.stops != null ||
        value.curve != Curves.linear) {
      return null;
    }
    final a = value.colors.first.toARGB32(), b = value.colors.last.toARGB32();
    if ((a & 0xffffff) != (b & 0xffffff)) return null;
    return _LinearFade(a & 0xffffff, a >> 24, (b >> 24) - (a >> 24));
  }

  int at(double t) =>
      rgb | ((start + delta * ParticleUtils.clamp01(t)).round() << 24);
}
