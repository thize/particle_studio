part of '../../particle_editor.dart';

String _shapeKindLabel(_ShapeKind kind) => switch (kind) {
  _ShapeKind.point => 'Point',
  _ShapeKind.sphere => 'Sphere (3D)',
  _ShapeKind.circle => 'Circle',
  _ShapeKind.rectangle => 'Rectangle',
  _ShapeKind.line => 'Line',
  _ShapeKind.cone => 'Cone',
};

String _arcModeLabel(PdArcMode mode) => switch (mode) {
  PdArcMode.random => 'Random',
  PdArcMode.loop => 'Loop',
  PdArcMode.pingPong => 'Ping-pong',
  PdArcMode.burstSpread => 'Burst spread',
};

String _emitFromLabel(PdEmitFrom from) => switch (from) {
  PdEmitFrom.area => 'Area',
  PdEmitFrom.edge => 'Edge',
};

String _spaceLabel(ParticleSpace space) => switch (space) {
  ParticleSpace.local => 'Local',
  ParticleSpace.world => 'World',
};

String _ringLabel(ParticleRingBuffer ring) => switch (ring) {
  ParticleRingBuffer.disabled => 'Off',
  ParticleRingBuffer.pauseUntilReplaced => 'Pause until replaced',
  ParticleRingBuffer.loopUntilReplaced => 'Loop until replaced',
};

String _blendLabel(ParticleBlend blend) => switch (blend) {
  ParticleBlend.normal => 'Normal',
  ParticleBlend.additive => 'Additive',
  ParticleBlend.multiply => 'Multiply',
  ParticleBlend.screen => 'Screen',
};

String _sortLabel(ParticleSortMode mode) => switch (mode) {
  ParticleSortMode.youngestOnTop => 'Newest on top',
  ParticleSortMode.oldestOnTop => 'Oldest on top',
};

String _filterLabel(FilterQuality quality) => switch (quality) {
  FilterQuality.none => 'None',
  FilterQuality.low => 'Low',
  FilterQuality.medium => 'Medium',
  FilterQuality.high => 'High',
};

String _trailModeLabel(PdTrailTextureMode mode) => switch (mode) {
  PdTrailTextureMode.stretch => 'Stretch',
  PdTrailTextureMode.tile => 'Tile',
};

String _inheritLabel(PdSubInherit inherit) => switch (inherit) {
  PdSubInherit.color => 'Color',
  PdSubInherit.size => 'Size',
  PdSubInherit.rotation => 'Rotation',
  PdSubInherit.lifetime => 'Lifetime',
};

String _tileModeLabel(_TileMode mode) => switch (mode) {
  _TileMode.none => 'None',
  _TileMode.fixed => 'Fixed',
  _TileMode.random => 'Random',
  _TileMode.fps => 'FPS',
  _TileMode.overLifetime => 'Over lifetime',
};
