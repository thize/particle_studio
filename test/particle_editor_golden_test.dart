// The goldens are generated with Flutter 3.50.1 (fvm) on the golden platform:
// macOS unless GOLDEN_PLATFORM says otherwise (`macos`, `windows`, `linux`).
// Text and antialiasing differ slightly on other platforms, so the files are
// compared only there ([_goldenSkip]); `flutter test --exclude-tags golden`
// skips them anywhere.
@Tags(['golden'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
// Keep the SDK Material API for compatibility across Flutter versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:particle_studio/particle_editor.dart';
import 'package:particle_studio/particle_studio.dart';

const _textures = [
  ParticleEditorTexture('Sheet', 'sheet.png', columns: 2, rows: 2),
];

/// A 32x32 white circle, drawn so the sprites are visible in the goldens.
Future<ui.Image> _circle() {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawCircle(
    const Offset(16, 16),
    16,
    Paint()..color = const Color(0xFFFFFFFF),
  );
  return recorder.endRecording().toImage(32, 32);
}

/// Reason to skip a golden comparison here, or `null` to compare.
final Object? _goldenSkip =
    Platform.operatingSystem ==
        (Platform.environment['GOLDEN_PLATFORM']?.toLowerCase() ?? 'macos')
    ? null
    : 'goldens are generated on the golden platform (fvm Flutter 3.50.1)';

// Keep exact comparisons on both local and hosted macOS renderers.
const _folder = bool.fromEnvironment('HOSTED_MACOS_GOLDENS')
    ? 'goldens/macos-runner'
    : 'goldens';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final image = await _circle();
    ParticleEmitter.particlesTextures[const PdShapeCircle().shapePath] = image;
    ParticleEmitter.particlesTextures['sheet.png'] = image;
  });

  testWidgets('editor golden: wide layout, Motion and Rendering open', (
    tester,
  ) async {
    _useSurface(tester, const Size(1400, 1000));
    final boundary = GlobalKey();
    await tester.pumpWidget(
      _app(
        boundary,
        ParticleEditorView(
          showMonitor: false,
          textures: _textures,
          initialSystems: [_seeded(ParticlePresets.sparks())],
        ),
      ),
    );
    await _frames(tester);
    // Frozen before the sections open: their animations take longer than the
    // burst's lifetime, so an unpaused preview would be empty by then.
    await _freeze(tester);

    await _reveal(tester, find.text('Motion'));
    await tester.tap(find.text('Motion'));
    await _settle(tester);
    await _reveal(tester, find.text('Rendering'));
    await tester.tap(find.text('Rendering'));
    await _settle(tester);

    await expectLater(
      find.byKey(boundary),
      matchesGoldenFile('$_folder/editor_wide.png'),
    );
    await _dispose(tester);
  }, skip: _goldenSkip != null);

  testWidgets('editor golden: narrow layout, preview above the panel', (
    tester,
  ) async {
    _useSurface(tester, const Size(400, 860));
    final boundary = GlobalKey();
    await tester.pumpWidget(
      _app(
        boundary,
        ParticleEditorView(
          showMonitor: false,
          textures: _textures,
          initialSystems: [_seeded(ParticlePresets.sparks())],
        ),
      ),
    );
    await _frames(tester);

    await _freeze(tester);
    await expectLater(
      find.byKey(boundary),
      matchesGoldenFile('$_folder/editor_narrow.png'),
    );
    await _dispose(tester);
  }, skip: _goldenSkip != null);
}

/// The same effect with a fixed seed, so the render is the same on every run.
ParticleData _seeded(ParticleData data) =>
    data.copyWith(settings: data.settings.copyWith(randomSeed: 1));

Widget _app(GlobalKey boundary, Widget home) => RepaintBoundary(
  key: boundary,
  child: ColoredBox(
    color: Color(0xFF000000),
    child: MaterialApp(home: home),
  ),
);

void _useSurface(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// A few fixed frames, so the one-shot burst is in flight when captured.
Future<void> _frames(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

/// Pauses the preview so the captured frame does not move on. Tapping the
/// play/pause button is the only way the test pauses, like a user would.
Future<void> _freeze(WidgetTester tester) async {
  final pauseButton = find.byKey(const ValueKey('preview.playPause'));
  if (find.byTooltip('Pause').evaluate().isNotEmpty) {
    await tester.tap(pauseButton);
  }
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  expect(find.byTooltip('Resume'), findsOneWidget);
}

/// Lets the expansion animation finish. Pumped by hand: the preview's ticker
/// never lets pumpAndSettle end.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Scrolls the editor panel until [finder] is on screen.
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
