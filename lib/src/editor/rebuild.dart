part of '../../particle_editor.dart';

/// Default of the rebuild helpers: keeps the field's current value.
const Object _keep = Object();

/// [arg] when given (null clears the field), else [current] (see [_keep]).
T? _pick<T>(Object? arg, T? current) =>
    identical(arg, _keep) ? current : arg as T?;

// `copyWith` can't set a nullable field to null, so the editor rebuilds these
// classes with every field spelled out. Each helper copies the fields it is
// not given.

/// [s] with the given nullable fields set (null clears them).
PdSettings rebuildSettings(
  PdSettings s, {
  Object? colorOverLifetime = _keep,
  Object? sizeOverLifetimeY = _keep,
  Object? bySpeed = _keep,
  Object? trail = _keep,
  Object? randomSeed = _keep,
  Object? inheritVelocity = _keep,
  Object? rotation3D = _keep,
}) => PdSettings(
  shape: s.shape,
  time: s.time,
  startSpeed: s.startSpeed,
  speedOverLifetime: s.speedOverLifetime,
  startSize: s.startSize,
  sizeOverLifetime: s.sizeOverLifetime,
  sizeOverLifetimeY: _pick(sizeOverLifetimeY, s.sizeOverLifetimeY),
  startRotation: s.startRotation,
  rotationOverLifetime: s.rotationOverLifetime,
  angularVelocity: s.angularVelocity,
  startColor: s.startColor,
  colorOverLifetime: _pick(colorOverLifetime, s.colorOverLifetime),
  bySpeed: _pick(bySpeed, s.bySpeed),
  blend: s.blend,
  maxParticles: s.maxParticles,
  ringBuffer: s.ringBuffer,
  simulationSpace: s.simulationSpace,
  renderer: s.renderer,
  trail: _pick(trail, s.trail),
  alignToDirection: s.alignToDirection,
  randomSeed: _pick(randomSeed, s.randomSeed),
  inheritVelocity: _pick(inheritVelocity, s.inheritVelocity),
  rotation3D: _pick(rotation3D, s.rotation3D),
  randomizeRotationDirection: s.randomizeRotationDirection,
);

/// [m] with the given optional forces set (null clears them). The attractor
/// is kept as it is.
PdMovement rebuildMovement(
  PdMovement m, {
  Object? attractor = _keep,
  Object? velocity = _keep,
  Object? gravity = _keep,
  Object? vortex = _keep,
  Object? noise = _keep,
  Object? drag = _keep,
  Object? limitVelocity = _keep,
  Object? force = _keep,
  Object? radial = _keep,
}) => PdMovement(
  attractor: _pick(attractor, m.attractor),
  velocity: _pick(velocity, m.velocity),
  gravity: _pick(gravity, m.gravity),
  vortex: _pick(vortex, m.vortex),
  noise: _pick(noise, m.noise),
  drag: _pick(drag, m.drag),
  limitVelocity: _pick(limitVelocity, m.limitVelocity),
  force: _pick(force, m.force),
  radial: _pick(radial, m.radial),
);

/// [n] with the given nullable fields set (null clears them).
PdMovementNoise rebuildNoise(
  PdMovementNoise n, {
  Object? strengthY = _keep,
  Object? remap = _keep,
}) => PdMovementNoise(
  strength: n.strength,
  strengthY: _pick(strengthY, n.strengthY),
  frequency: n.frequency,
  scrollSpeed: n.scrollSpeed,
  damping: n.damping,
  octaves: n.octaves,
  octaveMultiplier: n.octaveMultiplier,
  octaveScale: n.octaveScale,
  remap: _pick(remap, n.remap),
  positionAmount: n.positionAmount,
  rotationAmount: n.rotationAmount,
  sizeAmount: n.sizeAmount,
);

/// [r] with the given nullable fields set (null clears them).
PdRenderer rebuildRenderer(
  PdRenderer r, {
  Object? stretch = _keep,
  Object? maxSize = _keep,
}) => PdRenderer(
  sortMode: r.sortMode,
  stretch: _pick(stretch, r.stretch),
  flipX: r.flipX,
  flipY: r.flipY,
  filterQuality: r.filterQuality,
  maxSize: _pick(maxSize, r.maxSize),
  sortingOrder: r.sortingOrder,
);

/// [sub] with its birth or death system set (null removes it).
PdSubEmitters rebuildSubEmitters(
  PdSubEmitters sub, {
  Object? birth = _keep,
  Object? death = _keep,
}) => PdSubEmitters(
  birth: _pick(birth, sub.birth),
  death: _pick(death, sub.death),
  probability: sub.probability,
  inherit: sub.inherit,
  births: sub.births,
  deaths: sub.deaths,
);

