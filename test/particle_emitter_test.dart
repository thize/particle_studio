import 'dart:ui' as ui;

// Keep the SDK Material API for compatibility across Flutter versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:particle_studio/particle_studio.dart';

late ui.Image _image;

ParticleData _data({
  double ratePerSecond = 0,
  int rateOverDuration = 0,
  Duration duration = const Duration(seconds: 1),
  double lifetime = 10,
  PdMovement movement = const PdMovement(),
  PdEvents events = const PdEvents(),
  List<PdBurst> bursts = const [],
  PdSettings? settings,
}) {
  final data = ParticleData(
    settings:
        settings ??
        PdSettings(
          startSpeed: const PNum.constant(0),
          time: PdsTime(
            loop: false,
            duration: duration,
            lifetime: PNum.constant(lifetime),
          ),
        ),
    emission: PdEmission(
      ratePerSecond: ratePerSecond,
      rateOverDuration: rateOverDuration,
      bursts: bursts,
      shape: const PdEmissionShapePoint(),
    ),
    movement: movement,
    events: events,
  );
  ParticleEmitter.particlesTextures[data.settings.shape.shapePath] = _image;
  return data;
}

ParticleEmitter _emitter(List<ParticleData> data) {
  final controller = ParticleController(autoStart: false)..start();
  return ParticleEmitter(
    controller: controller,
    particlesData: data,
    position: Offset.zero,
    size: const Size(100, 100),
    widgetRotation: 0,
  )..init();
}

Particle _spawn(ParticleData data, ParticleEmitter emitter) {
  emitter.particlesDraw[data] = ParticleDraw(image: _image);
  return Particle(data: data)..setInitialData(
    totalElapsedMillis: 0,
    emitter: emitter,
    widgetRotation: 0,
    data: data,
  );
}

