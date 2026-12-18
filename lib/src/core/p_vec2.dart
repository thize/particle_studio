part of particle_studio;

/// A 2D vector in screen coordinates (+x right, +y down) whose components
/// are [PNum]s with independent randoms.
class PVec2 {
  /// Horizontal component.
  final PNum x;

  /// Vertical component.
  final PNum y;

  /// Creates a vector with independent horizontal and vertical sources.
  const PVec2(this.x, this.y);

  /// Samples the x component at the given lifetime and random fraction.
  double evalX(double t, double r) => x.eval(t, r);

  /// Samples the y component at the given lifetime and random fraction.
  double evalY(double t, double r) => y.eval(t, ParticleUtils.subRandom(r, 2));

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() => _dCall('PVec2', [
    _Arg.positional(x.toDart()),
    _Arg.positional(y.toDart()),
  ]);
}
