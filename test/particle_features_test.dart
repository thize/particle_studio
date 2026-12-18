import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:particle_studio/particle_studio.dart';

late ui.Image _image;

Future<ui.Image> _solidImage(int size) {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
    Paint()..color = const Color(0xFFFFFFFF),
  );
  return recorder.endRecording().toImage(size, size);
}

const _oneShot = PdEmission(
  bursts: [PdBurst(time: Duration.zero, count: 1)],
  shape: PdEmissionShapePoint(),
);

ParticleData _data({
  PdSettings settings = const PdSettings(
    startSpeed: PNum.constant(0),
    time: PdsTime(
      loop: false,
      duration: Duration(seconds: 1),
      lifetime: PNum.constant(10),
    ),
  ),
  PdEmission emission = const PdEmission(shape: PdEmissionShapePoint()),
  PdMovement movement = const PdMovement(),
  PdEvents events = const PdEvents(),
  PdSubEmitters subEmitters = const PdSubEmitters(),
}) {
  for (final path in settings.shape.texturePaths) {
    ParticleEmitter.particlesTextures.putIfAbsent(path, () => _image);
  }
  return ParticleData(
    settings: settings,
    emission: emission,
    movement: movement,
    events: events,
    subEmitters: subEmitters,
  );
}

ParticleEmitter _emitter(List<ParticleData> data) {
  final controller = ParticleController(autoStart: false)..start();
  return ParticleEmitter(
    controller: controller,
    particlesData: data,
    size: const Size(100, 100),
  )..init();
}

void _run(ParticleEmitter emitter, int from, int to) {
  for (var t = from; t <= to; t += 10) {
    emitter.onTick(Duration(milliseconds: t));
  }
}

/// Paints [emitter] into a 100x100 image and returns pixel ([x], [y]) as
/// ARGB.
Future<int> _pixel(ParticleEmitter emitter, int x, int y) async {
  final recorder = ui.PictureRecorder();
  ParticleImagePainter(
    emitter: emitter,
  ).paint(Canvas(recorder), const Size(100, 100));
  final image = await recorder.endRecording().toImage(100, 100);
  final bytes = (await image.toByteData())!;
  image.dispose();
  final i = (y * 100 + x) * 4;
  return (bytes.getUint8(i + 3) << 24) |
      (bytes.getUint8(i) << 16) |
      (bytes.getUint8(i + 1) << 8) |
      bytes.getUint8(i + 2);
}

