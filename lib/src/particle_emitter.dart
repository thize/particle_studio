part of particle_studio;

/// Per-system emission state (one per ParticleData in an emitter).
class _SystemState {
  /// Start delay still to wait, in ms.
  double delayLeft = 0;

  /// Time into the current loop, in ms.
  double loopTime = 0;

  /// Loop time up to which bursts already fired (-1 = none yet).
  double lastBurstCheck = -1;

  /// Fractional particles owed by ratePerSecond / rateOverDistance.
  double rateCarry = 0;

  /// rateOverDuration particles emitted in the current loop.
  int emittedOverDuration = 0;

  /// A non-looping system that went past its duration.
  bool emissionDone = false;

  bool finishedFirst = false;
  bool prewarmed = false;

  /// Spawn counter (ParticleInfo.index).
  int spawned = 0;

  /// Emission time so far, in ms (arc modes).
  double emitTimeMs = 0;

  /// Draws of this system (seeded when PdSettings.randomSeed is set).
  Random random = ParticleUtils.random;
}

/// The repaint signal of a [ParticleEmitter]. [ChangeNotifier.notifyListeners]
/// is protected, so the emitter repaints through [repaint].
class ParticleEmitterNotifier extends ChangeNotifier {
  /// Creates a notifier that requests repaints from particle painters.
  ParticleEmitterNotifier();

  /// Requests a paint from listeners without rebuilding the widget.
  void repaint() => notifyListeners();
}

/// Manages emission, simulation and rendering resources for one widget.
class ParticleEmitter {
  /// Loaded textures by asset path, shared by every emitter.
  static final Map<String, ui.Image> particlesTextures = {};

  static final Map<String, Future<ui.Image>> _loadingTextures = {};

  static final Set<String> _failedTextures = {};

  /// Loads a texture by path; replace it to load from elsewhere (network,
  /// files) or in tests. Defaults to the asset bundle.
  static Future<ui.Image> Function(String path) textureLoader =
      rootBundle.loadImage;

  /// Longest stretch one tick simulates (Unity's Maximum Delta Time): a
  /// longer gap (app in the background, muted ticker) is dropped instead of
  /// jumping every particle at once.
  static Duration maxDeltaTime = const Duration(milliseconds: 250);

  /// Playback controls for the attached effect.
  ParticleController controller;

  /// Systems played together in the same coordinate space.
  List<ParticleData> particlesData;

  /// Root-overlay position of the widget; only used when [toLocal] /
  /// [toGlobal] are not set (tests).
  Offset position;

  /// Size of the widget; emission shapes are centered in it.
  Size size;

  /// Rotation of the entire effect in degrees.
  double widgetRotation;

  /// Time scale of the simulation (Unity's `simulationSpeed`): 1 is normal,
  /// 0.5 is half speed, 0 freezes it.
  double simulationSpeed;

  /// Creates an emitter driven by the supplied controller.
  ParticleEmitter({
    required this.controller,
    required this.particlesData,
    this.position = Offset.zero,
    this.size = Size.zero,
    this.widgetRotation = 0,
    this.simulationSpeed = 1.0,
  }) : assert(simulationSpeed >= 0);

  /// Signals that a new simulation frame is ready to paint.
  ParticleEmitterNotifier notifier = ParticleEmitterNotifier();

  /// Active particles grouped by system.
  final Map<ParticleData, List<Particle>> particles = {};

  /// Reusable rendering batches grouped by system.
  final Map<ParticleData, ParticleDraw> particlesDraw = {};

  final Map<ParticleData, _SystemState> _systems = {};

  /// Particles alive right now (all systems).
  int get liveCount {
    var count = 0;
    for (final list in particles.values) {
      for (final particle in list) {
        if (!particle.isDead) count++;
      }
    }
    return count;
  }

  /// Cached by [drawOrder]; null when the configs changed.
  List<ParticleData>? _drawOrder;

  /// Configs in drawing order: by `PdRenderer.sortingOrder`, then by when
  /// they were added.
  List<ParticleData> get drawOrder {
    var order = _drawOrder;
    if (order == null) {
      order = particles.keys.toList();
      mergeSort<ParticleData>(
        order,
        compare: (a, b) => a.settings.renderer.sortingOrder.compareTo(
          b.settings.renderer.sortingOrder,
        ),
      );
      _drawOrder = order;
    }
    return order;
  }

  /// Configs whose state and draw stay cached: the current ones and their
  /// sub-emitters.
  Set<ParticleData> _keep = {};

  /// Dead particles are recycled here. The pool belongs to this emitter, so
  /// nothing (configs, event closures, the emitter itself) outlives the
  /// widget.
  final List<Particle> _pool = [];

  // Preserve insertion order even when sub-emitters register during a tick.
  List<List<Particle>>? _simulationLists;

