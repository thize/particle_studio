import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:particle_studio/particle_studio.dart';

/// 64x32 sheet standing in for default.webp (square and circle tiles).
Future<ui.Image> _spriteSheet() {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final paint = Paint()..color = const Color(0xFFFFFFFF);
  canvas.drawRect(const Rect.fromLTWH(0, 0, 32, 32), paint);
  canvas.drawCircle(const Offset(48, 16), 16, paint);
  return recorder.endRecording().toImage(64, 32);
}

/// Workloads are identical across the test VM and compiled hosts.
const workloads = <String, int>{
  'sprites': 2000,
  '5k': 5000,
  '10k': 10000,
  '20k': 20000,
  'ribbons': 1000,
  'cascade': 500,
  if (bool.fromEnvironment('STRESS')) ...{
    '30k': 30000,
    '50k': 50000,
    '100k': 100000,
  },
};

/// Measures simulation and recording, excluding GPU work and presentation.
Future<Map<String, num>> measure(String scenario) async {
  final cap = workloads[scenario]!;
  final key = const PdShapeCircle().shapePath;
  final existing = ParticleEmitter.particlesTextures[key];
  if (existing == null) {
    ParticleEmitter.particlesTextures[key] = await _spriteSheet();
  }
  const child = ParticleData(
    emission: PdEmission(bursts: [PdBurst(time: Duration.zero, count: 2)]),
    settings: PdSettings(
      randomSeed: 9,
      maxParticles: 5000,
      time: PdsTime(lifetime: PNum.constant(.4)),
    ),
  );
  final data = ParticleData(
    subEmitters: scenario == 'cascade'
        ? const PdSubEmitters(
            birth: ParticleData(
              emission: PdEmission(
                bursts: [PdBurst(time: Duration.zero, count: 2)],
              ),
              settings: PdSettings(
                randomSeed: 3,
                maxParticles: 3000,
                time: PdsTime(lifetime: PNum.constant(.3)),
              ),
              subEmitters: PdSubEmitters(death: child),
            ),
            death: child,
          )
        : const PdSubEmitters(),
    emission: PdEmission(
      ratePerSecond: cap * 2.0,
      shape: const PdEmissionShapeCircle(radius: 50),
    ),
    movement: const PdMovement(
      gravity: PNum.constant(300),
      noise: PdMovementNoise(strength: PNum.constant(40)),
    ),
    settings: PdSettings(
      maxParticles: cap,
      randomSeed: 1,
      startSpeed: const PNum.range(50, 300),
      colorOverLifetime: const PColor.gradient([
        Color(0xFFFFFFFF),
        Color(0x00FFFFFF),
      ]),
      sizeOverLifetime: const PNum.tween(1, 0),
      time: const PdsTime(loop: true, lifetime: PNum.constant(2)),
      trail: scenario == 'ribbons'
          ? const PdTrail(lifetime: .32, minVertexDistance: 0)
          : null,
    ),
  );
  const size = Size(400, 400);
  final emitter = ParticleEmitter(
    controller: ParticleController(autoStart: false)..start(),
    particlesData: [data],
    size: size,
  )..init();
  final painter = ParticleImagePainter(emitter: emitter);
  final timer = Stopwatch();
  final samples = List<int>.filled(300, 0);
  int peak = 0, simulation = 0, recording = 0, peakChild = 0;
  try {
    for (int i = 0; i < 360; i++) {
      timer
        ..reset()
        ..start();
      emitter.onTick(Duration(milliseconds: i * 16));
      final split = timer.elapsedMicroseconds;
      final recorder = ui.PictureRecorder();
      painter.paint(Canvas(recorder), size);
      recorder.endRecording().dispose();
      timer.stop();
      if (i < 60) continue;
      final elapsed = timer.elapsedMicroseconds;
      samples[i - 60] = elapsed;
      simulation += split;
      recording += elapsed - split;
      final live = emitter.liveCount;
      if (live > peak) peak = live;
      final n = emitter.particles[child]?.length ?? 0;
      if (n > peakChild) peakChild = n;
    }
    samples.sort();
    return {
      'peak': peak,
      'peakChild': peakChild,
      'live': emitter.particles[data]!.length,
      'simUs': simulation / 300,
      'paintUs': recording / 300,
      'meanUs': (simulation + recording) / 300,
      'p50': samples[149],
      'p95': samples[284],
      'p99': samples[296],
      'max': samples.last,
    };
  } finally {
    emitter.dispose();
    if (existing == null) ParticleEmitter.clearTextures([key]);
  }
}
