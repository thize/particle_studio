import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:particle_studio/particle_editor.dart';
import 'package:particle_studio/particle_studio.dart';
import 'package:particle_studio_example/main.dart';

void main() {
  testWidgets('All scenes play, pause and restart with their own systems', (
    tester,
  ) async {
    await tester.pumpWidget(const Showcase());
    final names = <String>{};
    for (var i = 0; i < 17; i++) {
      final stage = tester.widget<ParticleImage>(find.byType(ParticleImage));
      expect(stage.particlesData, isNotEmpty);
      if (i == 5) {
        final coin = stage.particlesData.single;
        expect(coin.settings.shape.shapePath, 'assets/coin_rotation.webp');
        expect((coin.settings.shape.tile as PdTileFPS).fps, 30);
        expect(coin.emission.bursts.length, 10);
        final editable = coin.copyWith(
          movement: PdMovement(gravity: coin.movement.gravity),
          events: const PdEvents(),
        );
        expect(
          ParticleProject.decode(
            ParticleProject.encode([editable]),
          ).single.subEmitters.deaths,
          hasLength(2),
        );
      } else {
        final project = ParticleProject.encode(stage.particlesData);
        expect(
          ParticleProject.decode(project),
          hasLength(stage.particlesData.length),
        );
      }
      if (i == 9) {
        expect(stage.particlesData, hasLength(2));
        for (final side in stage.particlesData) {
          expect(side.emission.bursts.single.count, 100);
          expect(side.settings.shape.shapePath, 'assets/celebration.webp');
          expect(side.settings.time.loop, isFalse);
        }
      }
      names.add(
        tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).join(),
      );
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      expect(stage.controller!.isPaused, isTrue);
      await tester.tap(find.byTooltip('Replay (R)'));
      await tester.pump();
      expect(
        tester.widget<ParticleImage>(find.byType(ParticleImage)).controller,
        isNot(stage.controller),
      );
      await tester.tap(find.byTooltip('Next effect'));
      await tester.pump();
    }
    expect(names, hasLength(17));
    expect(find.text('Confetti Celebration'), findsOneWidget);
  });

  testWidgets('Compact stage jumps to the lab and restores controls', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(640, 320);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const Showcase());
    await tester.tap(find.byTooltip('Choose scene'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final lab = find.text('Performance Playground');
    await tester.ensureVisible(lab);
    await tester.pump();
    await tester.tap(lab);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('5000'), findsOneWidget);
    await tester.tap(find.byTooltip('Hide controls (H) · Tap to return'));
    await tester.pump();
    expect(lab, findsNothing);
    await tester.tapAt(const Offset(80, 140));
    await tester.pump();
    expect(lab, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final size in [
    const Size(320, 640),
    const Size(360, 740),
    const Size(1280, 800),
  ]) {
    testWidgets('Editor opens with the stage systems and returns at $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const Showcase());
      final stage = tester.widget<ParticleImage>(find.byType(ParticleImage));
      await tester.tap(find.text(size.width < 540 ? 'Edit' : 'Open editor'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final editor = tester.widget<ParticleEditorView>(
        find.byType(ParticleEditorView),
      );
      expect(editor.initialSystems, stage.particlesData);
      editor.onChanged!([ParticlePresets.snow()]);
      await tester.tap(find.byTooltip('Back'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(ParticleEditorView), findsNothing);
      expect(
        tester.widget<ParticleImage>(find.byType(ParticleImage)).particlesData,
        hasLength(1),
      );
    });
  }
}
