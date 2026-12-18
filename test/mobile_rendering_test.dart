import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:particle_studio/particle_studio.dart';

const size = Size(160, 160);

ParticleEmitter spawn(PdSettings settings, int count) {
  final data = ParticleData(
    settings: settings.copyWith(maxParticles: count, randomSeed: 11),
    emission: PdEmission(
      shape: const PdEmissionShapePoint(),
      bursts: [PdBurst(time: Duration.zero, count: count)],
    ),
  );
  final emitter = ParticleEmitter(
    controller: ParticleController(autoStart: false)..start(),
    particlesData: [data],
    size: size,
  )..init();
  addTearDown(emitter.dispose);
  emitter.onTick(const Duration(milliseconds: 1));
  return emitter;
}

void record(ParticleEmitter emitter, {Rect? clip}) {
  final recorder = ui.PictureRecorder();
  ParticleImagePainter(
    emitter: emitter,
    cullRect: clip,
  ).paint(Canvas(recorder), size);
  recorder.endRecording().dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    ParticleEmitter.particlesTextures[const PdShapeCircle().shapePath] =
        await createTestImage(width: 64, height: 32);
  });
  tearDownAll(
    () => ParticleEmitter.clearTextures([const PdShapeCircle().shapePath]),
  );
  test(
    'A short launch shows a rear trail without moving the particle',
    () async {
      Future<int> outside(PdTrail trail, double speed) async {
        final e = spawn(
          PdSettings(
            startSize: const PSize.square(24),
            startSpeed: PNum.constant(speed),
            trail: trail,
          ),
          1,
        );
        e.onTick(const Duration(milliseconds: 17));
        final p = e.particles.values.single.single;
        final position = p.position;
        final recorder = ui.PictureRecorder();
        ParticleImagePainter(emitter: e).paint(Canvas(recorder), size);
        final picture = recorder.endRecording();
        final image = await picture.toImage(160, 160);
        final pixels = (await image.toByteData())!;
        image.dispose();
        picture.dispose();
        expect(p.position, position);
        var result = 0;
        for (int y = 0; y < 160; y++) {
          for (int x = 0; x < 160; x++) {
            if ((x - 80) * (x - 80) + (y - 80) * (y - 80) > 400 &&
                pixels.getUint8((y * 160 + x) * 4 + 3) > 10) {
              result++;
            }
          }
        }
        return result;
      }

      const trail = PdTrail(rearOffset: 1, minLength: 32);
      expect(await outside(const PdTrail(), 10), 0);
      expect(await outside(trail, 10), greaterThan(5));
      expect(await outside(trail, 0), 0);
    },
  );
  test('Culling never stops simulation or discards a visible trail', () {
    final e = spawn(
      const PdSettings(
        startSpeed: PNum.constant(40),
        trail: PdTrail(minVertexDistance: 0),
      ),
      5,
    );
    e.onTick(const Duration(milliseconds: 50));
    final draw = e.particlesDraw.values.single;
    record(e, clip: const Rect.fromLTWH(400, 400, 10, 10));
    expect(draw.count, 0);
    expect(draw.trailVertexCount, greaterThan(0));
    expect(e.liveCount, 5);
    record(e);
    expect(draw.count, 5);
  });
  test(
    'Index pages preserve more than 16,383 quads and reset after trimming',
    () {
      const n = 16400;
      final e = spawn(
        const PdSettings(startSize: PSize(PNum.constant(3), PNum.constant(6))),
        n,
      );
      for (var i = 0; i < 3; i++) {
        if (i == 2) e.trimMemory();
        record(e);
        expect(e.particlesDraw.values.single.count, n);
      }
    },
  );
  test('Ribbon pages survive the 16-bit boundary without linking emitters', () {
    final e = spawn(
      const PdSettings(trail: PdTrail(minVertexDistance: 0, lifetime: 1)),
      1000,
    );
    for (var i = 1; i <= 40; i++) {
      e.onTick(Duration(milliseconds: 1 + 16 * i));
    }
    record(e);
    final draw = e.particlesDraw.values.single;
    expect(draw.trailVertexCount, greaterThan(6 * 32768));
    final count = draw.trailVertexCount;
    e.trimMemory();
    record(e);
    expect(draw.trailVertexCount, count);
  });
  test('A transparent sprite still updates and expires', () {
    final e = spawn(
      const PdSettings(
        startColor: PColor.solid(Color(0x00ffffff)),
        time: PdsTime(loop: false, lifetime: PNum.constant(.1)),
      ),
      1,
    );
    record(e);
    expect(e.particlesDraw.values.single.count, 0);
    expect(e.liveCount, 1);
    e.onTick(const Duration(milliseconds: 200));
    e.onTick(const Duration(milliseconds: 216));
    expect(e.liveCount, 0);
  });
  test('Cached fades retain the original gradient rounding', () {
    const gradient = PColor.gradient([Color(0xff55aa77), Color(0x0055aa77)]);
    final e = spawn(const PdSettings(colorOverLifetime: gradient), 1);
    for (var t = 1; t < 990; t += 7) {
      e.onTick(Duration(milliseconds: t));
      final p = e.particles.values.single.single;
      expect(p.colorValue, gradient.eval(p.progress, 0));
    }
  });
  testWidgets('Memory pressure drops idle pool and preserves live sprites', (
    tester,
  ) async {
    final c = ParticleController();
    await tester.pumpWidget(
      ParticleImage(
        controller: c,
        particlesData: const [
          ParticleData(
            settings: PdSettings(
              time: PdsTime(loop: false, lifetime: PNum.constant(.05)),
            ),
            emission: PdEmission(
              bursts: [PdBurst(time: Duration.zero, count: 10)],
            ),
          ),
          ParticleData(
            emission: PdEmission(
              bursts: [PdBurst(time: Duration.zero, count: 3)],
            ),
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 16));
    expect(c.pooled, 10);
    expect(c.particleCount, 3);
    tester.binding.handleMemoryPressure();
    expect(c.pooled, 0);
    expect(c.particleCount, 3);
    await tester.pump(const Duration(milliseconds: 16));
    expect(c.batches, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
