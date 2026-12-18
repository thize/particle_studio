part of particle_studio;

/// Playback state shared by a controller and its emitter.
enum ParticleState {
  /// The emitter can spawn particles.
  running,

  /// Emission has stopped and existing particles can finish.
  ended,

  /// Playback has been cleared.
  killed,
}

/// The `ParticleController` class is part of the particle_studio library and is used to manage the state of particle animations.
/// It allows for controlling the state of particles, whether they are running, ended, or killed.
/// This class also supports the addition and removal of listeners that respond to state changes.
class ParticleController {
  /// Current playback state.
  ParticleState state = ParticleState.killed;

  /// false draws older particles on top (like ParticleSortMode.oldestOnTop
  /// for every system).
  final bool newParticlesAtTop;
  final bool _autoStart;

  final List<VoidCallback?> _listeners = List<VoidCallback?>.empty(
    growable: true,
  );

  bool _paused = false;

  /// True while frozen by [pause].
  bool get isPaused => _paused;

  /// Particles alive in the attached ParticleImage.
  int get particleCount => _host?._emitter.liveCount ?? 0;

  /// Simulation clock, in seconds.
  double get seconds => (_host?._emitter._nowMs ?? 0) / 1000;

  /// Enables optional CPU diagnostics for the attached widget.
  bool collectTimings = false;
  final _updateTimer = Stopwatch();
  final _paintTimer = Stopwatch();
  int _ticks = 0;
  int _paintCount = 0;

  /// Completed particle paint passes with [collectTimings] enabled.
  /// This counts CPU recording, independently of GPU presentation.
  int get paintCount => _paintCount;

  /// Number of updates while recording metrics.
  int get ticks => _ticks;

  /// Last update, excluding rasterization.
  int get updateMicros => _updateTimer.elapsedMicroseconds;

  /// Last picture recording, excluding rasterization.
  int get paintMicros => _paintTimer.elapsedMicroseconds;

  /// Inactive particles retained for reuse.
  int get pooled => _host?._emitter._pool.length ?? 0;

  /// Sprite batches with visible content.
  int get batches =>
      _host?._emitter.particlesDraw.values.fold<int>(
        0,
        (sum, d) => sum + d._batches.where((b) => b.count > 0).length,
      ) ??
      0;

  /// Live and detached ribbons.
  int get trails {
    final e = _host?._emitter;
    if (e == null) return 0;
    var count = 0;
    for (final list in e.particles.values) {
      if (list.isEmpty || list.first.data.settings.trail == null) continue;
      for (final p in list) {
        if ((p._trail?.length ?? 0) > 1) count++;
      }
    }
    for (final list in e._orphanTrails.values) {
      count += list.length;
    }
    return count;
  }

  /// The widget showing this controller, while it is mounted.
  _ParticleImageState? _host;

  /// Creates a controller that starts on attachment by default.
  ParticleController({bool autoStart = true, this.newParticlesAtTop = true})
    : _autoStart = autoStart;

  /// Starts playback on attachment when automatic playback is enabled.
  void onInit() {
    if (_autoStart) start();
  }

  /// Requests emission from the attached system.
  void start() {
    _changeState(ParticleState.running);
  }

  /// Stops emission and lets live particles finish.
  void stop() {
    _changeState(ParticleState.ended);
  }

  /// Terminates active playback and clears live particles.
  void kill() {
    _changeState(ParticleState.killed);
  }

  /// Freezes the simulation where it is (Unity's Pause); [resume] goes on
  /// from the same spot.
  void pause() {
    if (_paused) return;
    _paused = true;
    _notify();
  }

  /// Continues a paused simulation from its current time.
  void resume() {
    if (!_paused) return;
    _paused = false;
    _notify();
  }

  void _changeState(ParticleState newState) {
    if (state == newState) return;
    state = newState;
    _notify();
  }

  void _notify() {
    // Copy: a listener may remove itself (e.g. ParticleFx when it ends).
    for (final listener in List.of(_listeners)) {
      listener?.call();
    }
  }

  /// Registers a callback for playback changes.
  void addListener(VoidCallback listener) {
    _listeners.add(listener);
  }

  /// Unregisters a playback callback.
  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  /// Spawns [count] particles now (Unity's Emit), of [data] (default: every
  /// system of the widget) at the local point [at]. Works while stopped:
  /// they play out and the effect ends again. Needs a mounted ParticleImage.
  void emit(int count, {Offset? at, ParticleData? data}) =>
      _host?._emit(count, at, data);

  /// Jumps the effect [time] forward at once, without events (Unity's
  /// Simulate); [restart] starts it over first. After [pause] it works as a
  /// seek.
  void simulate(Duration time, {bool restart = true}) =>
      _host?._simulate(time, restart);
}