  void _recycleDead(List<Particle> list) {
    var write = 0;
    for (var read = 0; read < list.length; read++) {
      final particle = list[read];
      if (particle.isDead) {
        particle._draw = null;
        particle.onDead = null;
        _pool.add(particle);
      } else {
        if (write != read) list[write] = particle;
        write++;
      }
    }
    if (write != list.length) list.length = write;
  }

  /// Emits asked for before their configs' textures loaded (see [emit]).
  final List<(ParticleData, int, Offset?)> _pendingEmits = [];

  /// Attractor targets in the particles' local space, computed once per tick.
  final Map<ParticleData, Offset> _attractorTargets = {};

  /// Trails of dead particles that keep fading (dieWithParticle: false).
  final Map<ParticleData, List<_OrphanTrail>> _orphanTrails = {};

  /// Handed to the emission shape for each particle born (arc modes).
  final PdEmitContext _emitContext = PdEmitContext();

  /// Converts a root-overlay point into the particles' local space (set by
  /// the widget; honors rotation/scale transforms).
  Offset Function(Offset rootOverlayPoint)? toLocal;

  /// Converts a local point into root-overlay coordinates (set by the
  /// widget).
  Offset Function(Offset localPoint)? toGlobal;

  /// Root-overlay position of the local origin, refreshed every tick while
  /// a system needs it (world simulation space, rateOverDistance).
  Offset globalOrigin = Offset.zero;

  Offset? _lastGlobalOrigin;

  // Linear part of root-overlay -> local, for world-space shifts.
  double _ga = 1;

  double _gb = 0;

  double _gc = 0;

  double _gd = 1;

  /// Emitter velocity in local px/s (from the last tick's movement).
  double _emitterVx = 0;

  double _emitterVy = 0;

  /// True while prewarming: no events and no sub-emitters.
  bool _silent = false;

  int _subDepth = 0;

  bool _paintedLastTick = false;

  /// Emitter clock, in ms (scaled by [simulationSpeed]).
  double _nowMs = 0;

  /// Length of the current tick, in ms (scaled).
  double _tickMs = 0;

  int _lastTickMicros = 0;

  /// Set by [resyncClock]: the next tick only re-reads the ticker's time.
  bool _resyncClock = false;

  /// Origin of the previous tick, to place particles born inside a tick
  /// along the emitter's path (world space).
  Offset? _prevGlobalOrigin;

  //! Textures

  /// Loads [path] once (concurrent callers share the request) and caches it.
  static Future<ui.Image> loadTexture(String path) {
    final cached = particlesTextures[path];
    if (cached != null) return SynchronousFuture(cached);
    return _loadingTextures[path] ??= textureLoader(path)
        .then((image) {
          particlesTextures[path] = image;
          _failedTextures.remove(path);
          return image;
          // A block body: returning the removed future (this very future) from
          // whenComplete would make it wait on itself forever.
        })
        .whenComplete(() {
          _loadingTextures.remove(path);
        });
  }

  /// Loads [paths] into [particlesTextures]; completes once all are in.
  /// Already cached ones are skipped: [loadTexture] answers them with a
  /// `SynchronousFuture`, and `Future.wait` breaks on one placed after a
  /// pending future (it failed with a null check, and the first victory of a
  /// run never showed: its preload threw).
  static Future<void> preloadTextures(List<String> paths) async {
    await Future.wait([
      for (final path in paths)
        if (!particlesTextures.containsKey(path)) loadTexture(path),
    ]);
  }

  /// Drops cached textures (all, or only [paths]). Only call it when no
  /// ParticleImage using them is alive.
  static void clearTextures([List<String>? paths]) {
    for (final path in paths ?? particlesTextures.keys.toList()) {
      particlesTextures.remove(path)?.dispose();
    }
  }

  //! Lifecycle

  /// Initializes playback and prepares the configured systems.
  void init() {
    _refreshKeep();
    _nowMs = 0;
    _tickMs = 0;
    _lastTickMicros = 0;
    _lastGlobalOrigin = null;
    _prevGlobalOrigin = null;
    _emitterVx = 0;
    _emitterVy = 0;
    _drawOrder = null;
    _simulationLists = null;
    for (final particleData in particlesData) {
      _initParticleData(particleData);
    }
    for (final data in _keep) {
      if (!particlesData.contains(data)) _prepareTextures(data);
    }
  }

  /// Starts the emission over (Unity's Play on a stopped system): clocks,
  /// start delays and bursts restart, while live particles keep going.
  void restartEmission() {
    for (final particleData in particlesData) {
      final old = _systems[particleData];
      _systems[particleData] = _SystemState()
        ..random = _randomFor(particleData)
        ..delayLeft =
            particleData.settings.time.startDelay.inMicroseconds / 1000
        ..prewarmed = true
        ..spawned = old?.spawned ?? 0
        ..finishedFirst = old?.finishedFirst ?? false;
    }
  }