/// [l] with its drag set (null clears it).
PdLimitVelocity rebuildLimitVelocity(
  PdLimitVelocity l, {
  Object? drag = _keep,
}) => PdLimitVelocity(
  limit: l.limit,
  dampen: l.dampen,
  frameRate: l.frameRate,
  drag: _pick(drag, l.drag),
  multiplyDragBySize: l.multiplyDragBySize,
  multiplyDragByVelocity: l.multiplyDragByVelocity,
);

/// [b] with the given nullable fields set (null clears them).
PdBySpeed rebuildBySpeed(
  PdBySpeed b, {
  Object? color = _keep,
  Object? size = _keep,
  Object? sizeY = _keep,
  Object? rotation = _keep,
}) => PdBySpeed(
  minSpeed: b.minSpeed,
  maxSpeed: b.maxSpeed,
  color: _pick(color, b.color),
  size: _pick(size, b.size),
  sizeY: _pick(sizeY, b.sizeY),
  rotation: _pick(rotation, b.rotation),
);

/// [b] with its count range set (null clears it).
PdBurst rebuildBurst(PdBurst b, {Object? countMax = _keep}) => PdBurst(
  time: b.time,
  count: b.count,
  countMax: _pick(countMax, b.countMax),
  cycles: b.cycles,
  interval: b.interval,
  probability: b.probability,
);

/// [t] with its texture set (null draws plain colors).
PdTrail rebuildTrail(PdTrail t, {Object? texture = _keep}) => PdTrail(
  ratio: t.ratio,
  lifetime: t.lifetime,
  minVertexDistance: t.minVertexDistance,
  rearOffset: t.rearOffset,
  minLength: t.minLength,
  width: t.width,
  colorOverTrail: t.colorOverTrail,
  inheritParticleColor: t.inheritParticleColor,
  dieWithParticle: t.dieWithParticle,
  texture: _pick(texture, t.texture),
  textureMode: t.textureMode,
  tileLength: t.tileLength,
  sizeAffectsWidth: t.sizeAffectsWidth,
  worldSpace: t.worldSpace,
);

/// The sprite [s] with its sprite-sheet [tile] replaced (null: no tiles).
/// Shapes without a texture choice are returned as they are.
PdShape withTile(PdShape s, PdTile? tile) => switch (s) {
  PdShapeImage i => PdShapeImage(i.shapePath, tile: tile),
  PdShapeRandomImage r => PdShapeRandomImage(r.shapePaths, tile: tile),
  _ => s,
};

/// [t] with the given grid or frame settings; fields of other tile types are
/// ignored.
PdTile rebuildTile(
  PdTile t, {
  int? rows,
  int? columns,
  PNum? startFrame,
  int? fps,
  PNum? frameOverTime,
  int? cycles,
}) => switch (t) {
  PdTileStatic x => PdTileStatic(
    rows: rows ?? x.rows,
    columns: columns ?? x.columns,
    startFrame: startFrame ?? x.startFrame,
  ),
  PdTileRandomFrame x => PdTileRandomFrame(
    rows: rows ?? x.rows,
    columns: columns ?? x.columns,
  ),
  PdTileFPS x => PdTileFPS(
    rows: rows ?? x.rows,
    columns: columns ?? x.columns,
    startFrame: startFrame ?? x.startFrame,
    fps: fps ?? x.fps,
  ),
  PdTileOverLifetime x => PdTileOverLifetime(
    rows: rows ?? x.rows,
    columns: columns ?? x.columns,
    frameOverTime: frameOverTime ?? x.frameOverTime,
    cycles: cycles ?? x.cycles,
  ),
  _ => t,
};

/// The emission shapes the editor offers (Unity's Shape types, without the
/// ring: a circle with a zero radius thickness is one).
enum _ShapeKind { point, circle, rectangle, line, cone, sphere }

/// Tile modes the editor offers for sprites.
enum _TileMode { none, fixed, random, fps, overLifetime }

/// Sub-emitter slots of a system.
class _SubSlot {
  const _SubSlot(this.isBirth, [this.index = -1]);
  static const birth = _SubSlot(true), death = _SubSlot(false);
  final bool isBirth;
  final int index;
  String get name =>
      (isBirth ? 'birth' : 'death') + (index < 0 ? '' : '.$index');
}

