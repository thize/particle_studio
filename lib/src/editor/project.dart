part of '../../particle_editor.dart';

/// Versioned, data-only project files. No source code is evaluated.
abstract final class ParticleProject {
  /// Serializes systems and optional display names to versioned JSON.
  static String encode(List<ParticleData> systems, {List<String>? names}) =>
      jsonEncode({
        'version': 1,
        'systems': systems.map(_pack).toList(),
        'names': ?names,
      });

  /// Reads systems from JSON and throws [FormatException] for invalid projects.
  static List<ParticleData> decode(String source) {
    if (source.length > 2000000) {
      throw const FormatException('Project too large');
    }
    try {
      final root = jsonDecode(source) as Map<String, dynamic>;
      if (root['version'] != 1) {
        throw const FormatException('Unsupported version');
      }
      final systems = (root['systems'] as List)
          .map((Object? item) => _read(item) as ParticleData)
          .toList();
      if (systems.isEmpty || systems.length > 100) {
        throw const FormatException('Expected 1–100 systems');
      }
      var remaining = 100000;
      void validate(ParticleData d, int depth) {
        final s = d.settings, e = d.emission;
        remaining -= s.maxParticles;
        if (depth > 10 ||
            s.maxParticles < 0 ||
            remaining < 0 ||
            s.time.duration.inMilliseconds < 1 ||
            s.time.duration.inSeconds > 300 ||
            e.ratePerSecond < 0 ||
            e.ratePerSecond > 100000 ||
            e.bursts.length > 256 ||
            (d.movement.noise?.octaves ?? 0) > 16 ||
            e.rateOverDuration > 100000) {
          throw const FormatException('Invalid system limits');
        }
        for (final b in e.bursts) {
          if (b.count < 0 ||
              b.count > 100000 ||
              (b.countMax ?? 0) > 100000 ||
              b.cycles > 10000 ||
              b.interval.isNegative) {
            throw const FormatException('Invalid burst');
          }
        }
        final tile = s.shape.tile;
        if (tile != null &&
            (tile.rows < 1 ||
                tile.columns < 1 ||
                tile.rows * tile.columns > 65536)) {
          throw const FormatException('Invalid sprite sheet');
        }
        if (s.shape is PdShapeRandomImage &&
            (s.shape as PdShapeRandomImage).shapePaths.isEmpty) {
          throw const FormatException('No sprites');
        }
        for (final child in [
          ...d.subEmitters.allBirths,
          ...d.subEmitters.allDeaths,
        ]) {
          validate(child, depth + 1);
        }
      }

      for (final system in systems) {
        validate(system, 0);
      }
      return systems;
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Invalid particle project');
    }
  }

