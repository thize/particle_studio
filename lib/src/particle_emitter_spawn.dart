part of particle_studio;

/// Emission, spawning and lifecycle internals of [ParticleEmitter].
extension _ParticleEmitterSpawn on ParticleEmitter {
  void _flushPendingEmits() {
    if (_pendingEmits.isEmpty) return;
    final pending = List.of(_pendingEmits);
    _pendingEmits.clear();
    for (final (data, count, at) in pending) {
      emit(count, at: at, data: data);
    }
  }

  void _emitNewParticles(double diff, double moved) {
    if (!_isRunning) return;
    for (final particleData in particlesData) {
      final state = _systems[particleData];
      // The clock of a system waits for its textures.
      if (state == null || !particlesDraw.containsKey(particleData)) continue;
      if (!state.prewarmed) {
        state.prewarmed = true;
        final time = particleData.settings.time;
        if (time.prewarm && time.loop) _prewarm(particleData, state);
      }
      _advanceSystem(particleData, state, diff, moved);
    }
  }

  /// Moves a system's clock by [diff] ms: start delay first (once), then
  /// loops of `duration`, emitting what each stretch of time owes.
  void _advanceSystem(
    ParticleData particleData,
    _SystemState state,
    double diff,
    double moved,
  ) {
    final time = particleData.settings.time;
    final duration = time.duration.inMicroseconds / 1000;
    var rest = diff;
    // Emitter time where this stretch starts.
    var cursor = _nowMs - diff;
    if (state.delayLeft > 0) {
      final wait = min(state.delayLeft, rest);
      state.delayLeft -= wait;
      rest -= wait;
      cursor += wait;
      if (state.delayLeft > 0) return;
    }
    if (state.emissionDone) return;
    var movedLeft = moved;
    while (true) {
      final from = state.loopTime;
      final left = duration - from;
      final step = rest < left ? rest : (left > 0 ? left : 0.0);
      // Land exactly on the end of the loop (no float drift).
      state.loopTime = step == left ? duration : from + step;
      rest -= step;
      state.emitTimeMs += step;
      _emitWindow(particleData, state, from, state.loopTime, cursor, movedLeft);
      cursor += step;
      movedLeft = 0;
      if (state.loopTime < duration) break;
      if (!time.loop) {
        state.emissionDone = true;
        break;
      }
      // Next loop.
      state.loopTime = 0;
      state.lastBurstCheck = -1;
      state.emittedOverDuration = 0;
      // Runs once more even with no time left, so bursts at the start of
      // the new loop fire on this tick.
      if (duration <= 0) break;
    }
  }

  /// Emits what loop time (from, to] owes: bursts, continuous rates and
  /// rate over distance ([moved] local px). [startMs] is the emitter time of
  /// [from]; particles are born at their own time inside the window.
  void _emitWindow(
    ParticleData particleData,
    _SystemState state,
    double from,
    double to,
    double startMs,
    double moved,
  ) {
    final emission = particleData.emission;
    final endMs = startMs + (to - from);
    // Global low-end knob (ParticleImage.emissionScale); 1 changes nothing.
    final scale = ParticleImage.emissionScale;
    if (emission.bursts.isNotEmpty && to > state.lastBurstCheck) {
      for (final burst in emission.bursts) {
        final interval = burst.interval.inMicroseconds / 1000;
        final cycles = burst.cycles <= 0 && interval <= 0 ? 1 : burst.cycles;
        for (var k = 0; cycles <= 0 || k < cycles; k++) {
          final at = burst.time.inMicroseconds / 1000 + k * interval;
          if (at > to) break;
          if (at > state.lastBurstCheck) {
            final birth = at <= from ? startMs : startMs + (at - from);
            _spawn(
              particleData,
              state,
              ParticleImage.scaledEmissionCount(
                burst.roll(state.random),
                scale,
              ),
              from: birth,
              to: birth,
              windowEnd: endMs,
            );
          }
        }
      }
      state.lastBurstCheck = to;
    }
    // Continuous rates; fractions carry over between ticks.
    state.rateCarry +=
        emission.ratePerSecond * scale * (to - from) / 1000 +
        emission.rateOverDistance * scale * moved;
    final owed = (state.rateCarry + 1e-9).floor();
    if (owed > 0) {
      state.rateCarry -= owed;
      _spawn(
        particleData,
        state,
        owed,
        from: startMs,
        to: endMs,
        windowEnd: endMs,
      );
    }
    final overDuration = ParticleImage.scaledEmissionCount(
      emission.rateOverDuration,
      scale,
    );
    if (overDuration > 0) {
      final duration =
          particleData.settings.time.duration.inMicroseconds / 1000;
      final target = duration <= 0
          ? overDuration
          : min((overDuration * to / duration).round(), overDuration);
      if (target > state.emittedOverDuration) {
        _spawn(
          particleData,
          state,
          target - state.emittedOverDuration,
          from: startMs,
          to: endMs,
          windowEnd: endMs,
        );
        state.emittedOverDuration = target;
      }
    }
  }