_ShapeKind _kindOf(PdEmissionShape s) => switch (s) {
  PdEmissionShapeCircle() => _ShapeKind.circle,
  PdEmissionShapeRectangle() => _ShapeKind.rectangle,
  PdEmissionShapeLine() => _ShapeKind.line,
  PdEmissionShapeDirectional() => _ShapeKind.cone,
  PdEmissionShapeSphere() => _ShapeKind.sphere,
  _ => _ShapeKind.point,
};

/// [s] with the given base and per-type fields changed. A field of another
/// shape type is ignored.
PdEmissionShape _copyShape(
  PdEmissionShape s, {
  double? randomizeDirection,
  Offset? offset,
  double? rotation,
  double? scaleX,
  double? scaleY,
  double? randomizePosition,
  double? radius,
  bool? fitRect,
  double? radiusThickness,
  double? arc,
  double? arcRotation,
  PdArcMode? arcMode,
  double? arcSpeed,
  double? arcSpread,
  double? rectWidth,
  double? rectHeight,
  PdEmitFrom? emitFrom,
  double? length,
  double? angle,
  double? coneRadius,
  bool? hemisphere,
}) {
  switch (s) {
    case PdEmissionShapeSphere sp:
      return PdEmissionShapeSphere(
        radius: radius ?? sp.radius,
        radiusThickness: radiusThickness ?? sp.radiusThickness,
        hemisphere: hemisphere ?? sp.hemisphere,
        randomizeDirection: randomizeDirection ?? sp.randomizeDirection,
        offset: offset ?? sp.offset,
        rotation: rotation ?? sp.rotation,
        scaleX: scaleX ?? sp.scaleX,
        scaleY: scaleY ?? sp.scaleY,
        randomizePosition: randomizePosition ?? sp.randomizePosition,
      );
    case PdEmissionShapeCircle c:
      return PdEmissionShapeCircle(
        radius: radius ?? c.radius,
        fitRect: fitRect ?? c.fitRect,
        radiusThickness: radiusThickness ?? c.radiusThickness,
        arc: arc ?? c.arc,
        arcRotation: arcRotation ?? c.arcRotation,
        arcMode: arcMode ?? c.arcMode,
        arcSpeed: arcSpeed ?? c.arcSpeed,
        arcSpread: arcSpread ?? c.arcSpread,
        randomizeDirection: randomizeDirection ?? c.randomizeDirection,
        offset: offset ?? c.offset,
        rotation: rotation ?? c.rotation,
        scaleX: scaleX ?? c.scaleX,
        scaleY: scaleY ?? c.scaleY,
        randomizePosition: randomizePosition ?? c.randomizePosition,
      );
    case PdEmissionShapeRectangle r:
      return PdEmissionShapeRectangle(
        size: Size(rectWidth ?? r.size.width, rectHeight ?? r.size.height),
        fitRect: fitRect ?? r.fitRect,
        emitFrom: emitFrom ?? r.emitFrom,
        randomizeDirection: randomizeDirection ?? r.randomizeDirection,
        offset: offset ?? r.offset,
        rotation: rotation ?? r.rotation,
        scaleX: scaleX ?? r.scaleX,
        scaleY: scaleY ?? r.scaleY,
        randomizePosition: randomizePosition ?? r.randomizePosition,
      );
    case PdEmissionShapeLine l:
      return PdEmissionShapeLine(
        length: length ?? l.length,
        fitRect: fitRect ?? l.fitRect,
        randomizeDirection: randomizeDirection ?? l.randomizeDirection,
        offset: offset ?? l.offset,
        rotation: rotation ?? l.rotation,
        scaleX: scaleX ?? l.scaleX,
        scaleY: scaleY ?? l.scaleY,
        randomizePosition: randomizePosition ?? l.randomizePosition,
      );
    case PdEmissionShapeDirectional d:
      return PdEmissionShapeDirectional(
        angle: angle ?? d.angle,
        radius: coneRadius ?? d.radius,
        randomizeDirection: randomizeDirection ?? d.randomizeDirection,
        offset: offset ?? d.offset,
        rotation: rotation ?? d.rotation,
        scaleX: scaleX ?? d.scaleX,
        scaleY: scaleY ?? d.scaleY,
        randomizePosition: randomizePosition ?? d.randomizePosition,
      );
    default:
      return PdEmissionShapePoint(
        randomizeDirection: randomizeDirection ?? s.randomizeDirection,
        offset: offset ?? s.offset,
        rotation: rotation ?? s.rotation,
        scaleX: scaleX ?? s.scaleX,
        scaleY: scaleY ?? s.scaleY,
        randomizePosition: randomizePosition ?? s.randomizePosition,
      );
  }
}