  static Object? _pack(Object? v) {
    if (v == null || v is num || v is String || v is bool) return v;
    if (v is Enum) return v.name;
    if (v is Iterable) return v.map(_pack).toList();
    if (v is Curve) {
      return _tweenCurves.entries
          .firstWhere(
            (e) => e.value == v,
            orElse: () => throw const FormatException('Unsupported curve'),
          )
          .key;
    }
    if (v is Color) return v.toARGB32();
    if (v is Duration) return v.inMicroseconds;
    if (v is Offset) return [v.dx, v.dy];
    if (v is Size) return [v.width, v.height];
    if (v is PSize) {
      return ['PSize', _pack(v.width), _pack(v.height), v.squareSize];
    }
    if (v is PdMovement && v.attractor?.targetKey != null) {
      throw const FormatException('Remove runtime attractors before saving');
    }
    if (v is ParticleData &&
        (v.events.onEachParticleStart != null ||
            v.events.onEachParticleFinished != null ||
            v.events.onFirstParticleFinished != null ||
            v.events.onLastParticleFinished != null ||
            v.events.onParticleBirth != null ||
            v.events.onParticleDeath != null)) {
      throw const FormatException('Callbacks cannot be saved');
    }
    if (v is PColorBetween) return ['PColorBetween', _pack(v.a), _pack(v.b)];
    if (v is PColorGradient) {
      return [
        'PColorGradient',
        _pack(v.colors),
        _pack(v.stops),
        _pack(v.curve),
      ];
    }
    if (v is PColorPick) return ['PColorPick', _pack(v.colors)];
    if (v is PColorRandomGradient) {
      return ['PColorRandomGradient', _pack(v.colors), _pack(v.stops)];
    }
    if (v is PColorRange) return ['PColorRange', _pack(v.a), _pack(v.b)];
    if (v is PColorSolid) return ['PColorSolid', _pack(v.color)];
    if (v is PHermiteKey) {
      return [
        'PHermiteKey',
        _pack(v.time),
        _pack(v.value),
        _pack(v.inTangent),
        _pack(v.outTangent),
      ];
    }
    if (v is PKey) {
      return ['PKey', _pack(v.time), _pack(v.value), _pack(v.curve)];
    }
    if (v is PNumBetween) return ['PNumBetween', _pack(v.a), _pack(v.b)];
    if (v is PNumConstant) return ['PNumConstant', _pack(v.value)];
    if (v is PNumCurve) {
      return ['PNumCurve', _pack(v.from), _pack(v.to), _pack(v.curve)];
    }
    if (v is PNumHermite) {
      return ['PNumHermite', _pack(v.keys), _pack(v.multiplier)];
    }
    if (v is PNumKeys) return ['PNumKeys', _pack(v.keys)];
    if (v is PNumRange) return ['PNumRange', _pack(v.min), _pack(v.max)];
    if (v is PNumTween) {
      return ['PNumTween', _pack(v.from), _pack(v.to), _pack(v.curve)];
    }
    if (v is PVec2) return ['PVec2', _pack(v.x), _pack(v.y)];
    if (v is ParticleData) {
      return [
        'ParticleData',
        _pack(v.settings),
        _pack(v.emission),
        _pack(v.movement),
        _pack(v.subEmitters),
      ];
    }
    if (v is PdBurst) {
      return [
        'PdBurst',
        _pack(v.time),
        _pack(v.count),
        _pack(v.countMax),
        _pack(v.cycles),
        _pack(v.interval),
        _pack(v.probability),
      ];
    }
    if (v is PdBySpeed) {
      return [
        'PdBySpeed',
        _pack(v.minSpeed),
        _pack(v.maxSpeed),
        _pack(v.color),
        _pack(v.size),
        _pack(v.sizeY),
        _pack(v.rotation),
      ];
    }
    if (v is PdEmission) {
      return [
        'PdEmission',
        _pack(v.ratePerSecond),
        _pack(v.rateOverDuration),
        _pack(v.rateOverDistance),
        _pack(v.bursts),
        _pack(v.shape),
      ];
    }
    if (v is PdEmissionShapeCircle) {
      return [
        'PdEmissionShapeCircle',
        _pack(v.radius),
        _pack(v.fitRect),
        _pack(v.radiusThickness),
        _pack(v.arc),
        _pack(v.arcRotation),
        _pack(v.arcMode),
        _pack(v.arcSpeed),
        _pack(v.arcSpread),
        _pack(v.randomizeDirection),
        _pack(v.offset),
        _pack(v.rotation),
        _pack(v.scaleX),
        _pack(v.scaleY),
        _pack(v.randomizePosition),
      ];
    }
    if (v is PdEmissionShapeDirectional) {
      return [
        'PdEmissionShapeDirectional',
        _pack(v.angle),
        _pack(v.radius),
        _pack(v.randomizeDirection),
        _pack(v.offset),
        _pack(v.rotation),
        _pack(v.scaleX),
        _pack(v.scaleY),
        _pack(v.randomizePosition),
      ];
    }
    if (v is PdEmissionShapeLine) {
      return [
        'PdEmissionShapeLine',
        _pack(v.length),
        _pack(v.fitRect),
        _pack(v.randomizeDirection),
        _pack(v.offset),
        _pack(v.rotation),
        _pack(v.scaleX),
        _pack(v.scaleY),
        _pack(v.randomizePosition),
      ];
    }
    if (v is PdEmissionShapePoint) {
      return [
        'PdEmissionShapePoint',
        _pack(v.randomizeDirection),
        _pack(v.offset),
        _pack(v.rotation),
        _pack(v.scaleX),
        _pack(v.scaleY),
        _pack(v.randomizePosition),
      ];
    }
    if (v is PdEmissionShapeRectangle) {
      return [
        'PdEmissionShapeRectangle',
        _pack(v.size),
        _pack(v.fitRect),
        _pack(v.emitFrom),
        _pack(v.randomizeDirection),
        _pack(v.offset),
        _pack(v.rotation),
        _pack(v.scaleX),
        _pack(v.scaleY),
        _pack(v.randomizePosition),
      ];
    }
    if (v is PdEmissionShapeSphere) {
      return [
        'PdEmissionShapeSphere',
        _pack(v.radius),
        _pack(v.radiusThickness),
        _pack(v.hemisphere),
        _pack(v.randomizeDirection),
        _pack(v.offset),
        _pack(v.rotation),
        _pack(v.scaleX),
        _pack(v.scaleY),
        _pack(v.randomizePosition),
      ];
    }
    if (v is PdLimitVelocity) {
      return [
        'PdLimitVelocity',
        _pack(v.limit),
        _pack(v.dampen),
        _pack(v.frameRate),
        _pack(v.drag),
        _pack(v.multiplyDragBySize),
        _pack(v.multiplyDragByVelocity),
      ];
    }
    if (v is PdMovement) {
      return [
        'PdMovement',
        _pack(v.velocity),
        _pack(v.gravity),
        _pack(v.vortex),
        _pack(v.noise),
        _pack(v.drag),
        _pack(v.limitVelocity),
        _pack(v.force),
        _pack(v.radial),
        _pack(v.attractor?.targetOffset),
        _pack(v.attractor?.lerp),
      ];
    }
    if (v is PdMovementNoise) {
      return [
        'PdMovementNoise',
        _pack(v.strength),
        _pack(v.strengthY),
        _pack(v.frequency),
        _pack(v.scrollSpeed),
        _pack(v.damping),
        _pack(v.octaves),
        _pack(v.octaveMultiplier),
        _pack(v.octaveScale),
        _pack(v.remap),
        _pack(v.positionAmount),
        _pack(v.rotationAmount),
        _pack(v.sizeAmount),
      ];
    }
    if (v is PdRenderer) {
      return [
        'PdRenderer',
        _pack(v.sortMode),
        _pack(v.stretch),
        _pack(v.flipX),
        _pack(v.flipY),
        _pack(v.filterQuality),
        _pack(v.maxSize),
        _pack(v.sortingOrder),
      ];
    }
    if (v is PdRotation3D) {
      return [
        'PdRotation3D',
        _pack(v.startX),
        _pack(v.startY),
        _pack(v.angularX),
        _pack(v.angularY),
        _pack(v.alignX),
        _pack(v.alignY),
        _pack(v.thickness),
      ];
    }
    if (v is PdSettings) {
      return [
        'PdSettings',
        _pack(v.shape),
        _pack(v.time),
        _pack(v.startSpeed),
        _pack(v.speedOverLifetime),
        _pack(v.startSize),
        _pack(v.sizeOverLifetime),
        _pack(v.sizeOverLifetimeY),
        _pack(v.startRotation),
        _pack(v.rotationOverLifetime),
        _pack(v.angularVelocity),
        _pack(v.startColor),
        _pack(v.colorOverLifetime),
        _pack(v.bySpeed),
        _pack(v.blend),
        _pack(v.maxParticles),
        _pack(v.ringBuffer),
        _pack(v.simulationSpace),
        _pack(v.renderer),
        _pack(v.trail),
        _pack(v.alignToDirection),
        _pack(v.randomSeed),
        _pack(v.inheritVelocity),
        _pack(v.rotation3D),
        _pack(v.randomizeRotationDirection),
      ];
    }
    if (v is PdShapeCircle) return ['PdShapeCircle'];
    if (v is PdShapeImage) {
      return ['PdShapeImage', _pack(v.shapePath), _pack(v.tile)];
    }
    if (v is PdShapeRandomImage) {
      return ['PdShapeRandomImage', _pack(v.shapePaths), _pack(v.tile)];
    }
    if (v is PdShapeSquare) return ['PdShapeSquare'];
    if (v is PdStretch) {
      return ['PdStretch', _pack(v.lengthScale), _pack(v.speedScale)];
    }
    if (v is PdSubEmitters) {
      return [
        'PdSubEmitters',
        _pack(v.birth),
        _pack(v.death),
        _pack(v.probability),
        _pack(v.inherit),
        _pack(v.births),
        _pack(v.deaths),
      ];
    }
    if (v is PdTileFPS) {
      return [
        'PdTileFPS',
        _pack(v.rows),
        _pack(v.columns),
        _pack(v.startFrame),
        _pack(v.fps),
      ];
    }
    if (v is PdTileOverLifetime) {
      return [
        'PdTileOverLifetime',
        _pack(v.rows),
        _pack(v.columns),
        _pack(v.frameOverTime),
        _pack(v.cycles),
      ];
    }
    if (v is PdTileRandomFrame) {
      return ['PdTileRandomFrame', _pack(v.rows), _pack(v.columns)];
    }
    if (v is PdTileStatic) {
      return [
        'PdTileStatic',
        _pack(v.rows),
        _pack(v.columns),
        _pack(v.startFrame),
      ];
    }
    if (v is PdTrail) {
      return [
        'PdTrail',
        _pack(v.ratio),
        _pack(v.lifetime),
        _pack(v.minVertexDistance),
        _pack(v.width),
        _pack(v.colorOverTrail),
        _pack(v.inheritParticleColor),
        _pack(v.dieWithParticle),
        _pack(v.texture),
        _pack(v.textureMode),
        _pack(v.tileLength),
        _pack(v.sizeAffectsWidth),
        _pack(v.worldSpace),
        if (v.rearOffset != 0 || v.minLength != 0) ...[
          v.rearOffset,
          v.minLength,
        ],
      ];
    }
    if (v is PdsTime) {
      return [
        'PdsTime',
        _pack(v.loop),
        _pack(v.prewarm),
        _pack(v.startDelay),
        _pack(v.duration),
        _pack(v.lifetime),
      ];
    }
    throw const FormatException('Unsupported project value');
  }