  /// Simulates one full loop up front (Unity's Prewarm), without events.
  void _prewarm(ParticleData particleData, _SystemState state) {
    final now = _nowMs;
    final tickMs = _tickMs;
    final duration = particleData.settings.time.duration.inMicroseconds / 1000;
    final list = particles[particleData]!;
    state.delayLeft = 0;
    // No tick is running: birth origins are the current ones.
    _tickMs = 0;
    _silent = true;
    const step = 33.0;
    var t = now - duration;
    while (t < now) {
      final dt = min(step, now - t);
      t += dt;
      _nowMs = t;
      for (var i = 0, n = list.length; i < n; i++) {
        list[i].update(t);
      }
      _recycleDead(list);
      _advanceSystem(particleData, state, dt, 0);
    }
    _nowMs = now;
    _tickMs = tickMs;
    _silent = false;
  }

  /// Spawns [count] particles born evenly over emitter time [from]..[to]
  /// (default: now); [windowEnd] is the emitter time the system's
  /// `emitTimeMs` refers to.
  void _spawn(
    ParticleData particleData,
    _SystemState state,
    int count, {
    Offset? origin,
    double? from,
    double? to,
    double? windowEnd,
    Particle? parent,
  }) {
    final list = particles[particleData];
    if (list == null || !particlesDraw.containsKey(particleData)) return;
    final settings = particleData.settings;
    final maxParticles = ParticleImage.scaledEmissionCount(
      settings.maxParticles,
      ParticleImage.emissionScale,
    );
    var room = maxParticles - list.length;
    if (room < count && settings.ringBuffer != ParticleRingBuffer.disabled) {
      // Replace the oldest live particles.
      var need = min(count, maxParticles) - room;
      for (var i = 0; i < list.length && need > 0; i++) {
        final particle = list[i];
        if (particle.isDead) continue;
        particle.kill();
        need--;
        room++;
      }
    }
    final total = min(count, room);
    final end = to ?? _nowMs;
    final start = from ?? end;
    final emitEnd = windowEnd ?? end;
    for (var i = 0; i < total; i++) {
      // The last one is born at the end of the window.
      final birth = start + (end - start) * (i + 1) / total;
      // Set on every particle: a birth sub-emitter may spawn in between.
      final emitMs = state.emitTimeMs - (emitEnd - birth);
      _emitContext
        ..time = (emitMs > 0 ? emitMs : 0) / 1000
        ..index = i
        ..count = total
        ..random = state.random;
      _addParticle(particleData, state, list, origin, birth, parent: parent);
    }
  }

  void _addParticle(
    ParticleData particleData,
    _SystemState state,
    List<Particle> list,
    Offset? origin,
    double birth, {
    Particle? parent,
  }) {
    final particle = _pool.isNotEmpty
        ? _pool.removeLast()
        : Particle(data: particleData);
    list.add(particle);
    particle.setInitialData(
      totalElapsedMillis: birth,
      emitter: this,
      widgetRotation: widgetRotation,
      data: particleData,
      origin: origin,
      worldOrigin: _worldOriginAt(birth),
      index: state.spawned++,
      random: state.random,
      parent: parent,
      inherit: parent?.data.subEmitters.inherit ?? const {},
    );
    final events = particleData.events;
    final subEmitters = particleData.subEmitters;
    particle._triggersSubs =
        subEmitters.probability >= 1 ||
        state.random.nextDouble() < subEmitters.probability;
    // Removal from `particles` and recycling happen in the per-frame
    // compaction (_updateRunningParticles) or in kill().
    final needsDeath =
        events.onEachParticleFinished != null ||
        events.onFirstParticleFinished != null ||
        events.onParticleDeath != null ||
        subEmitters.hasDeath ||
        (particle.hasTrail &&
            particleData.settings.trail?.dieWithParticle == false);
    particle.onDead = needsDeath
        ? _deathHandler(particle, particleData, state)
        : null;
    if (!_silent) {
      events.onEachParticleStart?.call();
      events.onParticleBirth?.call(_info(particle));
      if (subEmitters.hasBirth && particle._triggersSubs) {
        for (final birthSub in subEmitters.allBirths) {
          _emitSub(birthSub, particle.position, parent: particle);
        }
      }
    }
    // Born earlier in this tick: catch up to now (sub-frame emission).
    if (birth < _nowMs && !particle.isDead) particle.update(_nowMs);
  }