/// Displacement (in px, vertical) after [totalMs] simulated in [stepMs] ticks.
double _gravityDisplacement(int stepMs, int totalMs) {
  final data = _data(movement: const PdMovement(gravity: PNum.constant(500)));
  final particle = _spawn(data, _emitter([data]));
  final startY = particle.ty;
  for (var t = stepMs; t <= totalMs; t += stepMs) {
    particle.update(t);
  }
  return particle.ty - startY;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    _image = await createTestImage(width: 4, height: 4);
  });

  test('randomBetweenInt returns min for an empty range', () {
    expect(ParticleUtils.randomBetweenInt(3, 3), 3);
    expect(ParticleUtils.randomBetweenInt(5, 2), 5);
  });

  test('PNum evaluates constants, ranges and curves', () {
    expect(const PNum.constant(3).eval(0.5, 0.9), 3);
    expect(const PNum.range(10, 20).eval(0, 0.25), 12.5);
    expect(const PNum.tween(0, 100).eval(0.5, 0), 50);
    expect(
      const PNum.tween(0, 100, curve: Curves.easeIn).eval(0.5, 0),
      closeTo(100 * Curves.easeIn.transform(0.5), 1e-9),
    );
    expect(
      const PNum.curve(PNum.range(0, 10), PNum.constant(0)).eval(0.5, 0.5),
      2.5,
    );
  });

  test('PColor gradient honors stops and multiplies with the start color', () {
    const gradient = PColor.gradient(
      [Color(0xFF000000), Color(0xFFFFFFFF)],
      stops: [0.5, 1],
    );
    expect(gradient.eval(0.25, 0), 0xFF000000);
    expect(gradient.eval(1, 0), 0xFFFFFFFF);
    expect(gradient.eval(0.75, 0), 0xFF808080);
    expect(ParticleUtils.multiplyArgb(0xFFFF0000, 0x80FFFFFF), 0x80FF0000);
  });

  test('PNum.between blends two values or curves per particle', () {
    expect(
      PNum.between(PNum.constant(0), PNum.constant(100)).eval(0.5, 0.25),
      25,
    );
    expect(
      PNum.between(PNum.tween(0, 100), PNum.tween(100, 200)).eval(1, 0.5),
      150,
    );
  });

  test('PNum.hermite matches Unity keyframes', () {
    final flat = PNum.hermite(const [PHermiteKey(0, 0), PHermiteKey(1, 1)]);
    expect(flat.eval(0.5, 0), closeTo(0.5, 1e-9));
    expect(flat.eval(0.25, 0), closeTo(0.15625, 1e-9));

    final sloped = PNum.hermite(const [
      PHermiteKey(0, 0, outTangent: 1),
      PHermiteKey(1, 1, inTangent: 1),
    ]);
    expect(sloped.eval(0.25, 0), closeTo(0.25, 1e-9));

    final held = PNum.hermite(const [
      PHermiteKey(0, 0, outTangent: double.infinity),
      PHermiteKey(1, 1),
    ]);
    expect(held.eval(0.9, 0), 0);

    final doubled = PNum.hermite(const [
      PHermiteKey(0, 0),
      PHermiteKey(1, 1),
    ], multiplier: 2);
    expect(doubled.eval(0.5, 0), closeTo(1, 1e-9));
  });

  test('PColor.between and randomFromGradient', () {
    final gradient = PColor.randomFromGradient(const [
      Color(0xFF000000),
      Color(0xFFFFFFFF),
    ]);
    expect(gradient.eval(0.9, 0.5), 0xFF808080);
    expect(
      PColor.between(
        PColor.solid(Color(0xFF000000)),
        PColor.solid(Color(0xFFFFFFFF)),
      ).eval(0, 0.5),
      0xFF808080,
    );
  });

  test('rateOverDuration emits exactly the configured amount', () {
    var started = 0;
    final data = _data(
      rateOverDuration: 100,
      events: PdEvents(onEachParticleStart: () => started++),
    );
    final emitter = _emitter([data]);
    for (var t = 0; t <= 1000; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
    }
    expect(started, 100);
  });

  test('swapping particlesData keeps the clock (no restart)', () {
    var started = 0;
    final events = PdEvents(onEachParticleStart: () => started++);
    final emitter = _emitter([_data(ratePerSecond: 10, events: events)]);
    for (var t = 0; t <= 500; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
    }
    expect(started, 5);
    // A parent rebuild recreating an equivalent config.
    emitter.onChangeParticlesData([_data(ratePerSecond: 10, events: events)]);
    for (var t = 510; t <= 1000; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
    }
    expect(started, 10);
  });

  test('replaced configs are dropped once their particles are gone', () {
    final emitter = _emitter([_data(ratePerSecond: 100, lifetime: 0.05)]);
    for (var t = 0; t <= 300; t += 10) {
      emitter.onChangeParticlesData([
        _data(ratePerSecond: 100, lifetime: 0.05),
      ]);
      emitter.onTick(Duration(milliseconds: t));
    }
    expect(emitter.particles.length, lessThan(10));
  });

  test('simulationSpeed scales time', () {
    var started = 0;
    final data = _data(
      ratePerSecond: 10,
      duration: const Duration(seconds: 10),
      events: PdEvents(onEachParticleStart: () => started++),
    );
    final emitter = _emitter([data])..simulationSpeed = 0.5;
    for (var t = 0; t <= 1000; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
    }
    expect(started, 5);
  });

  test('gravity does not depend on the frame rate', () {
    final at60 = _gravityDisplacement(16, 480);
    final at120 = _gravityDisplacement(8, 480);
    expect(at60, greaterThan(1));
    expect((at120 - at60).abs() / at60.abs(), lessThan(0.05));
  });

  test('zero lifetime finishes instead of producing NaN', () {
    final data = _data(lifetime: 0);
    final particle = _spawn(data, _emitter([data]));
    particle.update(16);
    expect(particle.isDone, isTrue);
  });

  test('start values are drawn once per particle and scaled over lifetime', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(loop: false, lifetime: PNum.constant(1)),
        startSize: PSize.uniform(PNum.range(10, 1000)),
        sizeOverLifetime: PNum.tween(1, 0.5),
      ),
    );
    final emitter = _emitter([data]);
    final a = _spawn(data, emitter);
    final b = _spawn(data, emitter);
    // Default sprite: 2 columns of a 4x4 test image. Sprite sheets sample
    // half a texel inside each tile, so the drawn width is scos times the
    // rect's own width.
    final widthA = a.scos * a.spriteRect.width;
    expect(widthA, inInclusiveRange(10, 1000));
    expect(b.scos * b.spriteRect.width, isNot(widthA));
    a.update(500);
    expect(a.scos * a.spriteRect.width, closeTo(widthA * 0.75, 1e-6));
  });

  test('PdTileFPS counts frames from each particle spawn', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(loop: false, lifetime: PNum.constant(10)),
        shape: PdShapeImage('test.png', tile: PdTileFPS(columns: 4, fps: 10)),
      ),
    );
    final particle = _spawn(data, _emitter([data]));
    // Half a texel inside each tile (sprite sheets, see PdShape).
    expect(particle.spriteRect.left, 0.5);
    particle.update(250);
    expect(particle.spriteRect.left, 2.5);
  });

  test('dead particles are recycled without duplicates', () {
    var started = 0;
    var finished = 0;
    final data = _data(
      ratePerSecond: 100,
      lifetime: 0.05,
      events: PdEvents(
        onEachParticleStart: () => started++,
        onEachParticleFinished: () => finished++,
      ),
    );
    final emitter = _emitter([data]);
    for (var t = 0; t <= 1000; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
      final live = emitter.particles[data]!;
      expect(live.toSet().length, live.length);
      expect(live.where((p) => p.isDead), isEmpty);
    }
    expect(started, 100);
    expect(finished, greaterThanOrEqualTo(90));
    expect(emitter.particles[data]!.length, lessThan(10));
  });

  test('painter writes one atlas entry per live particle', () {
    final data = _data(rateOverDuration: 50);
    final emitter = _emitter([data]);
    for (var t = 0; t <= 1000; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
    }
    final recorder = ui.PictureRecorder();
    ParticleImagePainter(
      emitter: emitter,
    ).paint(Canvas(recorder), const Size(100, 100));
    recorder.endRecording().dispose();
    expect(emitter.particlesDraw[data]!.count, 50);
  });

  testWidgets('attractor target goes through toLocal', (tester) async {
    await tester.pumpWidget(const SizedBox());
    final context = tester.element(find.byType(SizedBox));
    final data = _data(
      lifetime: 1,
      movement: PdMovement(
        attractor: PdMovementAttractor(
          context: context,
          targetOffset: const Offset(200, 50),
          lerp: const PNum.tween(0, 1),
        ),
      ),
    );
    final emitter = _emitter([data])
      ..toLocal = (point) => (point - const Offset(100, 0)) / 2;
    final particle = _spawn(data, emitter);
    particle.update(1000);
    // At progress 1 the particle sits on the local target (50, 25); the
    // default 40x40 sprite is anchored at its center.
    expect(particle.tx, closeTo(30, 0.01));
    expect(particle.ty, closeTo(5, 0.01));
  });

  testWidgets('ParticleFx removes its overlay when the last particle dies', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('host'))),
    );
    final data = _data(
      lifetime: 0.1,
      duration: const Duration(milliseconds: 100),
      bursts: const [PdBurst(time: Duration.zero, count: 3)],
    );
    var done = false;
    ParticleFx.play(
      tester.element(find.text('host')),
      particles: [data],
      rect: const Rect.fromLTWH(0, 0, 50, 50),
    ).then((_) => done = true);
    await tester.pump();
    expect(find.byType(ParticleImage), findsOneWidget);
    for (var i = 0; i < 200 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(done, isTrue);
    await tester.pump();
    expect(find.byType(ParticleImage), findsNothing);
  });

  test('bursts fire on the emitter clock', () {
    var started = 0;
    final data = _data(
      bursts: const [
        PdBurst(time: Duration.zero, count: 1),
        PdBurst(time: Duration(milliseconds: 100), count: 2),
        PdBurst(time: Duration(milliseconds: 250), count: 3),
      ],
      events: PdEvents(onEachParticleStart: () => started++),
    );
    final emitter = _emitter([data]);
    for (var t = 0; t <= 90; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
    }
    expect(started, 1);
    emitter.onTick(const Duration(milliseconds: 100));
    expect(started, 3);
    for (var t = 110; t <= 400; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
    }
    expect(started, 6);
  });

  test('bursts follow simulationSpeed', () {
    var started = 0;
    final data = _data(
      bursts: const [PdBurst(time: Duration(milliseconds: 100), count: 1)],
      events: PdEvents(onEachParticleStart: () => started++),
    );
    final emitter = _emitter([data])..simulationSpeed = 0.5;
    for (var t = 0; t <= 150; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
    }
    expect(started, 0);
    for (var t = 160; t <= 210; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
    }
    expect(started, 1);
  });

  test('looping systems fire their bursts every loop', () {
    var started = 0;
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(
          loop: true,
          duration: Duration(milliseconds: 200),
          lifetime: PNum.constant(0.05),
        ),
      ),
      bursts: const [PdBurst(time: Duration.zero, count: 2)],
      events: PdEvents(onEachParticleStart: () => started++),
    );
    final emitter = _emitter([data]);
    for (var t = 0; t <= 1000; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
    }
    expect(started, inInclusiveRange(8, 12));
  });

  test('events fire in order and the last one closes the system', () {
    final log = <String>[];
    final data = _data(
      lifetime: 0.05,
      duration: const Duration(milliseconds: 100),
      bursts: const [PdBurst(time: Duration.zero, count: 3)],
      events: PdEvents(
        onEachParticleStart: () => log.add('start'),
        onFirstParticleFinished: () => log.add('first'),
        onEachParticleFinished: () => log.add('each'),
        onLastParticleFinished: () => log.add('last'),
      ),
    );
    final emitter = _emitter([data]);
    for (var t = 0; t <= 500; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
    }
    expect(log.where((e) => e == 'start').length, 3);
    expect(log.where((e) => e == 'each').length, 3);
    expect(log.where((e) => e == 'first').length, 1);
    expect(log.where((e) => e == 'last').length, 1);
    expect(log.last, 'last');
    expect(emitter.controller.state, ParticleState.killed);
  });

  test('stop() ends the emission and the system dies with its particles', () {
    var started = 0;
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(loop: true, lifetime: PNum.constant(0.1)),
      ),
      ratePerSecond: 100,
      events: PdEvents(onEachParticleStart: () => started++),
    );
    final emitter = _emitter([data]);
    for (var t = 0; t <= 200; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
    }
    emitter.controller.stop();
    final atStop = started;
    for (var t = 210; t <= 600; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
    }
    expect(started, atStop);
    expect(emitter.controller.state, ParticleState.killed);
  });

  test('PNum.keys interpolates keyframes with per-segment curves', () {
    const keys = PNum.keys([
      PKey(0, 0),
      PKey(0.5, 1, curve: Curves.easeIn),
      PKey(1, 0),
    ]);
    expect(keys.eval(0, 0), 0);
    expect(keys.eval(0.25, 0), 0.5);
    expect(keys.eval(0.5, 0), 1);
    expect(keys.eval(0.75, 0), closeTo(1 - Curves.easeIn.transform(0.5), 1e-9));
    expect(keys.eval(1, 0), 0);
  });

  test('noise is smooth, bounded and moves particles', () {
    for (var x = 0.0; x < 20; x += 0.37) {
      final n = ParticleUtils.noise1(x);
      expect(n, inInclusiveRange(-1, 1));
      expect((ParticleUtils.noise1(x + 0.001) - n).abs(), lessThan(0.01));
    }
    final data = _data(
      movement: const PdMovement(
        noise: PdMovementNoise(strength: PNum.constant(100), frequency: 2),
      ),
    );
    final particle = _spawn(data, _emitter([data]));
    final start = Offset(particle.tx, particle.ty);
    for (var t = 16; t <= 1000; t += 16) {
      particle.update(t);
    }
    expect((Offset(particle.tx, particle.ty) - start).distance, greaterThan(1));
  });

  test('presets build and emit', () {
    var started = 0;
    final presets = {
      'confetti': ParticlePresets.confetti(texture: 'test.png'),
      for (final entry in ParticlePresets.catalog.entries)
        entry.key: entry.value(),
    };
    for (final entry in presets.entries) {
      started = 0;
      final data = entry.value.copyWith(
        events: PdEvents(onEachParticleStart: () => started++),
      );
      ParticleEmitter.particlesTextures[data.settings.shape.shapePath] = _image;
      final emitter = _emitter([data]);
      for (var t = 0; t <= 1000; t += 10) {
        emitter.onTick(Duration(milliseconds: t));
      }
      expect(started, greaterThan(0), reason: entry.key);
    }
  });

  testWidgets('flyToTarget preset homes in on its target', (tester) async {
    final target = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            Positioned(
              left: 300,
              top: 300,
              width: 20,
              height: 20,
              child: SizedBox(key: target),
            ),
          ],
        ),
      ),
    );
    final data = ParticlePresets.flyToTarget(
      context: tester.element(find.byKey(target)),
      target: target,
      texture: 'test.png',
      count: 1,
      size: 10,
    );
    ParticleEmitter.particlesTextures[data.settings.shape.shapePath] = _image;
    final emitter = _emitter([data]);
    emitter.onTick(Duration.zero);
    Offset center() {
      final p = emitter.particles[data]!.single;
      return Offset(p.tx + 5, p.ty + 5);
    }

    const goal = Offset(310, 310);
    expect((center() - goal).distance, greaterThan(200));
    for (var t = 10; t <= 690; t += 10) {
      emitter.onTick(Duration(milliseconds: t));
    }
    expect((center() - goal).distance, lessThan(60));
  });

  test('CurvePoints evaluates its Bezier control points', () {
    final linear = CurvePoints(const [CurvePoint(y: 0), CurvePoint(y: 1)]);
    expect(linear.transform(0.5), closeTo(0.5, 1e-9));
    final eased = CurvePoints(const [
      CurvePoint(y: 0),
      CurvePoint(y: 1),
      CurvePoint(y: 1),
    ]);
    expect(eased.transform(0.5), closeTo(0.75, 1e-9));
  });
}