  static double _number(Object? x) {
    final n = (x as num).toDouble();
    if (!n.isFinite || n.abs() > 1e10) {
      throw const FormatException('Invalid number');
    }
    return n;
  }

  static Object _read(Object? value) {
    final a = value as List<dynamic>;
    switch (a.first) {
      case 'PSize':
        return a[1] == null
            ? PSize.square(_number(a[3]))
            : a[2] == null
            ? PSize.uniform(_read(a[1]) as PNum)
            : PSize(_read(a[1]) as PNum, _read(a[2]) as PNum);
      case 'PColorBetween':
        return PColorBetween(_read(a[1]) as PColor, _read(a[2]) as PColor);
      case 'PColorGradient':
        return PColorGradient(
          (a[1] as List<dynamic>)
              .map((Object? item) => Color(item as int))
              .toList(),
          stops: a[2] == null
              ? null
              : (a[2] as List<dynamic>)
                    .map((Object? item) => _number(item))
                    .toList(),
          curve: _tweenCurves[a[3]]!,
        );
      case 'PColorPick':
        return PColorPick(
          (a[1] as List<dynamic>)
              .map((Object? item) => Color(item as int))
              .toList(),
        );
      case 'PColorRandomGradient':
        return PColorRandomGradient(
          (a[1] as List<dynamic>)
              .map((Object? item) => Color(item as int))
              .toList(),
          stops: a[2] == null
              ? null
              : (a[2] as List<dynamic>)
                    .map((Object? item) => _number(item))
                    .toList(),
        );
      case 'PColorRange':
        return PColorRange(Color(a[1] as int), Color(a[2] as int));
      case 'PColorSolid':
        return PColorSolid(Color(a[1] as int));
      case 'PHermiteKey':
        return PHermiteKey(
          _number(a[1]),
          _number(a[2]),
          inTangent: _number(a[3]),
          outTangent: _number(a[4]),
        );
      case 'PKey':
        return PKey(_number(a[1]), _number(a[2]), curve: _tweenCurves[a[3]]!);
      case 'PNumBetween':
        return PNumBetween(_read(a[1]) as PNum, _read(a[2]) as PNum);
      case 'PNumConstant':
        return PNumConstant(_number(a[1]));
      case 'PNumCurve':
        return PNumCurve(
          _read(a[1]) as PNum,
          _read(a[2]) as PNum,
          curve: _tweenCurves[a[3]]!,
        );
      case 'PNumHermite':
        return PNumHermite(
          (a[1] as List<dynamic>)
              .map((Object? item) => _read(item) as PHermiteKey)
              .toList(),
          multiplier: _number(a[2]),
        );
      case 'PNumKeys':
        return PNumKeys(
          (a[1] as List<dynamic>)
              .map((Object? item) => _read(item) as PKey)
              .toList(),
        );
      case 'PNumRange':
        return PNumRange(_number(a[1]), _number(a[2]));
      case 'PNumTween':
        return PNumTween(
          _number(a[1]),
          _number(a[2]),
          curve: _tweenCurves[a[3]]!,
        );
      case 'PVec2':
        return PVec2(_read(a[1]) as PNum, _read(a[2]) as PNum);
      case 'ParticleData':
        return ParticleData(
          settings: _read(a[1]) as PdSettings,
          emission: _read(a[2]) as PdEmission,
          movement: _read(a[3]) as PdMovement,
          subEmitters: _read(a[4]) as PdSubEmitters,
        );
      case 'PdBurst':
        return PdBurst(
          time: Duration(microseconds: a[1] as int),
          count: a[2] as int,
          countMax: a[3] == null ? null : a[3] as int,
          cycles: a[4] as int,
          interval: Duration(microseconds: a[5] as int),
          probability: _number(a[6]),
        );
      case 'PdBySpeed':
        return PdBySpeed(
          minSpeed: _number(a[1]),
          maxSpeed: _number(a[2]),
          color: a[3] == null ? null : _read(a[3]) as PColor,
          size: a[4] == null ? null : _read(a[4]) as PNum,
          sizeY: a[5] == null ? null : _read(a[5]) as PNum,
          rotation: a[6] == null ? null : _read(a[6]) as PNum,
        );
      case 'PdEmission':
        return PdEmission(
          ratePerSecond: _number(a[1]),
          rateOverDuration: a[2] as int,
          rateOverDistance: _number(a[3]),
          bursts: (a[4] as List<dynamic>)
              .map((Object? item) => _read(item) as PdBurst)
              .toList(),
          shape: _read(a[5]) as PdEmissionShape,
        );
      case 'PdEmissionShapeCircle':
        return PdEmissionShapeCircle(
          radius: _number(a[1]),
          fitRect: a[2] as bool,
          radiusThickness: _number(a[3]),
          arc: _number(a[4]),
          arcRotation: _number(a[5]),
          arcMode: PdArcMode.values.byName(a[6] as String),
          arcSpeed: _number(a[7]),
          arcSpread: _number(a[8]),
          randomizeDirection: _number(a[9]),
          offset: Offset(
            _number((a[10] as List)[0]),
            _number((a[10] as List)[1]),
          ),
          rotation: _number(a[11]),
          scaleX: _number(a[12]),
          scaleY: _number(a[13]),
          randomizePosition: _number(a[14]),
        );
      case 'PdEmissionShapeDirectional':
        return PdEmissionShapeDirectional(
          angle: _number(a[1]),
          radius: _number(a[2]),
          randomizeDirection: _number(a[3]),
          offset: Offset(
            _number((a[4] as List)[0]),
            _number((a[4] as List)[1]),
          ),
          rotation: _number(a[5]),
          scaleX: _number(a[6]),
          scaleY: _number(a[7]),
          randomizePosition: _number(a[8]),
        );
      case 'PdEmissionShapeLine':
        return PdEmissionShapeLine(
          length: _number(a[1]),
          fitRect: a[2] as bool,
          randomizeDirection: _number(a[3]),
          offset: Offset(
            _number((a[4] as List)[0]),
            _number((a[4] as List)[1]),
          ),
          rotation: _number(a[5]),
          scaleX: _number(a[6]),
          scaleY: _number(a[7]),
          randomizePosition: _number(a[8]),
        );
      case 'PdEmissionShapePoint':
        return PdEmissionShapePoint(
          randomizeDirection: _number(a[1]),
          offset: Offset(
            _number((a[2] as List)[0]),
            _number((a[2] as List)[1]),
          ),
          rotation: _number(a[3]),
          scaleX: _number(a[4]),
          scaleY: _number(a[5]),
          randomizePosition: _number(a[6]),
        );
      case 'PdEmissionShapeRectangle':
        return PdEmissionShapeRectangle(
          size: Size(_number((a[1] as List)[0]), _number((a[1] as List)[1])),
          fitRect: a[2] as bool,
          emitFrom: PdEmitFrom.values.byName(a[3] as String),
          randomizeDirection: _number(a[4]),
          offset: Offset(
            _number((a[5] as List)[0]),
            _number((a[5] as List)[1]),
          ),
          rotation: _number(a[6]),
          scaleX: _number(a[7]),
          scaleY: _number(a[8]),
          randomizePosition: _number(a[9]),
        );
      case 'PdEmissionShapeSphere':
        return PdEmissionShapeSphere(
          radius: _number(a[1]),
          radiusThickness: _number(a[2]),
          hemisphere: a[3] as bool,
          randomizeDirection: _number(a[4]),
          offset: Offset(
            _number((a[5] as List)[0]),
            _number((a[5] as List)[1]),
          ),
          rotation: _number(a[6]),
          scaleX: _number(a[7]),
          scaleY: _number(a[8]),
          randomizePosition: _number(a[9]),
        );
      case 'PdLimitVelocity':
        return PdLimitVelocity(
          limit: _read(a[1]) as PNum,
          dampen: _number(a[2]),
          frameRate: _number(a[3]),
          drag: a[4] == null ? null : _read(a[4]) as PNum,
          multiplyDragBySize: a[5] as bool,
          multiplyDragByVelocity: a[6] as bool,
        );
      case 'PdMovement':
        return PdMovement(
          velocity: a[1] == null ? null : _read(a[1]) as PVec2,
          gravity: a[2] == null ? null : _read(a[2]) as PNum,
          vortex: a[3] == null ? null : _read(a[3]) as PNum,
          noise: a[4] == null ? null : _read(a[4]) as PdMovementNoise,
          drag: a[5] == null ? null : _read(a[5]) as PNum,
          limitVelocity: a[6] == null ? null : _read(a[6]) as PdLimitVelocity,
          force: a[7] == null ? null : _read(a[7]) as PVec2,
          radial: a[8] == null ? null : _read(a[8]) as PNum,
          attractor: a.length < 10 || a[9] == null
              ? null
              : PdMovementAttractor.fixed(
                  Offset(
                    _number((a[9] as List)[0]),
                    _number((a[9] as List)[1]),
                  ),
                  lerp: _read(a[10]) as PNum,
                ),
        );
      case 'PdMovementNoise':
        return PdMovementNoise(
          strength: _read(a[1]) as PNum,
          strengthY: a[2] == null ? null : _read(a[2]) as PNum,
          frequency: _number(a[3]),
          scrollSpeed: _number(a[4]),
          damping: a[5] as bool,
          octaves: a[6] as int,
          octaveMultiplier: _number(a[7]),
          octaveScale: _number(a[8]),
          remap: a[9] == null ? null : _read(a[9]) as PNum,
          positionAmount: _number(a[10]),
          rotationAmount: _number(a[11]),
          sizeAmount: _number(a[12]),
        );
      case 'PdRenderer':
        return PdRenderer(
          sortMode: ParticleSortMode.values.byName(a[1] as String),
          stretch: a[2] == null ? null : _read(a[2]) as PdStretch,
          flipX: _number(a[3]),
          flipY: _number(a[4]),
          filterQuality: FilterQuality.values.byName(a[5] as String),
          maxSize: a[6] == null ? null : _number(a[6]),
          sortingOrder: a[7] as int,
        );
      case 'PdRotation3D':
        return PdRotation3D(
          startX: _read(a[1]) as PNum,
          startY: _read(a[2]) as PNum,
          angularX: _read(a[3]) as PNum,
          angularY: _read(a[4]) as PNum,
          alignX: _number(a[5]),
          alignY: _number(a[6]),
          thickness: _number(a[7]),
        );
      case 'PdSettings':
        return PdSettings(
          shape: _read(a[1]) as PdShape,
          time: _read(a[2]) as PdsTime,
          startSpeed: _read(a[3]) as PNum,
          speedOverLifetime: _read(a[4]) as PNum,
          startSize: _read(a[5]) as PSize,
          sizeOverLifetime: _read(a[6]) as PNum,
          sizeOverLifetimeY: a[7] == null ? null : _read(a[7]) as PNum,
          startRotation: _read(a[8]) as PNum,
          rotationOverLifetime: _read(a[9]) as PNum,
          angularVelocity: _read(a[10]) as PNum,
          startColor: _read(a[11]) as PColor,
          colorOverLifetime: a[12] == null ? null : _read(a[12]) as PColor,
          bySpeed: a[13] == null ? null : _read(a[13]) as PdBySpeed,
          blend: ParticleBlend.values.byName(a[14] as String),
          maxParticles: a[15] as int,
          ringBuffer: ParticleRingBuffer.values.byName(a[16] as String),
          simulationSpace: ParticleSpace.values.byName(a[17] as String),
          renderer: _read(a[18]) as PdRenderer,
          trail: a[19] == null ? null : _read(a[19]) as PdTrail,
          alignToDirection: a[20] as bool,
          randomSeed: a[21] == null ? null : a[21] as int,
          inheritVelocity: a[22] == null ? null : _read(a[22]) as PNum,
          rotation3D: a[23] == null ? null : _read(a[23]) as PdRotation3D,
          randomizeRotationDirection: _number(a[24]),
        );
      case 'PdShapeCircle':
        return PdShapeCircle();
      case 'PdShapeImage':
        return PdShapeImage(
          a[1] as String,
          tile: a[2] == null ? null : _read(a[2]) as PdTile,
        );
      case 'PdShapeRandomImage':
        return PdShapeRandomImage(
          (a[1] as List<dynamic>)
              .map((Object? item) => item as String)
              .toList(),
          tile: a[2] == null ? null : _read(a[2]) as PdTile,
        );
      case 'PdShapeSquare':
        return PdShapeSquare();
      case 'PdStretch':
        return PdStretch(lengthScale: _number(a[1]), speedScale: _number(a[2]));
      case 'PdSubEmitters':
        return PdSubEmitters(
          birth: a[1] == null ? null : _read(a[1]) as ParticleData,
          death: a[2] == null ? null : _read(a[2]) as ParticleData,
          probability: _number(a[3]),
          inherit: (a[4] as List<dynamic>)
              .map((Object? item) => PdSubInherit.values.byName(item as String))
              .toSet(),
          births: (a[5] as List<dynamic>)
              .map((Object? item) => _read(item) as ParticleData)
              .toList(),
          deaths: (a[6] as List<dynamic>)
              .map((Object? item) => _read(item) as ParticleData)
              .toList(),
        );
      case 'PdTileFPS':
        return PdTileFPS(
          rows: a[1] as int,
          columns: a[2] as int,
          startFrame: _read(a[3]) as PNum,
          fps: a[4] as int,
        );
      case 'PdTileOverLifetime':
        return PdTileOverLifetime(
          rows: a[1] as int,
          columns: a[2] as int,
          frameOverTime: _read(a[3]) as PNum,
          cycles: a[4] as int,
        );
      case 'PdTileRandomFrame':
        return PdTileRandomFrame(rows: a[1] as int, columns: a[2] as int);
      case 'PdTileStatic':
        return PdTileStatic(
          rows: a[1] as int,
          columns: a[2] as int,
          startFrame: _read(a[3]) as PNum,
        );
      case 'PdTrail':
        return PdTrail(
          ratio: _number(a[1]),
          lifetime: _number(a[2]),
          minVertexDistance: _number(a[3]),
          width: _read(a[4]) as PNum,
          colorOverTrail: _read(a[5]) as PColor,
          inheritParticleColor: a[6] as bool,
          dieWithParticle: a[7] as bool,
          texture: a[8] == null ? null : a[8] as String,
          textureMode: PdTrailTextureMode.values.byName(a[9] as String),
          tileLength: _number(a[10]),
          sizeAffectsWidth: a[11] as bool,
          worldSpace: a[12] as bool,
          rearOffset: a.length > 13 ? _number(a[13]) : 0,
          minLength: a.length > 14 ? _number(a[14]) : 0,
        );
      case 'PdsTime':
        return PdsTime(
          loop: a[1] as bool,
          prewarm: a[2] as bool,
          startDelay: Duration(microseconds: a[3] as int),
          duration: Duration(microseconds: a[4] as int),
          lifetime: _read(a[5]) as PNum,
        );
      default:
        throw const FormatException('Unknown project object');
    }
  }
}
