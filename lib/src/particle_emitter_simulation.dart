part of particle_studio;

/// Simulation internals of [ParticleEmitter]: transform, textures and running particles.
extension _ParticleEmitterSimulation on ParticleEmitter {
  /// Moves the simulation [diff] ms forward.
  void _advance(double diff) {
    _nowMs += diff;
    _tickMs = diff;
    final moved = _updateGlobalTransform();
    _updateRunningParticles();
    _flushPendingEmits();
    _emitNewParticles(diff, moved);
    _checkIfDone();
    _notifyIfVisible();
  }

  /// Local px -> root-overlay point with the current tick's transform; the
  /// point itself when the transform is degenerate (zero scale).
  Offset _localToGlobal(double x, double y) {
    final det = _ga * _gd - _gb * _gc;
    if (det.abs() < 1e-12) return Offset(x, y);
    final ix = (_gd * x - _gc * y) / det;
    final iy = (_ga * y - _gb * x) / det;
    return Offset(globalOrigin.dx + ix, globalOrigin.dy + iy);
  }

  //! Systems

  void _refreshKeep() {
    final keep = <ParticleData>{};
    void add(ParticleData data, int depth) {
      if (depth > 4 || !keep.add(data)) return;
      final subs = data.subEmitters;
      for (final sub in subs.allBirths) {
        add(sub, depth + 1);
      }
      for (final sub in subs.allDeaths) {
        add(sub, depth + 1);
      }
    }

    for (final data in particlesData) {
      add(data, 0);
    }
    _keep = keep;
  }

  void _initParticleData(ParticleData particleData) {
    if (!particles.containsKey(particleData)) {
      particles[particleData] = [];
      _drawOrder = null;
      _simulationLists = null;
    }
    _systems[particleData] = _SystemState()
      ..random = ParticleEmitter._randomFor(particleData)
      ..delayLeft = particleData.settings.time.startDelay.inMicroseconds / 1000;
    _prepareTextures(particleData);
    final subEmitters = particleData.subEmitters;
    for (final sub in subEmitters.allBirths) {
      _prepareTextures(sub);
    }
    for (final sub in subEmitters.allDeaths) {
      _prepareTextures(sub);
    }
  }

  /// Every texture a config draws with: its shape's, then its trail's.
  List<String> _texturePathsOf(ParticleData data) {
    final trailTexture = data.settings.trail?.texture;
    return [...data.settings.shape.texturePaths, ?trailTexture];
  }

