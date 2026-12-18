import 'dart:io';
import 'dart:ui';
import 'package:flutter/widgets.dart';
import 'package:flutter/scheduler.dart';
import 'package:particle_studio/particle_studio.dart';
import '../../test/benchmark_runner.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final picture = PictureRecorder();
  Canvas(picture).drawCircle(
    const Offset(48, 16),
    16,
    Paint()..color = const Color(0xffffffff),
  );
  ParticleEmitter.particlesTextures[const PdShapeCircle().shapePath] =
      await picture.endRecording().toImage(64, 32);
  final samples = <FrameTiming>[];
  SchedulerBinding.instance.addTimingsCallback(samples.addAll);
  for (final cap in workloads.values.take(4)) {
    final controller = ParticleController();
    final data = ParticleData(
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
      ),
    );
    runApp(
      Center(
        child: SizedBox.square(
          dimension: 400,
          child: ParticleImage(
            key: UniqueKey(),
            particlesData: [data],
            controller: controller,
          ),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(seconds: 2));
    samples.clear();
    await Future<void>.delayed(const Duration(seconds: 4));
    for (final name in ['build', 'raster', 'span']) {
      final times =
          samples
              .map(
                (f) =>
                    (name == 'build'
                            ? f.buildDuration
                            : name == 'raster'
                            ? f.rasterDuration
                            : f.totalSpan)
                        .inMicroseconds,
              )
              .toList()
            ..sort();
      if (times.isNotEmpty) {
        stdout.writeln(
          'FRAME $cap live=${controller.particleCount} count=${times.length} $name ${[50, 95, 99].map((p) => times[(times.length * p / 100).ceil() - 1]).join(" ")} RSS ${ProcessInfo.currentRss}',
        );
      }
    }
  }
  await stdout.flush();
  exit(0);
}
