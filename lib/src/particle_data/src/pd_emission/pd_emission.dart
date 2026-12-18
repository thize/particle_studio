part of particle_studio;

/// Unity's Emission module.
class PdEmission {
  /// Particles per second while the system emits.
  final double ratePerSecond;

  /// Particles spread evenly over each loop's `duration`.
  final int rateOverDuration;

  /// Particles per pixel the widget moves (trails behind moving emitters).
  final double rateOverDistance;

  /// Scheduled groups of particles within each loop.
  final List<PdBurst> bursts;

  /// Geometry used to sample spawn positions and directions.
  final PdEmissionShape shape;

  /// Creates a schedule of continuous emission and bursts.
  const PdEmission({
    this.ratePerSecond = 0,
    this.rateOverDuration = 0,
    this.rateOverDistance = 0,
    this.bursts = const [],
    this.shape = const PdEmissionShapeCircle(),
  });

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() {
    const d = PdEmission();
    return _dCall('PdEmission', [
      _named(
        'ratePerSecond',
        _dDouble(ratePerSecond),
        _dDouble(d.ratePerSecond),
      ),
      _named('rateOverDuration', '$rateOverDuration', '${d.rateOverDuration}'),
      _named(
        'rateOverDistance',
        _dDouble(rateOverDistance),
        _dDouble(d.rateOverDistance),
      ),
      _named('bursts', _dList([for (final b in bursts) b.toDart()]), '[]'),
      _named('shape', shape.toDart(), d.shape.toDart()),
    ]);
  }

  /// A copy with the given fields replaced (nullable fields can't be cleared
  /// this way; build a new object for that).
  PdEmission copyWith({
    double? ratePerSecond,
    int? rateOverDuration,
    double? rateOverDistance,
    List<PdBurst>? bursts,
    PdEmissionShape? shape,
  }) {
    return PdEmission(
      ratePerSecond: ratePerSecond ?? this.ratePerSecond,
      rateOverDuration: rateOverDuration ?? this.rateOverDuration,
      rateOverDistance: rateOverDistance ?? this.rateOverDistance,
      bursts: bursts ?? this.bursts,
      shape: shape ?? this.shape,
    );
  }
}

/// A group of particles emitted at once (Unity's Bursts list).
class PdBurst {
  /// When the first cycle fires, from the start of each loop.
  final Duration time;

  /// Particles per cycle; random between [count] and [countMax] when set.
  final int count;

  /// Optional upper bound for a randomized burst count.
  final int? countMax;

  /// How many times it fires (0 = every [interval] until the loop ends).
  final int cycles;

  /// Time between cycles.
  final Duration interval;

  /// Chance (0..1) that each cycle fires.
  final double probability;

  /// Creates a scheduled burst with optional repetitions.
  const PdBurst({
    this.time = const Duration(seconds: 1),
    this.count = 0,
    this.countMax,
    this.cycles = 1,
    this.interval = Duration.zero,
    this.probability = 1,
  });

  /// Particles for one cycle (rolls [probability] and the count range).
  int roll([Random? random]) {
    final r = random ?? ParticleUtils.random;
    if (probability < 1 && r.nextDouble() >= probability) {
      return 0;
    }
    final max = countMax;
    if (max == null || max <= count) return count;
    return count + r.nextInt(max - count + 1);
  }

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() {
    const d = PdBurst();
    return _dCall('PdBurst', [
      _named('time', _dDuration(time), _dDuration(d.time)),
      _named('count', '$count', '${d.count}'),
      _Arg.named('countMax', countMax?.toString()),
      _named('cycles', '$cycles', '${d.cycles}'),
      _named('interval', _dDuration(interval), _dDuration(d.interval)),
      _named('probability', _dDouble(probability), _dDouble(d.probability)),
    ]);
  }

