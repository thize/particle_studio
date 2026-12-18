import 'dart:io' show Platform;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:particle_studio/particle_studio.dart';

/// Stands in for the package's default.webp: 64x32, left tile a white square
/// (frame 0, PdShapeSquare), right tile a white circle (frame 1,
/// PdShapeCircle).
Future<ui.Image> _spriteSheet() {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final paint = Paint()..color = const Color(0xFFFFFFFF);
  canvas.drawRect(const Rect.fromLTWH(0, 0, 32, 32), paint);
  canvas.drawCircle(const Offset(48, 16), 16, paint);
  return recorder.endRecording().toImage(64, 32);
}

/// A 32x32 white circle, for any other texture a preset may use.
Future<ui.Image> _circle() {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawCircle(
    const Offset(16, 16),
    16,
    Paint()..color = const Color(0xFFFFFFFF),
  );
  return recorder.endRecording().toImage(32, 32);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    ParticleEmitter.particlesTextures[const PdShapeCircle().shapePath] =
        await _spriteSheet();
    for (final build in ParticlePresets.catalog.values) {
      for (final path in build().settings.shape.texturePaths) {
        if (ParticleEmitter.particlesTextures.containsKey(path)) continue;
        ParticleEmitter.particlesTextures[path] = await _circle();
      }
    }
  });

  for (final entry in ParticlePresets.catalog.entries) {
    testWidgets('golden: ${entry.key}', (tester) async {
      final boundary = GlobalKey();
      final base = entry.value();
      final data = base.copyWith(
        settings: base.settings.copyWith(randomSeed: 1),
      );
      final controller = ParticleController(autoStart: true);

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              key: boundary,
              child: SizedBox(
                width: 200,
                height: 200,
                child: ColoredBox(
                  color: const Color(0xFF000000),
                  child: ParticleImage(
                    particlesData: [data],
                    controller: controller,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // A fixed time, the same on every run. One-shot bursts are shot at
      // 120 ms: sparkle's particles (lifetimes up to 0.35 s) are already gone
      // at 600 ms and the golden would be blank.
      final atMs = data.settings.time.loop ? 600 : 120;
      controller
        ..pause()
        ..simulate(Duration(milliseconds: atMs));
      await tester.pump();

      // The Linux rasterizer rounds one channel differently on fountain.
      final folder = Platform.isLinux && entry.key == 'fountain'
          ? 'goldens/linux'
          : 'goldens';
      await expectLater(
        find.byKey(boundary),
        matchesGoldenFile('$folder/${entry.key}.png'),
      );
      await tester.pumpWidget(const SizedBox());
    });
  }
}