/// A shape of [kind] that carries over the base fields of [from] (direction,
/// position, rotation, scale). Returns [from] when it already is that kind.
PdEmissionShape _shapeOfKind(_ShapeKind kind, PdEmissionShape from) {
  if (_kindOf(from) == kind) return from;
  final PdEmissionShape fresh = switch (kind) {
    _ShapeKind.point => const PdEmissionShapePoint(),
    _ShapeKind.circle => const PdEmissionShapeCircle(),
    _ShapeKind.rectangle => const PdEmissionShapeRectangle(),
    _ShapeKind.line => const PdEmissionShapeLine(),
    _ShapeKind.cone => const PdEmissionShapeDirectional(),
    _ShapeKind.sphere => const PdEmissionShapeSphere(),
  };
  return _copyShape(
    fresh,
    randomizeDirection: from.randomizeDirection,
    offset: from.offset,
    rotation: from.rotation,
    scaleX: from.scaleX,
    scaleY: from.scaleY,
    randomizePosition: from.randomizePosition,
  );
}

_TileMode _tileModeOf(PdTile? t) => switch (t) {
  PdTileStatic() => _TileMode.fixed,
  PdTileRandomFrame() => _TileMode.random,
  PdTileFPS() => _TileMode.fps,
  PdTileOverLifetime() => _TileMode.overLifetime,
  _ => _TileMode.none,
};

/// A tile of [mode] over a [rows] x [columns] grid. The frame settings of
/// [from] carry over when it is a tile of the same family.
PdTile? _tileOfMode(
  _TileMode mode,
  PdTile? from, {
  required int rows,
  required int columns,
}) {
  final startFrame = switch (from) {
    PdTileStatic x => x.startFrame,
    PdTileFPS x => x.startFrame,
    _ => const PNum.constant(0),
  };
  final fps = from is PdTileFPS ? from.fps : 12;
  final frameOverTime = from is PdTileOverLifetime
      ? from.frameOverTime
      : const PNum.tween(0, 1);
  final cycles = from is PdTileOverLifetime ? from.cycles : 1;
  return switch (mode) {
    _TileMode.none => null,
    _TileMode.fixed => PdTileStatic(
      rows: rows,
      columns: columns,
      startFrame: startFrame,
    ),
    _TileMode.random => PdTileRandomFrame(rows: rows, columns: columns),
    _TileMode.fps => PdTileFPS(
      rows: rows,
      columns: columns,
      startFrame: startFrame,
      fps: fps,
    ),
    _TileMode.overLifetime => PdTileOverLifetime(
      rows: rows,
      columns: columns,
      frameOverTime: frameOverTime,
      cycles: cycles,
    ),
  };
}

/// The system at [slot] of [sub], or null.
ParticleData? _slotOf(PdSubEmitters sub, _SubSlot slot) => slot.index < 0
    ? (slot.isBirth ? sub.birth : sub.death)
    : (slot.isBirth ? sub.births : sub.deaths).elementAtOrNull(slot.index);

/// [sub] with [slot] set to [child] (null removes it).
PdSubEmitters _subWith(PdSubEmitters sub, _SubSlot slot, ParticleData? child) {
  if (slot.index >= 0) {
    final children = List.of(slot.isBirth ? sub.births : sub.deaths);
    if (child == null) {
      children.removeAt(slot.index);
    } else if (slot.index == children.length) {
      children.add(child);
    } else {
      children[slot.index] = child;
    }
    return slot.isBirth
        ? sub.copyWith(births: children)
        : sub.copyWith(deaths: children);
  }
  return rebuildSubEmitters(
    sub,
    birth: slot == _SubSlot.birth ? child : _keep,
    death: slot == _SubSlot.death ? child : _keep,
  );
}

/// A small burst that the editor creates for a new sub-emitter. Never const:
/// every system must be its own instance (the emitter keys its state by it).
ParticleData _newSubSystem({int count = 8}) => ParticleData(
  emission: PdEmission(
    bursts: [PdBurst(time: Duration.zero, count: count)],
  ),
  settings: PdSettings(
    time: const PdsTime(
      loop: false,
      duration: Duration(milliseconds: 300),
      lifetime: PNum.constant(0.6),
    ),
    startSpeed: const PNum.range(40, 120),
    startSize: const PSize.uniform(PNum.constant(6)),
  ),
);

String _slotLabel(_SubSlot slot) =>
    (slot.isBirth ? 'Birth' : 'Death') +
    (slot.index < 0 ? '' : ' ${slot.index + 2}');
