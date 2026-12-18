part of particle_studio;

/// Sprite-sheet animation (Unity's Texture Sheet Animation): the texture is
/// split into [columns] x [rows] frames, read left to right, top to bottom.
abstract class PdTile {
  /// Number of rows in the sprite sheet.
  final int rows;

  /// Number of frames across each row.
  final int columns;

  /// Creates a grid for sprite frame selection.
  const PdTile({this.rows = 1, this.columns = 1});

  /// Number of cells in the sheet.
  int get frameCount => rows * columns;

  /// Frame index for a particle [age] seconds old, at normalized lifetime
  /// [t], with its per-particle random [r].
  int frame(double age, double t, double r);

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart();

  /// The rows and columns arguments, leaving out the defaults of [d].
  List<_Arg> _gridArgs(PdTile d) => [
    _named('rows', '$rows', '${d.rows}'),
    _named('columns', '$columns', '${d.columns}'),
  ];

  /// Returns the zero-based column for a frame index.
  int columnByFrame(int frame) => frame % columns;

  /// Returns the zero-based row, wrapping at the end of the sheet.
  int rowByFrame(int frame) => (frame ~/ columns) % rows;
}

/// Always [startFrame] (a `PNum.range` varies it per particle).
class PdTileStatic extends PdTile {
  /// Initial zero-based frame sampled at birth.
  final PNum startFrame;

  /// Creates a frame selector that stays fixed after birth.
  const PdTileStatic({
    super.rows,
    super.columns,
    this.startFrame = const PNum.constant(0),
  });

  @override
  int frame(double age, double t, double r) => startFrame.eval(0, r).floor();

  @override
  String toDart() {
    const d = PdTileStatic();
    return _dCall('PdTileStatic', [
      ..._gridArgs(d),
      _named('startFrame', startFrame.toDart(), d.startFrame.toDart()),
    ]);
  }
}

/// One random frame per particle.
class PdTileRandomFrame extends PdTile {
  /// Creates a random frame selector for a sprite sheet.
  const PdTileRandomFrame({super.rows, super.columns});

  @override
  int frame(double age, double t, double r) =>
      min((r * frameCount).floor(), frameCount - 1);

  @override
  String toDart() {
    const d = PdTileRandomFrame();
    return _dCall('PdTileRandomFrame', _gridArgs(d));
  }
}

/// Plays the frames at [fps], counted from each particle's own spawn.
class PdTileFPS extends PdTile {
  /// Number of frames advanced per second.
  final int fps;

  /// Initial zero-based frame sampled at birth.
  final PNum startFrame;

  /// Creates a sprite animation with a fixed playback rate.
  const PdTileFPS({
    super.rows,
    super.columns,
    this.startFrame = const PNum.constant(0),
    this.fps = 25,
  });

  @override
  int frame(double age, double t, double r) =>
      startFrame.eval(0, r).floor() + (age * fps).floor();

  @override
  String toDart() {
    const d = PdTileFPS();
    return _dCall('PdTileFPS', [
      ..._gridArgs(d),
      _named('startFrame', startFrame.toDart(), d.startFrame.toDart()),
      _named('fps', '$fps', '${d.fps}'),
    ]);
  }
}

/// Frame picked by [frameOverTime] (0..1 across the sheet) over the
/// lifetime, repeated [cycles] times (Unity's Frame over Time).
class PdTileOverLifetime extends PdTile {
  /// Normalized playback progress across all cycles.
  final PNum frameOverTime;

  /// Number of sheet repetitions over the lifetime.
  final int cycles;

  /// Creates a sheet animation driven by normalized age.
  const PdTileOverLifetime({
    super.rows,
    super.columns,
    this.frameOverTime = const PNum.tween(0, 1),
    this.cycles = 1,
  });

  @override
  int frame(double age, double t, double r) {
    final count = frameCount;
    final total = count * max(1, cycles);
    final index = (frameOverTime.eval(t, r) * total).floor();
    return (min(index, total - 1) % count).toInt();
  }

  @override
  String toDart() {
    const d = PdTileOverLifetime();
    return _dCall('PdTileOverLifetime', [
      ..._gridArgs(d),
      _named('frameOverTime', frameOverTime.toDart(), d.frameOverTime.toDart()),
      _named('cycles', '$cycles', '${d.cycles}'),
    ]);
  }
}
