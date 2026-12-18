// Keep the SDK Material API for compatibility across Flutter versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:particle_studio/particle_editor.dart';
import 'package:particle_studio/particle_studio.dart';

/// Lays [child] out in a 360 px wide box, like the editor's side panel.
Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: SizedBox(width: 360, child: child),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('NumberField: slider drag and typed value call onChanged', (
    tester,
  ) async {
    final values = <double>[];
    await _pump(
      tester,
      NumberField(
        label: 'Teste',
        value: 50,
        min: 0,
        max: 100,
        onChanged: values.add,
      ),
    );

    await tester.drag(find.byType(Slider), const Offset(300, 0));
    await tester.pump();
    expect(values, isNotEmpty);
    expect(values.last, 100);

    await tester.enterText(find.byType(TextField), '150');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(values.last, 150);
  });

  testWidgets('PNumField: constant to random range keeps the value', (
    tester,
  ) async {
    PNum? captured;
    await _pump(
      tester,
      PNumField(
        label: 'Size',
        value: PNum.constant(5),
        onChanged: (v) => captured = v,
      ),
    );

    await tester.tap(find.text('Constant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Random').last);
    await tester.pumpAndSettle();

    final range = captured as PNumRange;
    expect(range.min, 5);
    expect(range.max, 5);
  });

  testWidgets('PNumField: constant to curve gives a hermite curve', (
    tester,
  ) async {
    PNum? captured;
    await _pump(
      tester,
      PNumField(
        label: 'Size',
        value: PNum.constant(5),
        onChanged: (v) => captured = v,
      ),
    );

    await tester.tap(find.text('Constant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Curve').last);
    await tester.pumpAndSettle();

    expect(captured, isA<PNumHermite>());
  });

  testWidgets('PNumField: keys value converts to a 9-key curve', (
    tester,
  ) async {
    PNum? captured;
    await _pump(
      tester,
      PNumField(
        label: 'Size',
        value: PNum.keys(const [PKey(0, 0), PKey(1, 1)]),
        onChanged: (v) => captured = v,
      ),
    );

    expect(find.text('Convert to curve'), findsOneWidget);
    await tester.tap(find.text('Convert to curve'));
    await tester.pump();

    final curve = captured as PNumHermite;
    expect(curve.keys, hasLength(9));
  });

  testWidgets('CurveGraph: tapping empty space adds a key', (tester) async {
    List<PHermiteKey>? captured;
    await _pump(
      tester,
      CurveGraph(
        keys: const [PHermiteKey(0, 0), PHermiteKey(1, 1)],
        min: 0,
        max: 1,
        onChanged: (keys) => captured = keys,
      ),
    );

    final plot = find
        .descendant(
          of: find.byType(CurveGraph),
          matching: find.byType(CustomPaint),
        )
        .first;
    await tester.tapAt(tester.getCenter(plot));
    await tester.pump();

    expect(captured, hasLength(3));
  });

  testWidgets('CurveGraph: Suavizar gives the middle key a Catmull-Rom slope', (
    tester,
  ) async {
    List<PHermiteKey>? captured;
    await _pump(
      tester,
      CurveGraph(
        keys: const [
          PHermiteKey(0, 0),
          PHermiteKey(0.5, 0.5),
          PHermiteKey(1, 1),
        ],
        min: 0,
        max: 1,
        onChanged: (keys) => captured = keys,
      ),
    );

    await tester.tap(find.text('Smooth'));
    await tester.pump();

    expect(captured, isNotNull);
    expect(captured![1].inTangent, closeTo(1, 1e-9));
    expect(captured![1].outTangent, closeTo(1, 1e-9));
  });

  testWidgets('PColorField: solid to gradient, then add a sorted color', (
    tester,
  ) async {
    var current = PColor.solid(Colors.red);
    await _pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) => PColorField(
          label: 'Color',
          value: current,
          onChanged: (v) => setState(() => current = v),
        ),
      ),
    );

    await tester.tap(find.text('Solid'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gradient').last);
    await tester.pumpAndSettle();

    final gradient = current as PColorGradient;
    expect(gradient.colors, hasLength(2));

    await tester.tap(find.text('Add color'));
    await tester.pump();

    final added = current as PColorGradient;
    expect(added.colors, hasLength(3));
    final stops = added.stops!;
    expect(stops, hasLength(3));
    for (var i = 0; i < stops.length - 1; i++) {
      expect(stops[i], lessThanOrEqualTo(stops[i + 1]));
    }
  });

  testWidgets('ColorPickerDialog: typed hex and OK return that color', (
    tester,
  ) async {
    Color? result;
    await _pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result = await showDialog<Color>(
              context: context,
              builder: (_) =>
                  const ColorPickerDialog(initial: Color(0xFFFFFFFF)),
            );
          },
          child: const Text('Open'),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'FF00FF00');
    await tester.pump();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(result, const Color(0xFF00FF00));
  });
}
