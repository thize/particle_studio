import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:particle_studio/particle_editor.dart';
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

const _time = PdsTime(
  loop: false,
  duration: Duration(seconds: 1),
  lifetime: PNum.constant(10),
);

ParticleData _data({
  PdSettings settings = const PdSettings(
    startSpeed: PNum.constant(0),
    time: _time,
  ),
  PdEmission emission = const PdEmission(
    bursts: [PdBurst(time: Duration.zero, count: 1)],
    shape: PdEmissionShapePoint(),
  ),
  PdMovement movement = const PdMovement(),
  PdSubEmitters subEmitters = const PdSubEmitters(),
}) {
  for (final path in settings.shape.texturePaths) {
    ParticleEmitter.particlesTextures.putIfAbsent(path, () => _image);
  }
  return ParticleData(
    settings: settings,
    emission: emission,
    movement: movement,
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

double _distance(Particle p) => (p.position - const Offset(50, 50)).distance;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    _image = await _solidImage(4);
  });

  test('sphere shape: the 3D burst fills a disc, not a ring', () {
    final data = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(100),
        time: _time,
        randomSeed: 7,
      ),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 400)],
        shape: PdEmissionShapeSphere(radius: 0.001),
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 1000);
    final distances = [for (final p in emitter.particles[data]!) _distance(p)];
    // Never faster than the start speed, and many clearly slower (seen
    // along the view axis).
    expect(distances.reduce(math.max), lessThanOrEqualTo(100.5));
    final inside = distances.where((d) => d < 70).length;
    expect(inside, greaterThan(400 * 0.2));
    expect(distances.reduce(math.max), greaterThan(95));
  });

  test('several death sub-emitters all fire', () {
    final flash = _data(
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 2)],
        shape: PdEmissionShapePoint(),
      ),
    );
    final sparks = _data(
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 3)],
        shape: PdEmissionShapePoint(),
      ),
    );
    final rocket = _data(
      settings: const PdSettings(
        startSpeed: PNum.constant(0),
        time: PdsTime(
          loop: false,
          duration: Duration(seconds: 1),
          lifetime: PNum.constant(0.1),
        ),
      ),
      subEmitters: PdSubEmitters(death: flash, deaths: [sparks]),
    );
    final emitter = _emitter([rocket]);
    _run(emitter, 0, 300);
    expect(emitter.particles[flash], hasLength(2));
    expect(emitter.particles[sparks], hasLength(3));
  });

  test('several continuous birth sub-emitters follow the parent', () {
    ParticleData trail(int rate) => _data(
      emission: PdEmission(
        ratePerSecond: rate.toDouble(),
        shape: const PdEmissionShapePoint(),
      ),
    );
    final a = trail(100);
    final b = trail(50);
    final rocket = _data(
      settings: const PdSettings(startSpeed: PNum.constant(0), time: _time),
      subEmitters: PdSubEmitters(births: [a, b]),
    );
    final emitter = _emitter([rocket]);
    _run(emitter, 0, 1000);
    expect(emitter.particles[a]!.length, closeTo(100, 3));
    expect(emitter.particles[b]!.length, closeTo(50, 3));
  });

  test('limit velocity: the frame rate sets how fast the excess goes', () {
    double travelled(double frameRate) {
      final data = _data(
        settings: const PdSettings(
          startSpeed: PNum.constant(1000),
          time: _time,
        ),
        emission: const PdEmission(
          bursts: [PdBurst(time: Duration.zero, count: 1)],
          shape: PdEmissionShapeCircle(radius: 0.001, arc: 1),
        ),
        movement: PdMovement(
          limitVelocity: PdLimitVelocity(
            limit: const PNum.constant(0),
            dampen: 0.1,
            frameRate: frameRate,
          ),
        ),
      );
      final emitter = _emitter([data]);
      _run(emitter, 0, 2000);
      return _distance(emitter.particles[data]!.single);
    }

    // Continuous limit of removing 10 % per frame: v0 / (-ln(0.9) * fps).
    expect(travelled(30), closeTo(1000 / (-math.log(0.9) * 30), 15));
    expect(travelled(120), closeTo(1000 / (-math.log(0.9) * 120), 5));
  });

  test('limit velocity drag slows particles even under the limit', () {
    final data = _data(
      settings: const PdSettings(startSpeed: PNum.constant(100), time: _time),
      emission: const PdEmission(
        bursts: [PdBurst(time: Duration.zero, count: 1)],
        shape: PdEmissionShapeCircle(radius: 0.001, arc: 1),
      ),
      movement: const PdMovement(
        limitVelocity: PdLimitVelocity(
          limit: PNum.constant(10000),
          drag: PNum.constant(2),
        ),
      ),
    );
    final emitter = _emitter([data]);
    _run(emitter, 0, 3000);
    // 100 / 2 px in total with e^-2t drag.
    expect(_distance(emitter.particles[data]!.single), closeTo(50, 2));
  });

  group('3D rotation', () {
    Particle spawn(PdRotation3D rotation, {double flip = 0}) {
      final data = _data(
        settings: PdSettings(
          startSpeed: const PNum.constant(0),
          startSize: const PSize.square(20),
          time: _time,
          rotation3D: rotation,
          randomizeRotationDirection: flip,
        ),
      );
      final emitter = _emitter([data]);
      _run(emitter, 0, 0);
      return emitter.particles[data]!.single;
    }

    double length(double x, double y) => math.sqrt(x * x + y * y);

    test('untilted it is the plain quad', () {
      final p = spawn(const PdRotation3D());
      expect(p.projected3D, isTrue);
      expect(p.axisAx, closeTo(10, 1e-6));
      expect(p.axisAy, closeTo(0, 1e-6));
      expect(p.axisBx, closeTo(0, 1e-6));
      // The "up" side points up the screen.
      expect(p.axisBy, closeTo(-10, 1e-6));
    });

    test('turned 90 deg around X it is seen edge-on', () {
      final p = spawn(const PdRotation3D(startX: PNum.constant(90)));
      expect(length(p.axisAx, p.axisAy), closeTo(10, 1e-6));
      expect(length(p.axisBx, p.axisBy), closeTo(0, 1e-6));
    });

    test('a tilted system starts edge-on; thickness keeps a sliver', () {
      final flat = spawn(const PdRotation3D(alignX: -90));
      expect(length(flat.axisBx, flat.axisBy), closeTo(0, 1e-6));
      final thick = spawn(const PdRotation3D(alignX: -90, thickness: 0.3));
      expect(length(thick.axisBx, thick.axisBy), closeTo(3, 1e-6));
      expect(length(thick.axisAx, thick.axisAy), closeTo(10, 1e-6));
    });

    test('spin around X folds the quad over time', () {
      final data = _data(
        settings: const PdSettings(
          startSpeed: PNum.constant(0),
          startSize: PSize.square(20),
          time: _time,
          rotation3D: PdRotation3D(angularX: PNum.constant(90)),
        ),
      );
      final emitter = _emitter([data]);
      _run(emitter, 0, 1000);
      final p = emitter.particles[data]!.single;
      expect(length(p.axisBx, p.axisBy), closeTo(0, 0.5));
    });
  });

  test('randomizeRotationDirection 1 spins every particle the other way', () {
    double spin(double flip) {
      final data = _data(
        settings: PdSettings(
          startSpeed: const PNum.constant(0),
          time: _time,
          angularVelocity: const PNum.constant(90),
          randomizeRotationDirection: flip,
        ),
      );
      final emitter = _emitter([data]);
      _run(emitter, 0, 500);
      return emitter.particles[data]!.single.angle;
    }

    expect(spin(0), closeTo(math.pi / 4, 0.01));
    expect(spin(1), closeTo(-math.pi / 4, 0.01));
  });

  test('new configs write themselves back as Dart', () {
    const settings = PdSettings(
      rotation3D: PdRotation3D(
        angularX: PNum.range(250, 400),
        alignX: -90,
        thickness: 0.3,
      ),
      randomizeRotationDirection: 0.73,
    );
    final code = settings.toDart();
    expect(code, contains('PdRotation3D('));
    expect(code, contains('alignX: -90'));
    expect(code, contains('randomizeRotationDirection: 0.73'));
    const limit = PdLimitVelocity(
      limit: PNum.constant(10),
      frameRate: 60,
      drag: PNum.constant(1),
      multiplyDragByVelocity: true,
    );
    expect(limit.toDart(), contains('frameRate: 60'));
    expect(limit.toDart(), contains('multiplyDragByVelocity: true'));
    expect(
      const PdEmissionShapeSphere(radius: 111, radiusThickness: 0).toDart(),
      contains('PdEmissionShapeSphere(radius: 111'),
    );
    final subs = PdSubEmitters(deaths: [ParticleData(), ParticleData()]);
    expect(subs.toDart(), contains('deaths: ['));
    expect(subs.copyWith(births: [ParticleData()]).births, hasLength(1));
  });

  test('the editor rebuild keeps the new fields', () {
    const settings = PdSettings(
      rotation3D: PdRotation3D(alignX: -90),
      randomizeRotationDirection: 0.5,
      colorOverLifetime: PColorSolid(Color(0xFFF44336)),
    );
    final rebuilt = rebuildSettings(settings, colorOverLifetime: null);
    expect(rebuilt.rotation3D?.alignX, -90);
    expect(rebuilt.randomizeRotationDirection, 0.5);
    expect(rebuildSettings(settings, rotation3D: null).rotation3D, isNull);
    final subs = rebuildSubEmitters(
      PdSubEmitters(deaths: [ParticleData()], births: [ParticleData()]),
      death: null,
    );
    expect(subs.deaths, hasLength(1));
    expect(subs.births, hasLength(1));
    const limit = PdLimitVelocity(
      limit: PNum.constant(1),
      drag: PNum.constant(2),
      frameRate: 120,
    );
    final noDrag = rebuildLimitVelocity(limit, drag: null);
    expect(noDrag.drag, isNull);
    expect(noDrag.frameRate, 120);
  });
}
