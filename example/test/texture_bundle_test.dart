// Chrome widget tests run in an iframe without the application asset bundle.
// Check the packaged textures on the VM and the release build in a browser.
@TestOn('vm')
library;

import 'package:flutter/widgets.dart';
import 'package:particle_studio_example/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:particle_studio/particle_studio.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final paths = [
      'assets/mist.webp',
      'assets/glow.webp',
      'assets/snow_flake_small.webp',
      'assets/snow_flake_big.webp',
      'assets/celebration.webp',
      'assets/ribbons.webp',
      'assets/star.webp',
      'assets/coin.webp',
      'assets/coin_rotation.webp',
      'assets/hit_dot.webp',
      'assets/hit_spark.webp',
      'assets/diamond.webp',
      'assets/sparkle_round.webp',
      'assets/confetti_piece.webp',
      'packages/particle_studio/assets/images/default.webp',
    ];
    await ParticleEmitter.preloadTextures(
      paths,
    ).timeout(const Duration(seconds: 12));
    expect(ParticleEmitter.particlesTextures.keys, containsAll(paths));
  });

  test('The circle tile has a transparent border and a solid center', () async {
    final image =
        ParticleEmitter.particlesTextures[const PdShapeCircle().shapePath]!;
    final bytes = (await image.toByteData())!;
    final n = image.height;
    expect(image.width, 2 * n);
    int alpha(int x, int y) =>
        bytes.getUint8((y * image.width + n + x) * 4 + 3);
    for (var i = 0; i < n; i++) {
      expect(alpha(0, i) + alpha(n - 1, i) + alpha(i, 0) + alpha(i, n - 1), 0);
    }
    expect(alpha(n ~/ 2, n ~/ 2), 255);
  });

  Future<void> advance(WidgetTester tester, int frames) async {
    for (int i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 32));
    }
  }

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Next effect'));
    await tester.pump();
    await advance(tester, 2);
  }

  ParticleController controller(WidgetTester tester) =>
      tester.widget<ParticleImage>(find.byType(ParticleImage)).controller!;

  testWidgets(
    'Fireworks create child sparks, buttons replay, and arrivals count once',
    (tester) async {
      await tester.pumpWidget(const Showcase());
      await advance(tester, 3);
      expect(controller(tester).particleCount, greaterThan(0));
      for (int i = 0; i < 3; i++) {
        await next(tester);
      }
      await advance(tester, 66);
      expect(controller(tester).particleCount, greaterThan(30));
      await next(tester);
      await advance(tester, 42);
      final rest = tester.getCenter(find.text('Like'));
      await tester.tap(find.text('Like'));
      await tester.pump();
      await advance(tester, 4);
      expect(tester.getCenter(find.text('Like')), isNot(rest));
      await advance(tester, 10);
      expect(tester.getCenter(find.text('Like')), rest);
      expect(controller(tester).particleCount, greaterThan(0));
      await next(tester);
      double scale() => tester
          .widget<Transform>(find.byKey(const ValueKey('counter-bounce')))
          .transform
          .entry(0, 0);
      expect(scale(), 1);
      await advance(tester, 50);
      expect(scale(), lessThan(1));
      await advance(tester, 22);
      expect(scale(), 1);
      expect(find.text('10'), findsOneWidget);
      await tester.tap(find.text('Collect'));
      await advance(tester, 34);
      expect(find.text('10'), findsNothing);
      expect(find.text('20'), findsNothing);
      await advance(tester, 22);
      expect(find.text('20'), findsOneWidget);
    },
  );
  testWidgets('Coin trails follow the slider and stats can be hidden', (
    tester,
  ) async {
    await tester.pumpWidget(const Showcase());
    for (var i = 0; i < 5; i++) {
      await next(tester);
    }
    await advance(tester, 18);
    expect(find.byTooltip('Coin flight'), findsNothing);
    expect(find.text('100%'), findsOneWidget);
    expect(find.textContaining('FPS'), findsOneWidget);
    final slider = find.byKey(const ValueKey('coin-trails'));
    await tester.tapAt(tester.getCenter(slider));
    await tester.pump();
    expect(find.text('50%'), findsOneWidget);
    await tester.drag(slider, const Offset(-260, 0));
    await tester.pump();
    await advance(tester, 18);
    expect(find.text('0%'), findsOneWidget);
    expect(controller(tester).trails, 0);
    await tester.tap(find.byTooltip('Hide performance'));
    await tester.pump();
    expect(find.textContaining('FPS'), findsNothing);
    expect(find.byTooltip('Show performance'), findsOneWidget);
  });
  testWidgets(
    'Spinning coins launch every 100 ms and reach the target with trails',
    (tester) async {
      await tester.pumpWidget(const Showcase());
      for (var i = 0; i < 5; i++) {
        await next(tester);
      }
      await tester.drag(
        find.byKey(const ValueKey('coin-trails')),
        const Offset(260, 0),
      );
      await tester.pump();
      expect(find.text('100%'), findsOneWidget);
      final data = tester
          .widget<ParticleImage>(find.byType(ParticleImage))
          .particlesData
          .single;
      expect(data.emission.shape, isA<PdEmissionShapeLine>());
      expect(data.emission.bursts.last.time, const Duration(milliseconds: 900));
      expect(data.settings.time.lifetime.eval(0, 0), .7);
      expect(data.settings.trail!.minLength, 0);
      expect(data.settings.trail!.rearOffset, greaterThan(0));
      await advance(tester, 10);
      expect(controller(tester).trails, greaterThan(0));
      await advance(tester, 51);
      expect(find.text('10'), findsOneWidget);
    },
  );
  testWidgets('Snow and confetti repaint on consecutive frames', (
    tester,
  ) async {
    await tester.pumpWidget(const Showcase());
    for (var i = 1; i <= 14; i++) {
      await next(tester);
      if (i != 9 && i != 14) continue;
      final c = controller(tester);
      final before = c.paintCount;
      for (var j = 0; j < 68; j++) {
        await tester.pump(const Duration(microseconds: 16667));
      }
      expect(c.paintCount - before, 68);
      expect(find.textContaining('Paint 60/s'), findsOneWidget);
    }
  });
  testWidgets('Playground reaches each requested count and pauses', (
    tester,
  ) async {
    await tester.pumpWidget(const Showcase());
    for (int i = 0; i < 7; i++) {
      await next(tester);
    }
    for (final n in [5000, 10000, 20000]) {
      await tester.tap(find.text('${n ~/ 1000}k'));
      await advance(tester, 10);
      expect(controller(tester).particleCount, n);
      expect(find.textContaining('$n live'), findsOneWidget);
    }
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    final now = controller(tester).seconds;
    await advance(tester, 5);
    expect(controller(tester).seconds, now);
    await tester.pumpWidget(const SizedBox());
  });
}