  /// A copy with the given fields replaced (nullable fields can't be cleared
  /// this way; build a new object for that).
  PdBurst copyWith({
    Duration? time,
    int? count,
    int? countMax,
    int? cycles,
    Duration? interval,
    double? probability,
  }) {
    return PdBurst(
      time: time ?? this.time,
      count: count ?? this.count,
      countMax: countMax ?? this.countMax,
      cycles: cycles ?? this.cycles,
      interval: interval ?? this.interval,
      probability: probability ?? this.probability,
    );
  }
}

/// What particles spawned by a sub-emitter take from their parent (Unity's
/// sub-emitter Inherit).
enum PdSubInherit {
  /// Start color multiplied by the parent's current color.
  color,

  /// Start size multiplied by the parent's drawn size / 100 px (1 Unity
  /// unit = 100 px).
  size,

  /// Parent's current rotation added to the start rotation.
  rotation,

  /// Lifetime multiplied by the parent's remaining lifetime fraction
  /// (approximation of Unity's Inherit Lifetime).
  lifetime,
}

/// Systems spawned where particles are born or die (Unity's Sub Emitters).
/// Death: the sub-system's bursts fire once where the particle died. Birth:
/// its bursts fire once where the particle is born, and its continuous rates
/// (ratePerSecond, rateOverDistance) emit along the particle's path while it
/// lives.
class PdSubEmitters {
  /// Primary system triggered at each birth.
  final ParticleData? birth;

  /// Primary system triggered at each death.
  final ParticleData? death;

  /// Fraction (0..1) of particles that trigger the sub-emitters (Unity's
  /// Emit Probability); the same particles trigger birth and death.
  final double probability;

  /// What the new particles take from their parent.
  final Set<PdSubInherit> inherit;

  /// More systems spawned with [birth] / [death] (Unity's sub-emitter list
  /// can hold several of each kind, e.g. an explosion and a flash on death).
  final List<ParticleData> births;

  /// Additional systems triggered at death.
  final List<ParticleData> deaths;

  /// Creates a set of systems triggered by births and deaths.
  const PdSubEmitters({
    this.birth,
    this.death,
    this.probability = 1,
    this.inherit = const {},
    this.births = const [],
    this.deaths = const [],
  });

  /// [birth] then [births]; [death] then [deaths].
  Iterable<ParticleData> get allBirths sync* {
    if (birth != null) yield birth!;
    yield* births;
  }

  /// All death systems, starting with the primary one.
  Iterable<ParticleData> get allDeaths sync* {
    if (death != null) yield death!;
    yield* deaths;
  }

  /// Whether any birth systems are configured.
  bool get hasBirth => birth != null || births.isNotEmpty;

  /// Whether any death systems are configured.
  bool get hasDeath => death != null || deaths.isNotEmpty;

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() {
    const d = PdSubEmitters();
    return _dCall('PdSubEmitters', [
      _Arg.named('birth', birth?.toDart()),
      _Arg.named('death', death?.toDart()),
      _named('probability', _dDouble(probability), _dDouble(d.probability)),
      _named('inherit', _dSet(inherit), _dSet(d.inherit)),
      if (births.isNotEmpty)
        _Arg.named('births', _dList([for (final b in births) b.toDart()])),
      if (deaths.isNotEmpty)
        _Arg.named('deaths', _dList([for (final b in deaths) b.toDart()])),
    ]);
  }

  /// A copy with the given fields replaced (nullable fields can't be cleared
  /// this way; build a new object for that).
  PdSubEmitters copyWith({
    ParticleData? birth,
    ParticleData? death,
    double? probability,
    Set<PdSubInherit>? inherit,
    List<ParticleData>? births,
    List<ParticleData>? deaths,
  }) {
    return PdSubEmitters(
      birth: birth ?? this.birth,
      death: death ?? this.death,
      probability: probability ?? this.probability,
      inherit: inherit ?? this.inherit,
      births: births ?? this.births,
      deaths: deaths ?? this.deaths,
    );
  }
}
