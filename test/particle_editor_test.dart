import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// Keep the SDK Material API for compatibility across Flutter versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:particle_studio/particle_editor.dart';
import 'package:particle_studio/particle_studio.dart';

const _textures = [
  ParticleEditorTexture('Sheet', 'sheet.png', columns: 2, rows: 2),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final image = await createTestImage(width: 4, height: 4);
    ParticleEmitter.particlesTextures[const PdShapeCircle().shapePath] = image;
    ParticleEmitter.particlesTextures['sheet.png'] = image;
  });

  testWidgets('Scene, game, visibility and presentation stay local', (
    tester,
  ) async {
    _useLargeSurface(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: ParticleEditorView(
          initialSystems: [ParticlePresets.sparks(), ParticlePresets.snow()],
        ),
      ),
    );
    await tester.pump();
    ParticleImage preview() =>
        tester.widget<ParticleImage>(find.byType(ParticleImage));
    await tester.tap(find.text('Game'));
    await tester.pump();
    expect(preview().showShape, false);
    await tester.tap(find.byTooltip('Visibility').last);
    await tester.pump();
    expect(preview().particlesData, hasLength(1));
    await tester.tap(find.byTooltip('Presentation (F9)'));
    await tester.pump();
    expect(find.text('INSPECTOR'), findsNothing);
    expect(preview().showShape, false);
    await tester.tap(find.byTooltip('Next effect'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(preview().particlesData, hasLength(1));
    await tester.tap(find.byTooltip('Exit presentation'));
    await tester.pump();
    expect(find.text('INSPECTOR'), findsOneWidget);
    await _dispose(tester);
  });

  testWidgets('Long tracks and restored sessions retain separate systems', (
    tester,
  ) async {
    _useLargeSurface(tester);
    await tester.pumpWidget(
      const MaterialApp(
        restorationScopeId: 'app',
        home: ParticleEditorView(
          sessionId: 'draft',
          initialSystems: [
            ParticleData(
              settings: PdSettings(
                time: PdsTime(duration: Duration(seconds: 25)),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(
      tester.widget<Slider>(find.byKey(const ValueKey('preview.seek'))).max,
      greaterThanOrEqualTo(25),
    );
    await tester.tap(find.byKey(const ValueKey('system.add')));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.restartAndRestore();
    await tester.pump();
    expect(find.byKey(const ValueKey('system.1')), findsOneWidget);
    await _dispose(tester);
  });

  testWidgets('Search reveals noise remapping and project JSON', (
    tester,
  ) async {
    _useLargeSurface(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: ParticleEditorView(
          initialSystems: [
            ParticleData(movement: PdMovement(noise: PdMovementNoise())),
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextField, 'Find property'),
      'remap',
    );
    await tester.pump();
    expect(find.text('Motion'), findsOneWidget);
    expect(find.text('Main'), findsNothing);
    await tester.tap(find.byTooltip('Project JSON'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Copy JSON'), findsOneWidget);
    await tester.tap(find.text('Load project'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Copy JSON'), findsNothing);
    await _dispose(tester);
  });
  testWidgets('editor renders and scopes shape outlines to the preview', (
    tester,
  ) async {
    _useLargeSurface(tester);
    ParticleImage.withDebug = false;

    await tester.pumpWidget(
      const MaterialApp(home: ParticleEditorView(textures: _textures)),
    );
    await tester.pump();
    expect(find.text('Particle Studio'), findsOneWidget);
    expect(ParticleImage.withDebug, isFalse);
    expect(
      tester.widget<ParticleImage>(find.byType(ParticleImage)).showShape,
      isTrue,
    );

    await _dispose(tester);
    expect(ParticleImage.withDebug, isFalse);
  });

  testWidgets('Open replaces the systems with the chosen preset', (
    tester,
  ) async {
    _useLargeSurface(tester);
    List<ParticleData>? reported;
    await tester.pumpWidget(
      MaterialApp(
        home: ParticleEditorView(
          textures: _textures,
          onChanged: (systems) => reported = systems,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Open'));
    await _settle(tester);
    await tester.tap(find.text('Sparkle'));
    await _settle(tester);

    expect(reported, hasLength(1));
    expect(reported!.single.toDart(), ParticlePresets.sparkle().toDart());
    await _dispose(tester);
  });

  testWidgets('a field edit reports the change; Undo and Redo step it', (
    tester,
  ) async {
    _useLargeSurface(tester);
    final start = ParticlePresets.fountain();
    final reports = <List<ParticleData>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ParticleEditorView(
          textures: _textures,
          initialSystems: [start],
          onChanged: reports.add,
        ),
      ),
    );
    await tester.pump();
    final before = start.toDart();

    await tester.tap(find.byKey(const ValueKey('principal.loop')));
    await tester.pump();
    expect(reports, hasLength(1));
    expect(reports.last.single.settings.time.loop, isFalse);
    final after = reports.last.single.toDart();
    expect(after, isNot(before));

    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(reports.last.single.toDart(), before);

    await tester.tap(find.byTooltip('Redo'));
    await tester.pump();
    expect(reports.last.single.toDart(), after);
    await _dispose(tester);
  });

  testWidgets('Add creates a second system and Remove goes back to one', (
    tester,
  ) async {
    _useLargeSurface(tester);
    final reports = <List<ParticleData>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ParticleEditorView(
          textures: _textures,
          initialSystems: [ParticlePresets.sparks()],
          onChanged: reports.add,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('system.add')));
    await tester.pump();
    expect(reports.last, hasLength(2));
    expect(reports.last.last.emission.ratePerSecond, 20);
    expect(find.byKey(const ValueKey('system.1')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('system.remove')));
    await tester.pump();
    expect(reports.last, hasLength(1));
    expect(find.byKey(const ValueKey('system.1')), findsNothing);
    await _dispose(tester);
  });

  testWidgets('a birth sub-emitter is created, entered, and left by the '
      'breadcrumb', (tester) async {
    _useLargeSurface(tester);
    final reports = <List<ParticleData>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ParticleEditorView(
          textures: _textures,
          initialSystems: [ParticlePresets.sparks()],
          onChanged: reports.add,
        ),
      ),
    );
    await tester.pump();

    await _reveal(tester, find.text('Sub-emitters'));
    await tester.tap(find.text('Sub-emitters'));
    await _settle(tester);
    await _reveal(tester, find.byKey(const ValueKey('sub.birth.create')));
    await tester.tap(find.byKey(const ValueKey('sub.birth.create')));
    await tester.pump();

    expect(reports.last.single.subEmitters.birth, isNotNull);
    final crumb = find.byKey(const ValueKey('crumb-1'));
    expect(crumb, findsOneWidget);
    expect(
      find.descendant(of: crumb, matching: find.text('Birth')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('crumb-0')));
    await tester.pump();
    expect(find.byKey(const ValueKey('crumb-1')), findsNothing);
    await _dispose(tester);
  });

  testWidgets('turning colorOverLifetime off clears it', (tester) async {
    _useLargeSurface(tester);
    final reports = <List<ParticleData>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ParticleEditorView(
          textures: _textures,
          initialSystems: [ParticlePresets.fountain()],
          onChanged: reports.add,
        ),
      ),
    );
    await tester.pump();
    expect(reports, isEmpty);
    expect(ParticlePresets.fountain().settings.colorOverLifetime, isNotNull);

    await _reveal(tester, find.text('Over lifetime'));
    await tester.tap(find.text('Over lifetime'));
    await _settle(tester);
    await _reveal(tester, find.byKey(const ValueKey('overLife.colorOn')));
    await tester.tap(find.byKey(const ValueKey('overLife.colorOn')));
    await tester.pump();

    expect(reports.last.single.settings.colorOverLifetime, isNull);
    await _dispose(tester);
  });

  testWidgets('Copy Dart code puts the export on the clipboard', (
    tester,
  ) async {
    _useLargeSurface(tester);
    String? copied;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    final sparks = ParticlePresets.sparks();
    await tester.pumpWidget(
      MaterialApp(
        home: ParticleEditorView(textures: _textures, initialSystems: [sparks]),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Copy Dart code'));
    await tester.pump();
    expect(copied, sparks.toDart());

    // Two systems: a list, each one indented by two spaces.
    await tester.tap(find.byKey(const ValueKey('system.duplicate')));
    await tester.pump();
    await tester.tap(find.byTooltip('Copy Dart code'));
    await tester.pump();
    final code = sparks.toDart();
    expect(copied, '[\n${_indent(code)},\n${_indent(code)},\n]');
    await _dispose(tester);
  });

  testWidgets('play, pause, restart and the time slider work; the initial '
      'systems are shown as given', (tester) async {
    _useLargeSurface(tester);
    final reports = <List<ParticleData>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ParticleEditorView(
          textures: _textures,
          initialSystems: [ParticlePresets.glowLoop()],
          onChanged: reports.add,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('system.0')), findsOneWidget);
    expect(find.byKey(const ValueKey('system.1')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('preview.playPause')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byTooltip('Resume'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('preview.playPause')));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byKey(const ValueKey('preview.restart')));
    await tester.pump();

    await tester.drag(
      find.byKey(const ValueKey('preview.seek')),
      const Offset(80, 0),
    );
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);
    expect(reports, isEmpty);
    await _dispose(tester);
  });

  test('rebuildSettings clears one nullable field and keeps the others', () {
    final settings = ParticlePresets.fountain().settings;
    final cleared = rebuildSettings(settings, colorOverLifetime: null);
    expect(cleared.colorOverLifetime, isNull);
    expect(cleared.startSpeed.toDart(), settings.startSpeed.toDart());
    expect(cleared.shape.toDart(), settings.shape.toDart());
  });

  test('rebuildMovement clears optional forces', () {
    final movement = ParticlePresets.snow().movement;
    expect(movement.gravity, isNotNull);
    expect(movement.noise, isNotNull);
    final cleared = rebuildMovement(movement, gravity: null, noise: null);
    expect(cleared.gravity, isNull);
    expect(cleared.noise, isNull);
    expect(cleared.drag, isNull);
  });
}

void _useLargeSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Lets the expansion and menu animations finish. Pumped by hand: the
/// preview's ticker keeps frames coming, so pumpAndSettle never ends. The
/// first frame only starts an animation, so a second one moves it.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Scrolls the editor panel until [finder] is on screen. The list's own
/// scrollable comes first: the text fields inside it have scrollables too.
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .descendant(
          of: find.byKey(const ValueKey('editorPanelList')),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pump();
}

/// Takes the editor down and lets its pending timers finish.
Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

String _indent(String code) =>
    code.split('\n').map((line) => '  $line').join('\n');