  void Function(bool) _deathHandler(
    Particle particle,
    ParticleData particleData,
    _SystemState state,
  ) => (expired) {
    final events = particleData.events;
    final subEmitters = particleData.subEmitters;
    final trail = particleData.settings.trail;
    if (particle.hasTrail && trail != null && !trail.dieWithParticle) {
      (_orphanTrails[particleData] ??= []).add(particle._detachTrail());
    }
    if (_silent) return;
    events.onEachParticleFinished?.call();
    if (!state.finishedFirst) {
      state.finishedFirst = true;
      events.onFirstParticleFinished?.call();
    }
    events.onParticleDeath?.call(_info(particle));
    if (expired &&
        subEmitters.hasDeath &&
        !isKilled &&
        particle._triggersSubs) {
      for (final death in subEmitters.allDeaths) {
        _emitSub(death, particle.position, parent: particle);
      }
    }
  };

  /// Fires each of [sub]'s bursts once at [origin] (local coordinates).
  void _emitSub(ParticleData sub, Offset origin, {Particle? parent}) {
    // Guards against configs that spawn themselves.
    if (_subDepth > 3) return;
    _subDepth++;
    try {
      if (particles[sub] == null) _initParticleData(sub);
      final state = _systems[sub]!;
      var count = 0;
      for (final burst in sub.emission.bursts) {
        count += burst.roll(state.random);
      }
      _spawn(sub, state, count, origin: origin, parent: parent);
    } finally {
      _subDepth--;
    }
  }

  /// A birth sub-emitter's continuous rates, along [parent]'s path from
  /// ([fromX], [fromY]) this tick.
  void _emitFollowing(
    ParticleData sub,
    Particle parent,
    double fromX,
    double fromY,
    int slot,
  ) {
    final emission = sub.emission;
    if (emission.ratePerSecond <= 0 && emission.rateOverDistance <= 0) return;
    final toX = parent.renderX;
    final toY = parent.renderY;
    final dx = toX - fromX;
    final dy = toY - fromY;
    final carry = parent._subCarry ??= <double>[];
    while (carry.length <= slot) {
      carry.add(0);
    }
    carry[slot] +=
        emission.ratePerSecond * _tickMs / 1000 +
        emission.rateOverDistance * math.sqrt(dx * dx + dy * dy);
    final owed = (carry[slot] + 1e-9).floor();
    if (owed <= 0) return;
    carry[slot] -= owed;
    if (_subDepth > 3) return;
    _subDepth++;
    try {
      if (particles[sub] == null) _initParticleData(sub);
      final state = _systems[sub]!;
      final start = _nowMs - _tickMs;
      for (var j = 0; j < owed; j++) {
        final f = (j + 1) / owed;
        final birth = start + _tickMs * f;
        _spawn(
          sub,
          state,
          1,
          origin: Offset(fromX + dx * f, fromY + dy * f),
          from: birth,
          to: birth,
          parent: parent,
        );
      }
    } finally {
      _subDepth--;
    }
  }

  ParticleInfo _info(Particle particle) {
    final local = particle.position;
    return ParticleInfo(
      data: particle.data,
      position: local,
      globalPosition: toGlobal?.call(local) ?? local + position,
      index: particle.index,
      age: particle.age,
    );
  }

  //! State

  void _checkIfDone() {
    if (_isRunning) {
      final allDone = particlesData.every((particleData) {
        if (particleData.settings.time.loop) return false;
        final state = _systems[particleData];
        return state == null ||
            state.emissionDone ||
            _texturesFailed(particleData);
      });
      if (allDone) controller.stop();
    }
    if (_isEnded && !_hasRunningParticles) {
      kill();
      controller.kill();
      for (final particleData in particlesData) {
        particleData.events.onLastParticleFinished?.call();
      }
    }
  }

  /// Repaints while there is something to draw (and once more to clear).
  void _notifyIfVisible() {
    final hasParticles = _hasRunningParticles;
    if (hasParticles || _paintedLastTick) _notifyListeners();
    _paintedLastTick = hasParticles;
  }

  void _notifyListeners() {
    notifier.repaint();
  }

  bool get _isRunning => controller.state == ParticleState.running;

  bool get _isEnded => controller.state == ParticleState.ended;

  bool get _hasRunningParticles =>
      _orphanTrails.isNotEmpty ||
      _pendingEmits.isNotEmpty ||
      particles.values.any((list) => list.isNotEmpty);
}
