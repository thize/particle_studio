import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:particle_studio/particle_studio.dart';

/// Flutter host for on-device profiling. Run in profile mode on a phone.
/// Debug or virtual device results are useful for functional checks only.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 32, 32),
    Paint()..color = const Color(0xffffffff),
  );
  canvas.drawCircle(
    const Offset(48, 16),
    16,
    Paint()..color = const Color(0xffffffff),
  );
  final pic = recorder.endRecording();
  ParticleEmitter.particlesTextures[const PdShapeCircle().shapePath] = await pic
      .toImage(64, 32);
  pic.dispose();
  final frames = <ui.FrameTiming>[];
  WidgetsBinding.instance.addTimingsCallback(frames.addAll);
  const smoke = bool.fromEnvironment('SMOKE');
  const loads = smoke
      ? [500, 2000, 1000, 5000]
      : [500, 2000, 1000, 5000, 10000, 20000];
  for (final count in loads) {
    final ribbons = count == 1000, quads = count == 5000;
    final data = ParticleData(
      emission: PdEmission(
        ratePerSecond: count * 2.0,
        shape: const PdEmissionShapeCircle(radius: 24),
      ),
      movement: const PdMovement(
        gravity: PNum.constant(75),
        noise: PdMovementNoise(strength: PNum.constant(40)),
      ),
      settings: PdSettings(
        randomSeed: 1,
        maxParticles: count,
        startSpeed: const PNum.range(30, 140),
        startSize: quads
            ? const PSize(PNum.constant(3), PNum.constant(9))
            : const PSize.square(6),
        colorOverLifetime: const PColor.gradient([
          Color(0xFFFFFFFF),
          Color(0x00FFFFFF),
        ]),
        sizeOverLifetime: const PNum.tween(1, 0),
        alignToDirection: quads,
        trail: ribbons
            ? const PdTrail(lifetime: .32, minVertexDistance: 0)
            : null,
        time: const PdsTime(loop: true, lifetime: PNum.constant(2)),
      ),
    );
    final controller = ParticleController();
    runApp(
      ColoredBox(
        color: const Color(0xff141129),
        child: Center(
          child: SizedBox.square(
            dimension: 300,
            child: ParticleImage(
              key: UniqueKey(),
              particlesData: [data],
              controller: controller,
            ),
          ),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(seconds: 2));
    frames.clear();
    await Future<void>.delayed(const Duration(seconds: smoke ? 2 : 8));
    String stats(Duration Function(ui.FrameTiming) pick) {
      final samples = frames.map((f) => pick(f).inMicroseconds).toList()
        ..sort();
      if (samples.isEmpty) return 'empty';
      return [
        50,
        95,
        99,
      ].map((p) => samples[(p * samples.length / 100).ceil() - 1]).join('/');
    }

    print(
      'STUDIO cap=$count live=${controller.particleCount} n=${frames.length} buildUs=${stats((f) => f.buildDuration)} rasterUs=${stats((f) => f.rasterDuration)} spanUs=${stats((f) => f.totalSpan)}',
    );
  }
  runApp(const SizedBox.shrink());
  print('STUDIO finished');
}