  void _prepareTextures(ParticleData particleData) {
    if (_setDraw(particleData)) return;
    for (final path in _texturePathsOf(particleData)) {
      if (ParticleEmitter.particlesTextures.containsKey(path)) continue;
      ParticleEmitter.loadTexture(path).then(
        (_) {
          _setDraw(particleData);
        },
        onError: (Object error, StackTrace stack) {
          if (!ParticleEmitter._failedTextures.add(path)) return;
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stack,
              library: 'particle_studio',
              context: ErrorDescription('loading the particle texture "$path"'),
            ),
          );
        },
      );
    }
  }

  /// Creates the config's draw once all its textures are cached; true when
  /// it is ready.
  bool _setDraw(ParticleData particleData) {
    if (particlesDraw.containsKey(particleData)) return true;
    final images = <ui.Image>[];
    for (final path in particleData.settings.shape.texturePaths) {
      final image = ParticleEmitter.particlesTextures[path];
      if (image == null) return false;
      images.add(image);
    }
    final trailPath = particleData.settings.trail?.texture;
    ui.Image? trailImage;
    if (trailPath != null) {
      trailImage = ParticleEmitter.particlesTextures[trailPath];
      if (trailImage == null) return false;
    }
    particlesDraw[particleData] = ParticleDraw.multi(
      images,
      trailImage: trailImage,
    ).._plan = _ParticlePlan(particleData.settings, images.first);
    return true;
  }

  bool _texturesFailed(ParticleData particleData) => _texturePathsOf(
    particleData,
  ).any(ParticleEmitter._failedTextures.contains);

  //! Simulation

  double _updateGlobalTransform() {
    final toGlobal = this.toGlobal;
    final toLocal = this.toLocal;
    if (toGlobal == null || toLocal == null || !_needsGlobalTransform) {
      return 0;
    }
    final origin = toGlobal(Offset.zero);
    final ex = toLocal(origin + const Offset(1, 0));
    final ey = toLocal(origin + const Offset(0, 1));
    globalOrigin = origin;
    _ga = ex.dx;
    _gb = ex.dy;
    _gc = ey.dx;
    _gd = ey.dy;
    final last = _lastGlobalOrigin;
    _prevGlobalOrigin = last ?? origin;
    _lastGlobalOrigin = origin;
    final shift = last == null ? Offset.zero : worldShift(last);
    if (last == null || _tickMs <= 0) {
      _emitterVx = 0;
      _emitterVy = 0;
    } else {
      _emitterVx = -shift.dx * 1000 / _tickMs;
      _emitterVy = -shift.dy * 1000 / _tickMs;
    }
    return shift.distance;
  }

  /// Root-overlay origin at [timeMs] inside the current tick, between the
  /// previous tick's origin and the current one.
  Offset _worldOriginAt(double timeMs) {
    final prev = _prevGlobalOrigin;
    if (prev == null || _tickMs <= 0) return globalOrigin;
    final t = (timeMs - (_nowMs - _tickMs)) / _tickMs;
    if (t >= 1) return globalOrigin;
    if (t <= 0) return prev;
    return Offset.lerp(prev, globalOrigin, t)!;
  }

  bool get _needsGlobalTransform {
    for (final data in particles.keys) {
      if (data.settings.simulationSpace == ParticleSpace.world ||
          data.settings.inheritVelocity != null ||
          data.emission.rateOverDistance > 0 ||
          data.settings.trail?.worldSpace == true) {
        return true;
      }
    }
    return false;
  }

  void _updateRunningParticles() {
    _updateAttractorTargets();
    final lists = _simulationLists ??= particles.values.toList(growable: false);
    for (final list in lists) {
      // By index: death sub-emitters may append to the list meanwhile.
      for (var i = 0, n = list.length; i < n; i++) {
        final p = list[i];
        final fromX = p.renderX;
        final fromY = p.renderY;
        p.update(_nowMs);
        final subs = p.data.subEmitters;
        if (subs.hasBirth && !p.isDead && p._triggersSubs && !_silent) {
          var slot = 0;
          for (final birthSub in subs.allBirths) {
            _emitFollowing(birthSub, p, fromX, fromY, slot++);
          }
        }
      }
      // Compact once per frame (keeps spawn order, O(n)) and recycle the
      // dead ones before anything new is emitted this tick.
      _recycleDead(list);
    }
    if (_orphanTrails.isNotEmpty) {
      final now = _nowMs;
      _orphanTrails.removeWhere((data, trails) {
        final lifetimeMs = (data.settings.trail?.lifetime ?? 0) * 1000;
        trails.removeWhere((trail) => !trail.prune(now, lifetimeMs));
        return trails.isEmpty;
      });
    }
    _dropStaleConfigs();
  }

  /// Forgets configs that were replaced (onChangeParticlesData) or
  /// sub-emitters once their particles are gone.
  void _dropStaleConfigs() {
    if (particles.length <= _keep.length) return;
    particles.removeWhere((data, list) {
      if (_keep.contains(data) ||
          list.isNotEmpty ||
          _orphanTrails.containsKey(data)) {
        return false;
      }
      particlesDraw.remove(data);
      _systems.remove(data);
      _attractorTargets.remove(data);
      _drawOrder = null;
      _simulationLists = null;
      return true;
    });
  }

  void _updateAttractorTargets() {
    _attractorTargets.clear();
    for (final data in particles.keys) {
      final attractor = data.movement.attractor;
      if (attractor == null || particles[data]!.isEmpty) continue;
      _attractorTargets[data] = _localAttractorTarget(attractor);
    }
  }

  Offset _localAttractorTarget(PdMovementAttractor attractor) {
    final target = attractor.target();
    return toLocal?.call(target) ?? target - position;
  }

  //! Emission
}
