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
}) {
  for (final path in settings.shape.texturePaths) {
    ParticleEmitter.particlesTextures.putIfAbsent(path, () => _image);
  }
  return ParticleData(
    settings: settings,
    emission: emission,
    movement: movement,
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

/// Rounded position, to compare spots on an arc.
(int, int) _spot(Particle particle) =>
    (particle.position.dx.round(), particle.position.dy.round());

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    _image = await _solidImage(4);
  });

  test('Perlin noise is bounded, smooth and zero on the lattice', () {
    for (var x = -5.0; x < 5; x += 0.37) {
      for (var y = -5.0; y < 5; y += 0.41) {
        final n = ParticleUtils.perlin2(x, y);
        expect(n, inInclusiveRange(-1, 1));
        expect((ParticleUtils.perlin2(x + 0.001, y) - n).abs(), lessThan(0.01));
        expect(ParticleUtils.fbm2(x, y, 3, 0.5, 2), inInclusiveRange(-1, 1));
      }
    }
    expect(ParticleUtils.perlin2(3, -2), 0);
  });

  test('noise is a shared field: particles at the same spot move together', () {
    final data = _data(
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 2)],
        shape: PdEmissionShapePoint(),
      ),
      movement: const PdMovement(
        noise: PdMovementNoise(strength: PNum.constant(100), frequency: 1),
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 500);
    final [a, b] = emitter.particles[data]!;
    expect(a.position.dx, closeTo(b.position.dx, 1e-9));
    expect(a.position.dy, closeTo(b.position.dy, 1e-9));
    expect((a.position - const Offset(50, 50)).distance, greaterThan(1));
  });

  test('noise options: separate axes, scroll, remap, rotation and size', () {
    final flat = _data(
      emission: _oneShot,
      movement: const PdMovement(
        noise: PdMovementNoise(
          strength: PNum.constant(100),
          strengthY: PNum.constant(0),
          frequency: 1,
        ),
      ),
    );
    final emitter = _emitter([flat]);
    _run(emitter, 0, 500);
    expect(emitter.particles[flat]!.single.position.dy, 50);

    const scrolling = PdMovementNoise(scrollSpeed: 1);
    expect(
      scrolling.sample(30, 40, 0, 0),
      isNot(scrolling.sample(30, 40, 0.37, 0)),
    );
    const remapped = PdMovementNoise(remap: PNum.constant(0.7));
    expect(remapped.sample(30, 40, 0, 0), 0.7);

    final spinning = _data(
      emission: _oneShot,
      movement: const PdMovement(
        noise: PdMovementNoise(
          positionAmount: 0,
          rotationAmount: 720,
          sizeAmount: 0.5,
        ),
      ),
    );
    final other = _emitter([spinning]);
    _run(other, 0, 500);
    final particle = other.particles[spinning]!.single;
    expect(particle.angle, isNot(0));
    expect(particle.drawWidth, isNot(40));
    expect(particle.position, const Offset(50, 50));
  });

  test('trails can outlive their particle and fade on their own', () {
    ParticleData data(bool dies) => _data(
      settings: PdSettings(
        startSpeed: const PNum.constant(0),
        startSize: const PSize.square(0),
        trail: PdTrail(
          lifetime: 0.3,
          minVertexDistance: 1,
          dieWithParticle: dies,
        ),
        time: const PdsTime(
          loop: false,
          duration: Duration(milliseconds: 50),
          lifetime: PNum.constant(0.1),
        ),
      ),
      emission: _oneShot,
      movement: const PdMovement(
        velocity: PVec2(PNum.constant(300), PNum.constant(0)),
      ),
    );
    int trailVertices(ParticleEmitter emitter, ParticleData config) {
      ParticleImagePainter(
        emitter: emitter,
      ).paint(Canvas(ui.PictureRecorder()), const Size(100, 100));
      return emitter.particlesDraw[config]?.trailVertexCount ?? 0;
    }

    final lingering = data(false);
    final emitter = _emitter([lingering]);
    _run(emitter, 0, 150);
    expect(emitter.particles[lingering]!, isEmpty);
    expect(trailVertices(emitter, lingering), greaterThan(0));
    expect(emitter.controller.state, isNot(ParticleState.killed));
    _run(emitter, 160, 600);
    expect(emitter.controller.state, ParticleState.killed);
    expect(trailVertices(emitter, lingering), 0);

    final dying = data(true);
    final other = _emitter([dying]);
    _run(other, 0, 150);
    expect(trailVertices(other, dying), 0);
  });

  test('arc modes place particles along the arc', () {
    Set<(int, int)> spots(PdEmissionShapeCircle shape, int count) {
      final data = _data(
        emission: PdEmission(
          bursts: [PdBurst(time: Duration.zero, count: count)],
          shape: shape,
        ),
      );
      final emitter = _emitter([data]);
      _run(emitter, 0, 0);
      return {for (final p in emitter.particles[data]!) _spot(p)};
    }

    // Burst spread over a full circle: four even spots, from the bottom.
    expect(
      spots(
        const PdEmissionShapeCircle(
          radius: 10,
          radiusThickness: 0,
          arcMode: PdArcMode.burstSpread,
        ),
        4,
      ),
      {(50, 60), (40, 50), (50, 40), (60, 50)},
    );
    // Steps of half the arc: only the bottom and the top.
    expect(
      spots(
        const PdEmissionShapeCircle(
          radius: 10,
          radiusThickness: 0,
          arcSpread: 0.5,
        ),
        40,
      ),
      {(50, 60), (50, 40)},
    );
    // A zero-width arc rotated 90° clockwise from "up" points right.
    expect(
      spots(
        const PdEmissionShapeCircle(
          radius: 10,
          radiusThickness: 0,
          arc: 0,
          arcRotation: 90,
        ),
        3,
      ),
      {(60, 50)},
    );
  });

  test('loop and ping-pong sweep the arc over time', () {
    List<(int, int)> sweep(PdArcMode mode) {
      final data = _data(
        emission: PdEmission(
          ratePerSecond: 4,
          shape: PdEmissionShapeCircle(
            radius: 10,
            radiusThickness: 0,
            arc: 180,
            arcMode: mode,
          ),
        ),
      );
      final emitter = _emitter([data]);
      _run(emitter, 0, 1000);
      return [for (final p in emitter.particles[data]!) _spot(p)];
    }

    // Half circle over the top, one sweep per second, a particle every
    // 0.25 s: loop jumps back to the left end, ping-pong reaches the right.
    expect(sweep(PdArcMode.loop), [(43, 43), (50, 40), (57, 43), (40, 50)]);
    expect(sweep(PdArcMode.pingPong), [(43, 43), (50, 40), (57, 43), (60, 50)]);
  });

  test('separate size axes scale sprites non-uniformly', () async {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        startSize: PSize(PNum.constant(10), PNum.constant(30)),
        sizeOverLifetimeY: PNum.tween(1, 2),
        startColor: PColor.solid(Color(0xFFFF0000)),
        time: PdsTime(loop: false, lifetime: PNum.constant(1)),
      ),
      emission: _oneShot,
    );
    final emitter = _emitter([data]);
    emitter.onTick(Duration.zero);
    final particle = emitter.particles[data]!.single;
    expect(particle.drawWidth, 10);
    expect(particle.drawHeight, 30);
    expect(await _pixel(emitter, 50, 38), _isRed());
    expect((await _pixel(emitter, 58, 50)) >> 24, 0);
    _run(emitter, 10, 500);
    expect(particle.drawWidth, 10);
    expect(particle.drawHeight, closeTo(45, 0.01));
  });

  test('by speed curves follow how fast particles move', () {
    Particle run(double speed, PdBySpeed bySpeed) {
      final data = _data(
        settings: PdSettings(
          startSpeed: PNum.constant(speed),
          bySpeed: bySpeed,
          time: const PdsTime(loop: false, lifetime: PNum.constant(10)),
        ),
        emission: const PdEmission(
          bursts: [PdBurst(time: Duration.zero, count: 1)],
          shape: PdEmissionShapeDirectional(angle: 0),
        ),
      );
      final emitter = _emitter([data]);
      _run(emitter, 0, 500);
      return emitter.particles[data]!.single;
    }

    const size = PdBySpeed(maxSpeed: 500, size: PNum.tween(1, 2));
    expect(run(0, size).drawWidth, 40);
    expect(run(500, size).drawWidth, closeTo(80, 0.5));

    const fade = PdBySpeed(
      maxSpeed: 500,
      color: PColor.gradient([Color(0xFFFFFFFF), Color(0x00FFFFFF)]),
    );
    expect(run(0, fade).colorValue >> 24 & 0xff, 0xFF);
    expect(run(500, fade).colorValue >> 24 & 0xff, 0);

    const spin = PdBySpeed(maxSpeed: 500, rotation: PNum.tween(0, 360));
    expect(run(0, spin).angle, 0);
    expect(run(500, spin).angle, closeTo(math.pi, 0.05));

    const tall = PdBySpeed(maxSpeed: 500, sizeY: PNum.tween(1, 3));
    final stretched = run(500, tall);
    expect(stretched.drawWidth, 40);
    expect(stretched.drawHeight, closeTo(120, 1));
  });
}