  /// Swaps in new particle configs without restarting the emission: a parent
  /// rebuild that recreates the list (or its `ParticleData`s) must not reset
  /// the clock or fire the bursts again. Configs are matched by index; live
  /// particles keep their old config until they die.
  void onChangeParticlesData(List<ParticleData> newParticlesData) {
    final oldParticlesData = particlesData;
    particlesData = newParticlesData;
    _refreshKeep();
    for (var i = 0; i < newParticlesData.length; i++) {
      final newData = newParticlesData[i];
      final oldData = i < oldParticlesData.length ? oldParticlesData[i] : null;
      if (identical(oldData, newData)) continue;
      final state = oldData == null ? null : _systems[oldData];
      _initParticleData(newData);
      // Keeps the clock, bursts and counters.
      if (state != null) _systems[newData] = state;
    }
  }

  /// Terminates active playback and clears live particles.
  void kill() {
    for (final list in particles.values.toList()) {
      for (final particle in list.toList()) {
        particle.kill();
      }
      _pool.addAll(list);
      list.clear();
    }
    _orphanTrails.clear();
    _pendingEmits.clear();
  }

  /// Kills everything without firing events or sub-emitters (the widget is
  /// going away; user callbacks must not run during dispose).
  void dispose() {
    _silent = true;
    kill();
    _silent = false;
    _pool.clear();
    particlesDraw.clear();
  }

  /// Releases recycled particles and spare render buffers. Live particles,
  /// their trails and shared textures are left untouched.
  void trimMemory() {
    _pool.clear();
    for (final draw in particlesDraw.values) {
      draw._trim();
    }
  }

  /// Runs the simulation [ms] forward at once, in 33 ms steps and without
  /// events (Unity's Simulate); [restart] starts it over first.
  void simulate(double ms, {bool restart = true}) {
    _silent = true;
    if (restart) {
      final lastTick = _lastTickMicros;
      kill();
      init();
      _lastTickMicros = lastTick;
    }
    var left = ms;
    while (left > 0) {
      final step = left < 33 ? left : 33.0;
      _advance(step);
      left -= step;
    }
    _silent = false;
    _notifyListeners();
  }

  /// The next tick only re-reads the ticker time (after a pause), so the
  /// paused stretch is not simulated.
  void resyncClock() => _resyncClock = true;

  /// Advances the simulation using cumulative ticker time.
  void onTick(Duration elapsed) {
    final micros = elapsed.inMicroseconds;
    if (_resyncClock) {
      _resyncClock = false;
      _lastTickMicros = micros;
      return;
    }
    var diff = (micros - _lastTickMicros) / 1000;
    _lastTickMicros = micros;
    if (diff < 0) diff = 0;
    final maxMs = maxDeltaTime.inMicroseconds / 1000;
    if (diff > maxMs) diff = maxMs;
    _advance(diff * simulationSpeed);
  }

  /// Attractor target of [data] in the particles' local space.
  Offset attractorTarget(ParticleData data) =>
      _attractorTargets[data] ??
      _localAttractorTarget(data.movement.attractor!);

  /// How far a world-space particle born when the origin was at
  /// [worldOrigin] must be shifted (local px) to stay where it was.
  Offset worldShift(Offset worldOrigin) {
    final dx = worldOrigin.dx - globalOrigin.dx;
    final dy = worldOrigin.dy - globalOrigin.dy;
    if (dx == 0 && dy == 0) return Offset.zero;
    return Offset(dx * _ga + dy * _gc, dx * _gb + dy * _gd);
  }

  /// Generator of a system: a fixed one when the config has a seed, so the
  /// effect plays the same way every time.
  static Random _randomFor(ParticleData data) {
    final seed = data.settings.randomSeed;
    return seed == null ? ParticleUtils.random : Random(seed);
  }

  /// Spawns [count] particles now (Unity's Emit), of [data] (default: every
  /// current config) at local point [at] (default: where the emission shape
  /// puts them). Configs whose textures are still loading emit once ready.
  void emit(int count, {Offset? at, ParticleData? data}) {
    final targets = data == null ? particlesData : [data];
    for (final target in targets) {
      if (particles[target] == null) {
        _initParticleData(target);
        _keep.add(target);
      }
      if (!particlesDraw.containsKey(target)) {
        _pendingEmits.add((target, count, at));
        continue;
      }
      _spawn(target, _systems[target]!, count, origin: at);
    }
    _notifyListeners();
  }

  /// Whether playback has been terminated.
  bool get isKilled => controller.state == ParticleState.killed;
}