Matcher _isRed() => predicate<int>(
  (argb) =>
      (argb >> 24) & 0xff > 240 &&
      (argb >> 16) & 0xff > 240 &&
      (argb >> 8) & 0xff < 16 &&
      argb & 0xff < 16,
  'opaque red',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    _image = await _solidImage(4);
  });

  test('start delay waits once, without a catch-up burst', () {
    var started = 0;
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(
          loop: false,
          startDelay: Duration(milliseconds: 500),
          duration: Duration(seconds: 1),
          lifetime: PNum.constant(10),
        ),
      ),
      emission: const PdEmission(
        ratePerSecond: 100,
        shape: PdEmissionShapePoint(),
      ),
      events: PdEvents(onEachParticleStart: () => started++),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 500);
    expect(started, 0);
    _run(emitter, 510, 600);
    expect(started, 10);
  });

  test('looping systems apply the start delay only once', () {
    final times = <int>[];
    var now = 0;
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(
          loop: true,
          startDelay: Duration(milliseconds: 300),
          duration: Duration(milliseconds: 200),
          lifetime: PNum.constant(0.05),
        ),
      ),
      emission: _oneShot,
      events: PdEvents(onEachParticleStart: () => times.add(now)),
    );
    final emitter = _emitter([data]);
    for (now = 0; now <= 1000; now += 10) {
      emitter.onTick(Duration(milliseconds: now));
    }
    expect(times, [300, 500, 700, 900]);
  });

  test(
    'a texture that fails to load is reported once and ends the system',
    () async {
      final errors = <FlutterErrorDetails>[];
      final previous = FlutterError.onError;
      FlutterError.onError = errors.add;
      addTearDown(() => FlutterError.onError = previous);

      final previousLoader = ParticleEmitter.textureLoader;
      var loads = 0;
      ParticleEmitter.textureLoader = (path) {
        loads++;
        return Future<ui.Image>.delayed(
          const Duration(milliseconds: 5),
          () => throw StateError('missing $path'),
        );
      };
      addTearDown(() => ParticleEmitter.textureLoader = previousLoader);

      final first = ParticleEmitter.loadTexture('missing.png');
      expect(
        identical(first, ParticleEmitter.loadTexture('missing.png')),
        isTrue,
      );
      await expectLater(first, throwsStateError);
      expect(loads, 1);

      const data = ParticleData(
        settings: PdSettings(
          shape: PdShapeImage('missing.png'),
          time: PdsTime(loop: false, duration: Duration(milliseconds: 100)),
        ),
        emission: PdEmission(ratePerSecond: 50),
      );
      final emitter = _emitter([data]);
      _emitter([data]);
      for (var i = 0; i < 20 && errors.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(errors, hasLength(1));
      expect(loads, 2);
      emitter.onTick(Duration.zero);
      expect(emitter.controller.state, ParticleState.killed);
    },
  );

  test('loadTexture completes and caches successful loads', () async {
    final previousLoader = ParticleEmitter.textureLoader;
    var loads = 0;
    ParticleEmitter.textureLoader = (path) {
      loads++;
      return Future<ui.Image>.delayed(
        const Duration(milliseconds: 5),
        () => _image,
      );
    };
    addTearDown(() => ParticleEmitter.textureLoader = previousLoader);

    await ParticleEmitter.preloadTextures(['ok_a.png', 'ok_b.png', 'ok_a.png']);
    expect(loads, 2);
    expect(ParticleEmitter.particlesTextures['ok_a.png'], same(_image));
    await ParticleEmitter.loadTexture('ok_b.png');
    expect(loads, 2);
  });

  test('preloadTextures mixes cached and pending textures', () async {
    final previousLoader = ParticleEmitter.textureLoader;
    ParticleEmitter.textureLoader = (path) =>
        Future<ui.Image>.delayed(const Duration(milliseconds: 5), () => _image);
    addTearDown(() => ParticleEmitter.textureLoader = previousLoader);
    await ParticleEmitter.preloadTextures(['mix_cached.png']);

    // A cached texture after a pending one: Future.wait failed on the cached
    // one's SynchronousFuture, and so did the victory's preload.
    await ParticleEmitter.preloadTextures([
      'mix_a.png',
      'mix_cached.png',
      'mix_b.png',
    ]);
    await ParticleEmitter.preloadTextures([
      'mix_c.png',
      'mix_cached.png',
    ]).catchError((Object _) {});
    expect(
      ParticleEmitter.particlesTextures.keys,
      containsAll(['mix_a.png', 'mix_b.png', 'mix_c.png', 'mix_cached.png']),
    );
  });

  test('maxParticles caps the live particles', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        maxParticles: 20,
        time: PdsTime(
          loop: false,
          duration: Duration(seconds: 1),
          lifetime: PNum.constant(10),
        ),
      ),
      emission: const PdEmission(
        ratePerSecond: 1000,
        shape: PdEmissionShapePoint(),
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 1000);
    expect(emitter.particles[data]!.length, 20);
  });

  test('bursts support cycles, interval, probability and count ranges', () {
    int count(PdBurst burst) {
      var started = 0;
      final data = _data(
        emission: PdEmission(
          bursts: [burst],
          shape: const PdEmissionShapePoint(),
        ),
        events: PdEvents(onEachParticleStart: () => started++),
      );
      _run(_emitter([data]), 0, 1000);
      return started;
    }

    expect(
      count(
        const PdBurst(
          time: Duration.zero,
          count: 2,
          cycles: 3,
          interval: Duration(milliseconds: 100),
        ),
      ),
      6,
    );
    expect(
      count(const PdBurst(time: Duration.zero, count: 5, probability: 0)),
      0,
    );
    expect(
      count(const PdBurst(time: Duration.zero, count: 1, countMax: 3)),
      inInclusiveRange(1, 3),
    );
    expect(
      count(
        const PdBurst(
          time: Duration.zero,
          count: 1,
          cycles: 0,
          interval: Duration(milliseconds: 250),
        ),
      ),
      5,
    );
  });

  test('drag slows particles down exponentially', () {
    double travel(PNum? drag) {
      final data = _data(
        settings: const PdSettings(
          startSpeed: PNum.constant(100),
          time: PdsTime(
            loop: false,
            duration: Duration(seconds: 1),
            lifetime: PNum.constant(10),
          ),
        ),
        emission: const PdEmission(
          bursts: [PdBurst(time: Duration.zero, count: 1)],
          shape: PdEmissionShapeDirectional(angle: 0),
        ),
        movement: PdMovement(drag: drag),
      );
      final emitter = _emitter([data]);
      _run(emitter, 0, 1000);
      return 50 - emitter.particles[data]!.single.position.dy;
    }

    expect(travel(null), closeTo(100, 2));
    // About ∫ 100·e^(-2t) dt over 1 s ≈ 43 px.
    expect(travel(const PNum.constant(2)), closeTo(43, 3));
  });

  test('alignToDirection turns particles toward their movement', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        alignToDirection: true,
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: _oneShot,
      movement: const PdMovement(
        velocity: PVec2(PNum.constant(100), PNum.constant(0)),
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 100);
    expect(emitter.particles[data]!.single.angle, closeTo(math.pi / 2, 1e-6));
  });

  test(
    'world simulation space keeps particles in place when the widget moves',
    () {
      Offset render(ParticleSpace space) {
        var shift = Offset.zero;
        final data = _data(
          settings: PdSettings(
            startSpeed: const PNum.constant(0),
            simulationSpace: space,
            time: const PdsTime(loop: false, lifetime: PNum.constant(10)),
          ),
          emission: _oneShot,
        );
        final emitter = _emitter([data])
          ..toGlobal = ((point) => point + shift)
          ..toLocal = ((point) => point - shift);
        _run(emitter, 0, 50);
        shift = const Offset(30, 0);
        _run(emitter, 60, 100);
        return emitter.particles[data]!.single.position;
      }

      expect(render(ParticleSpace.local), const Offset(50, 50));
      expect(render(ParticleSpace.world), const Offset(20, 50));
    },
  );

  test('rateOverDistance emits as the widget moves', () {
    var shift = Offset.zero;
    var started = 0;
    final data = _data(
      emission: const PdEmission(
        rateOverDistance: 0.5,
        shape: PdEmissionShapePoint(),
      ),
      events: PdEvents(onEachParticleStart: () => started++),
    );
    final emitter = _emitter([data])
      ..toGlobal = ((point) => point + shift)
      ..toLocal = ((point) => point - shift);
    for (var t = 0; t <= 100; t += 10) {
      shift = Offset(t.toDouble(), 0);
      emitter.onTick(Duration(milliseconds: t));
    }
    expect(started, 50);
  });

  test('sub-emitters burst where particles are born and die', () {
    final birthMark = _data(emission: _oneShot);
    final sparks = _data(
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 3)],
        shape: PdEmissionShapePoint(),
      ),
    );
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(
          loop: false,
          duration: Duration(milliseconds: 100),
          lifetime: PNum.constant(0.05),
        ),
      ),
      emission: _oneShot,
      movement: const PdMovement(
        velocity: PVec2(PNum.constant(200), PNum.constant(0)),
      ),
      subEmitters: PdSubEmitters(birth: birthMark, death: sparks),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 200);
    expect(emitter.particles[birthMark]!.single.position, const Offset(50, 50));
    expect(emitter.particles[sparks]!, hasLength(3));
    for (final particle in emitter.particles[sparks]!) {
      // Where the parent died: 50 + 200 px/s × 0.05 s.
      expect(particle.position.dx, closeTo(60, 1));
      expect(particle.position.dy, 50);
    }
  });

  test('sub-emitters inherit color and size', () {
    final sub = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        startColor: PColor.solid(Color(0xFFFFFFFF)),
        startSize: PSize.square(10),
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: _oneShot,
    );
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        startColor: PColor.solid(Color(0xFFFF0000)),
        startSize: PSize.square(200),
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: _oneShot,
      subEmitters: PdSubEmitters(
        birth: sub,
        inherit: {PdSubInherit.color, PdSubInherit.size},
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 20);
    final particle = emitter.particles[sub]!.single;
    expect(particle.colorValue, 0xFFFF0000);
    expect(particle.drawWidth, closeTo(20, 1e-6));
  });

  test('sub-emitter probability 0 triggers nothing', () {
    final sub = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        startColor: PColor.solid(Color(0xFFFFFFFF)),
        startSize: PSize.square(10),
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: _oneShot,
    );
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        startColor: PColor.solid(Color(0xFFFF0000)),
        startSize: PSize.square(200),
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: _oneShot,
      subEmitters: PdSubEmitters(
        birth: sub,
        probability: 0,
        inherit: {PdSubInherit.color, PdSubInherit.size},
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 20);
    expect(emitter.particles[data]!, hasLength(1));
    expect(emitter.particles[sub] ?? const <Particle>[], isEmpty);
  });

  test('a birth sub-emitter with a rate follows its parent', () {
    final sub = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(loop: true, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        ratePerSecond: 100,
        shape: PdEmissionShapePoint(),
      ),
    );
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(200),
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 1)],
        shape: PdEmissionShapeDirectional(angle: 0),
      ),
      subEmitters: PdSubEmitters(birth: sub),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 500);
    final trail = emitter.particles[sub]!;
    expect(trail.length, inInclusiveRange(45, 55));
    final ys = {for (final p in trail) p.position.dy.round()};
    expect(ys.length, greaterThan(30));
    expect(ys.reduce(math.max) - ys.reduce(math.min), greaterThan(60));
  });

  test('per-particle events carry position and index', () {
    final births = <ParticleInfo>[];
    final deaths = <ParticleInfo>[];
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(
          loop: false,
          duration: Duration(milliseconds: 100),
          lifetime: PNum.constant(0.05),
        ),
      ),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 3)],
        shape: PdEmissionShapePoint(),
      ),
      events: PdEvents(
        onParticleBirth: births.add,
        onParticleDeath: deaths.add,
      ),
    );
    final emitter = _emitter([data])
      ..toGlobal = ((point) => point + const Offset(1000, 0));
    _run(emitter, 0, 200);
    expect(births.map((info) => info.index), [0, 1, 2]);
    expect(births.first.position, const Offset(50, 50));
    expect(births.first.globalPosition, const Offset(1050, 50));
    expect(deaths, hasLength(3));
  });

  test('prewarm starts a loop already full, without events', () {
    var started = 0;
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(
          loop: true,
          prewarm: true,
          duration: Duration(seconds: 1),
          lifetime: PNum.constant(2),
        ),
      ),
      emission: const PdEmission(
        ratePerSecond: 10,
        shape: PdEmissionShapePoint(),
      ),
      events: PdEvents(onEachParticleStart: () => started++),
    );
    final emitter = _emitter([data]);
    emitter.onTick(Duration.zero);
    expect(emitter.particles[data]!.length, inInclusiveRange(9, 10));
    expect(started, 0);
  });

  test('PdTileOverLifetime picks frames over the lifetime', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        shape: PdShapeImage('sheet.png', tile: PdTileOverLifetime(columns: 4)),
        time: PdsTime(loop: false, lifetime: PNum.constant(1)),
      ),
      emission: _oneShot,
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 500);
    // Frame 2 of 4 columns, half a texel inside its tile (see PdShape).
    expect(emitter.particles[data]!.single.spriteRect.left, 2.5);
  });

  test('PdShapeRandomImage picks a texture per particle', () async {
    ParticleEmitter.particlesTextures['a.png'] = _image;
    ParticleEmitter.particlesTextures['b.png'] = await _solidImage(8);
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        shape: PdShapeRandomImage(['a.png', 'b.png']),
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 60)],
        shape: PdEmissionShapePoint(),
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 10);
    final used = emitter.particles[data]!.map((p) => p.textureIndex).toSet();
    expect(used, {0, 1});
    expect(emitter.particlesDraw[data]!.images, hasLength(2));
  });

  test(
    'stretched particles are drawn as long quads along their velocity',
    () async {
      final data = _data(
        settings: const PdSettings(
          startSpeed: PNum.constant(300),
          startSize: PSize.square(10),
          startColor: PColor.solid(Color(0xFFFF0000)),
          renderer: PdRenderer(stretch: PdStretch(speedScale: 0.1)),
          time: PdsTime(loop: false, lifetime: PNum.constant(10)),
        ),
        emission: const PdEmission(
          bursts: [PdBurst(time: Duration.zero, count: 1)],
          shape: PdEmissionShapeDirectional(angle: 0),
        ),
      );
      final emitter = _emitter([data]);
      _run(emitter, 0, 100);
      final particle = emitter.particles[data]!.single;
      expect(particle.drawWidth, 10);
      expect(particle.drawHeight, closeTo(40, 0.5));
      // The particle is at (50, 20): the quad spans y 0..40, a plain sprite
      // only 15..25.
      expect(await _pixel(emitter, 50, 5), _isRed());
      expect(await _pixel(emitter, 50, 35), _isRed());
      expect((await _pixel(emitter, 70, 20)) >> 24, 0);
    },
  );

  test('trails are drawn behind moving particles', () async {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        startSize: PSize.square(0),
        startColor: PColor.solid(Color(0xFFFF0000)),
        trail: PdTrail(
          lifetime: 1,
          minVertexDistance: 1,
          width: PNum.constant(10),
          colorOverTrail: PColor.solid(Color(0xFFFFFFFF)),
        ),
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: _oneShot,
      movement: const PdMovement(
        velocity: PVec2(PNum.constant(300), PNum.constant(0)),
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 100);
    expect(await _pixel(emitter, 65, 50), _isRed());
    expect(emitter.particlesDraw[data]!.trailVertexCount, greaterThan(0));
  });

  test('textured trails are drawn', () async {
    ParticleEmitter.particlesTextures['trail_tex'] = _image;
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        startSize: PSize.square(0),
        startColor: PColor.solid(Color(0xFFFF0000)),
        trail: PdTrail(
          texture: 'trail_tex',
          lifetime: 1,
          minVertexDistance: 1,
          width: PNum.constant(10),
          colorOverTrail: PColor.solid(Color(0xFFFFFFFF)),
        ),
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: _oneShot,
      movement: const PdMovement(
        velocity: PVec2(PNum.constant(300), PNum.constant(0)),
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 100);
    expect(await _pixel(emitter, 65, 50), _isRed());
    expect(emitter.particlesDraw[data]!.trailVertexCount, greaterThan(0));
  });

  test('world-space trails stay where they were left', () async {
    // A still particle at (50, 50) in a widget moving 5 px every 10 ms: a
    // world-space ribbon stays on the screen behind the head; a local one
    // moves along with the widget and collapses.
    Future<int> trailPixel({required bool worldSpace}) async {
      var shift = Offset.zero;
      final data = _data(
        settings: PdSettings(
          startSpeed: const PNum.constant(0),
          startSize: const PSize.square(0),
          startColor: const PColor.solid(Color(0xFFFF0000)),
          trail: PdTrail(
            lifetime: 1,
            minVertexDistance: 2,
            width: const PNum.constant(20),
            worldSpace: worldSpace,
            colorOverTrail: const PColor.solid(Color(0xFFFFFFFF)),
          ),
          time: const PdsTime(loop: false, lifetime: PNum.constant(10)),
        ),
        emission: _oneShot,
      );
      final emitter = _emitter([data])
        ..toGlobal = ((point) => point + shift)
        ..toLocal = ((point) => point - shift);
      for (var t = 0; t <= 100; t += 10) {
        shift = Offset(t / 2, 0);
        emitter.onTick(Duration(milliseconds: t));
      }
      return _pixel(emitter, 25, 50);
    }

    expect(await trailPixel(worldSpace: true), _isRed());
    expect((await trailPixel(worldSpace: false)) >> 24, 0);
  });

  test('world-space trails left by dead particles stay put', () async {
    var shift = Offset.zero;
    final data = _data(
      settings: PdSettings(
        startSpeed: const PNum.constant(0),
        startSize: const PSize.square(0),
        startColor: const PColor.solid(Color(0xFFFF0000)),
        trail: const PdTrail(
          lifetime: 1,
          minVertexDistance: 2,
          width: PNum.constant(20),
          worldSpace: true,
          dieWithParticle: false,
          colorOverTrail: PColor.solid(Color(0xFFFFFFFF)),
        ),
        time: const PdsTime(loop: false, lifetime: PNum.constant(0.15)),
      ),
      emission: _oneShot,
    );
    final emitter = _emitter([data])
      ..toGlobal = ((point) => point + shift)
      ..toLocal = ((point) => point - shift);
    for (var t = 0; t <= 200; t += 10) {
      shift = Offset(t / 2, 0);
      emitter.onTick(Duration(milliseconds: t));
    }
    // Dead at 150 ms; at 200 ms the widget is 100 px along, so its ribbon
    // is at screen x 10 for the point recorded at 120 ms.
    expect(emitter.particles[data], isEmpty);
    expect(await _pixel(emitter, 10, 50), _isRed());
  });

  test('sizeAffectsWidth scales the trail', () async {
    // Width 10 px, or 2.5 px (half-width 1.25) with the size at 0.25: row 53
    // is inside the full ribbon (half-width 5) only.
    Future<int> trailPixel({required bool sizeAffectsWidth}) async {
      final data = _data(
        settings: PdSettings(
          startSpeed: const PNum.constant(0),
          startSize: const PSize.square(0),
          sizeOverLifetime: const PNum.constant(0.25),
          startColor: const PColor.solid(Color(0xFFFF0000)),
          trail: PdTrail(
            lifetime: 1,
            minVertexDistance: 1,
            width: const PNum.constant(10),
            sizeAffectsWidth: sizeAffectsWidth,
            colorOverTrail: const PColor.solid(Color(0xFFFFFFFF)),
          ),
          time: const PdsTime(loop: false, lifetime: PNum.constant(10)),
        ),
        emission: _oneShot,
        movement: const PdMovement(
          velocity: PVec2(PNum.constant(300), PNum.constant(0)),
        ),
      );
      final emitter = _emitter([data]);
      _run(emitter, 0, 100);
      return _pixel(emitter, 65, 53);
    }

    expect(await trailPixel(sizeAffectsWidth: false), _isRed());
    expect((await trailPixel(sizeAffectsWidth: true)) >> 24, 0);
  });

  test('flip marks particles and draws them as quads', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        renderer: PdRenderer(flipX: 1),
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 5)],
        shape: PdEmissionShapePoint(),
      ),
    );
    expect(data.settings.usesQuads, isTrue);
    final emitter = _emitter([data]);
    _run(emitter, 0, 100);
    final particles = emitter.particles[data]!;
    expect(particles, hasLength(5));
    for (final particle in particles) {
      expect(particle.flipX, isTrue);
      expect(particle.flipY, isFalse);
    }
  });

  test('every blend mode paints', () async {
    for (final blend in ParticleBlend.values) {
      final data = _data(
        settings: PdSettings(
          startSpeed: const PNum.constant(0),
          startSize: const PSize.square(20),
          blend: blend,
          time: const PdsTime(loop: false, lifetime: PNum.constant(10)),
        ),
        emission: _oneShot,
      );
      final emitter = _emitter([data]);
      _run(emitter, 0, 100);
      final argb = await _pixel(emitter, 50, 50);
      if (blend == ParticleBlend.normal || blend == ParticleBlend.additive) {
        expect(argb >> 24, isNot(0), reason: blend.name);
      }
    }
  });

  test('max size shrinks big particles', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        startSize: PSize.square(100),
        renderer: PdRenderer(maxSize: 40),
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: _oneShot,
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 100);
    expect(emitter.particles[data]!.single.drawWidth, closeTo(40, 1e-9));
  });

  test('sorting order decides which system draws on top', () {
    final a = _data(
      settings: const PdSettings(renderer: PdRenderer(sortingOrder: 1)),
      emission: _oneShot,
    );
    final b = _data(
      settings: const PdSettings(renderer: PdRenderer(sortingOrder: 0)),
      emission: _oneShot,
    );
    final emitter = _emitter([a, b]);
    _run(emitter, 0, 10);
    expect(emitter.drawOrder, [b, a]);
  });

  testWidgets('ParticleImage follows a new controller', (tester) async {
    final first = ParticleController();
    final second = ParticleController();
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(loop: true, lifetime: PNum.constant(1)),
      ),
      emission: const PdEmission(
        ratePerSecond: 10,
        shape: PdEmissionShapePoint(),
      ),
    );
    Widget build(ParticleController controller) => Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox(
          width: 50,
          height: 50,
          child: ParticleImage(particlesData: [data], controller: controller),
        ),
      ),
    );
    await tester.pumpWidget(build(first));
    expect(first.state, ParticleState.running);
    await tester.pumpWidget(build(second));
    expect(second.state, ParticleState.running);
    second.kill();
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('start() after the emission ended restarts it and keeps live '
      'particles', (tester) async {
    var started = 0;
    final controller = ParticleController();
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(
          loop: false,
          duration: Duration(milliseconds: 100),
          lifetime: PNum.constant(10),
        ),
      ),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 5)],
        shape: PdEmissionShapePoint(),
      ),
      events: PdEvents(onEachParticleStart: () => started++),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 50,
            height: 50,
            child: ParticleImage(particlesData: [data], controller: controller),
          ),
        ),
      ),
    );
    for (var i = 0; i < 60 && controller.state != ParticleState.ended; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(controller.state, ParticleState.ended);
    expect(started, 5);
    controller.start();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(started, 10);
    expect(controller.state, isNot(ParticleState.killed));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('disposing the widget fires no particle events', (tester) async {
    var finished = 0;
    final controller = ParticleController();
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(
          loop: false,
          duration: Duration(milliseconds: 100),
          lifetime: PNum.constant(10),
        ),
      ),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 5)],
        shape: PdEmissionShapePoint(),
      ),
      events: PdEvents(
        onEachParticleFinished: () => finished++,
        onParticleDeath: (_) => finished++,
      ),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 50,
            height: 50,
            child: ParticleImage(particlesData: [data], controller: controller),
          ),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpWidget(const SizedBox());
    expect(finished, 0);
  });

  test('one tick never simulates more than maxDeltaTime', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(loop: true, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        ratePerSecond: 100,
        shape: PdEmissionShapePoint(),
      ),
    );
    final emitter = _emitter([data]);
    emitter.onTick(Duration.zero);
    // A 10 s gap is cut to maxDeltaTime (250 ms): 100/s gives about 25.
    emitter.onTick(const Duration(seconds: 10));
    expect(emitter.particles[data]!.length, inInclusiveRange(24, 26));
  });

  test('particles born inside a tick are spread along their path', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(1000),
        time: PdsTime(loop: true, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        ratePerSecond: 100,
        shape: PdEmissionShapeDirectional(angle: 0),
      ),
    );
    final emitter = _emitter([data]);
    emitter.onTick(Duration.zero);
    emitter.onTick(const Duration(milliseconds: 100));
    final particles = emitter.particles[data]!;
    expect(particles, hasLength(10));
    // Sub-frame emission: each one is born at its own time and moved on from
    // there, so they do not all sit at the tick's end.
    final dys = [for (final p in particles) p.position.dy.round()];
    expect(dys.toSet(), hasLength(10));
    expect(
      dys.reduce((a, b) => math.max(a, b)) -
          dys.reduce((a, b) => math.min(a, b)),
      greaterThanOrEqualTo(80),
    );
  });

  test('the clock keeps sub-millisecond precision', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(
          loop: false,
          duration: Duration(seconds: 1),
          lifetime: PNum.constant(100),
        ),
      ),
      emission: _oneShot,
    );
    final emitter = _emitter([data])..simulationSpeed = 0.25;
    for (var i = 0; i <= 60; i++) {
      emitter.onTick(Duration(microseconds: 16667 * i));
    }
    expect(
      emitter.particles[data]!.single.age,
      closeTo(60 * 16.667 * 0.25 / 1000, 1e-3),
    );
  });

  testWidgets('pause freezes the effect and resume goes on without a jump', (
    tester,
  ) async {
    var started = 0;
    final controller = ParticleController();
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(loop: true, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        ratePerSecond: 100,
        shape: PdEmissionShapePoint(),
      ),
      events: PdEvents(onEachParticleStart: () => started++),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 50,
            height: 50,
            child: ParticleImage(particlesData: [data], controller: controller),
          ),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    controller.pause();
    final paused = started;
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(started, paused);
    controller.resume();
    await tester.pump(const Duration(milliseconds: 16));
    expect(started - paused, lessThanOrEqualTo(2));
    final resumed = started;
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(started, greaterThan(resumed));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('emit spawns particles while the system is stopped', (
    tester,
  ) async {
    var started = 0;
    final controller = ParticleController(autoStart: false);
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(loop: false, lifetime: PNum.constant(0.2)),
      ),
      emission: const PdEmission(shape: PdEmissionShapePoint()),
      events: PdEvents(onEachParticleStart: () => started++),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 50,
            height: 50,
            child: ParticleImage(particlesData: [data], controller: controller),
          ),
        ),
      ),
    );
    controller.emit(3);
    for (var i = 0; i < 2; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(started, 3);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(controller.state, ParticleState.killed);
    await tester.pumpWidget(const SizedBox());
  });

  test('emit places particles at the given local point', () {
    final data = _data();
    final emitter = _emitter([data]);
    emitter.emit(1, at: const Offset(10, 20));
    expect(emitter.particles[data]!.single.position, const Offset(10, 20));
  });

  test('simulate jumps ahead without events', () {
    var started = 0;
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(loop: true, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        ratePerSecond: 100,
        shape: PdEmissionShapePoint(),
      ),
      events: PdEvents(onEachParticleStart: () => started++),
    );
    final emitter = _emitter([data]);
    emitter.simulate(500);
    expect(emitter.particles[data]!.length, inInclusiveRange(49, 51));
    expect(started, 0);
  });

  test('a fixed seed plays the same every time', () {
    ParticleData seeded(int seed) => _data(
      settings: PdSettings(
        startSpeed: const PNum.range(50, 300),
        randomSeed: seed,
        time: const PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 20)],
        shape: PdEmissionShapeCircle(radius: 30),
      ),
    );

    List<Offset> positions(ParticleEmitter emitter, ParticleData data) {
      _run(emitter, 0, 200);
      return [for (final p in emitter.particles[data]!) p.position];
    }

    final data = seeded(7);
    final first = positions(_emitter([data]), data);
    final second = positions(_emitter([data]), data);
    expect(first, hasLength(20));
    expect(second, equals(first));

    final other = seeded(8);
    expect(positions(_emitter([other]), other), isNot(equals(first)));
  });

  test('ring buffer replaces the oldest particles', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        maxParticles: 5,
        ringBuffer: ParticleRingBuffer.pauseUntilReplaced,
        time: PdsTime(loop: true, lifetime: PNum.constant(0.1)),
      ),
      emission: const PdEmission(
        ratePerSecond: 100,
        shape: PdEmissionShapePoint(),
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 400);
    final live = emitter.particles[data]!.where((p) => !p.isDead).toList();
    expect(live, hasLength(5));
    expect(live.map((p) => p.index).reduce(math.min), greaterThan(5));
  });

  test('loopUntilReplaced keeps particles cycling', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        maxParticles: 3,
        ringBuffer: ParticleRingBuffer.loopUntilReplaced,
        time: PdsTime(
          loop: false,
          duration: Duration(milliseconds: 50),
          lifetime: PNum.constant(0.1),
        ),
      ),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 3)],
        shape: PdEmissionShapePoint(),
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 1000);
    // 1000 ms is exactly the end of a lifetime (progress 1); one more tick
    // shows the wrap.
    emitter.onTick(const Duration(milliseconds: 1005));
    final live = emitter.particles[data]!.where((p) => !p.isDead).toList();
    expect(live, hasLength(3));
    for (final particle in live) {
      expect(particle.progress, lessThan(1));
    }
  });

  test('limit velocity caps the speed', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(1000),
        time: PdsTime(
          loop: false,
          duration: Duration(seconds: 1),
          lifetime: PNum.constant(10),
        ),
      ),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 1)],
        shape: PdEmissionShapeDirectional(angle: 0),
      ),
      movement: PdMovement(
        limitVelocity: PdLimitVelocity(limit: PNum.constant(100)),
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 200);
    expect(emitter.particles[data]!.single.speed, closeTo(100, 1));
  });

  test('force pushes particles like a wind', () {
    final data = _data(
      emission: _oneShot,
      movement: const PdMovement(
        force: PVec2(PNum.constant(100), PNum.constant(0)),
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 1000);
    final position = emitter.particles[data]!.single.position;
    expect(position.dx - 50, closeTo(50, 3));
    expect(position.dy, closeTo(50, 0.5));
  });

  test('radial velocity moves particles away from the center', () {
    final data = _data(
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 8)],
        shape: PdEmissionShapeCircle(radius: 10, radiusThickness: 0),
      ),
      movement: const PdMovement(radial: PNum.constant(100)),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 500);
    final particles = emitter.particles[data]!;
    expect(particles, hasLength(8));
    for (final particle in particles) {
      final distance = (particle.position - const Offset(50, 50)).distance;
      expect(distance, closeTo(60, 3));
    }
  });

  test('inherit velocity hands the emitter speed to new particles', () {
    var shift = Offset.zero;
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        simulationSpace: ParticleSpace.world,
        inheritVelocity: PNum.constant(1),
        time: PdsTime(loop: true, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        ratePerSecond: 50,
        shape: PdEmissionShapePoint(),
      ),
    );
    final emitter = _emitter([data])
      ..toGlobal = ((point) => point + shift)
      ..toLocal = ((point) => point - shift);
    // The widget moves 1 px every 10 ms: 100 px/s.
    for (var t = 0; t <= 300; t += 10) {
      shift = Offset(t / 10, 0);
      emitter.onTick(Duration(milliseconds: t));
    }
    // Only particles updated at least once: velocity is set by update().
    final born = emitter.particles[data]!.where(
      (p) => p.age > 0 && p.age < 0.2,
    );
    expect(born, isNotEmpty);
    for (final particle in born) {
      expect(particle.velocity.dx, closeTo(100, 15));
    }
  });

  test('shape offset and rotation move where particles start', () {
    final point = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 5)],
        shape: PdEmissionShapePoint(offset: Offset(10, 0)),
      ),
    );
    final pointEmitter = _emitter([point]);
    _run(pointEmitter, 0, 100);
    final points = pointEmitter.particles[point]!;
    expect(points, hasLength(5));
    for (final particle in points) {
      expect(particle.position, const Offset(60, 50));
    }

    final line = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 10)],
        shape: PdEmissionShapeLine(length: 40, rotation: 90),
      ),
    );
    final lineEmitter = _emitter([line]);
    _run(lineEmitter, 0, 100);
    final particles = lineEmitter.particles[line]!;
    expect(particles, hasLength(10));
    for (final particle in particles) {
      expect(particle.position.dx, closeTo(50, 1e-6));
    }
    final ys = [for (final p in particles) p.position.dy];
    final spread = ys.reduce(math.max) - ys.reduce(math.min);
    expect(spread, greaterThan(10));
  });

  test('a cone with a radius starts along its base', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        randomSeed: 3,
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 10)],
        shape: PdEmissionShapeDirectional(angle: 0, radius: 20),
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 100);
    final particles = emitter.particles[data]!;
    expect(particles, hasLength(10));
    for (final particle in particles) {
      expect(particle.position.dy, closeTo(50, 1e-6));
      expect(particle.position.dx, inInclusiveRange(30, 70));
    }
    final xs = {for (final p in particles) p.position.dx.round()};
    expect(xs.length, greaterThanOrEqualTo(5));
  });

  test('randomizePosition jitters spawn points', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        randomSeed: 5,
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 20)],
        shape: PdEmissionShapePoint(randomizePosition: 5),
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 100);
    final positions = [for (final p in emitter.particles[data]!) p.position];
    expect(positions, hasLength(20));
    for (final position in positions) {
      expect((position.dx - 50).abs(), lessThanOrEqualTo(5));
      expect((position.dy - 50).abs(), lessThanOrEqualTo(5));
    }
    expect(positions.toSet(), hasLength(greaterThan(1)));
  });

  test('simulate keeps the ticker clock', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(loop: true, lifetime: PNum.constant(10)),
      ),
      emission: const PdEmission(
        ratePerSecond: 100,
        shape: PdEmissionShapePoint(),
      ),
    );
    final emitter = _emitter([data]);
    emitter.onTick(Duration.zero);
    emitter.onTick(const Duration(milliseconds: 1000));
    emitter.simulate(100);
    final oldest = emitter.particles[data]!.first;
    final before = oldest.age;
    // The next tick advances 16 ms, not the 250 ms cap.
    emitter.onTick(const Duration(milliseconds: 1016));
    expect(oldest.age - before, closeTo(0.016, 0.002));
  });
}
