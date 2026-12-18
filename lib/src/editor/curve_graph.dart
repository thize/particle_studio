part of '../../particle_editor.dart';

/// Smallest time gap kept between neighbouring keys.
const _keyGap = 0.001;

/// Pointer distance (px) within which a tap or press picks a key.
const _keyHitRadius = 16.0;

/// Catmull-Rom slope at key [i] (value per unit of time) from its
/// neighbours. The first and last keys use their one-sided slope.
double _catmullSlope(List<PHermiteKey> keys, int i) {
  final prev = keys[i > 0 ? i - 1 : i];
  final next = keys[i < keys.length - 1 ? i + 1 : i];
  final dt = next.time - prev.time;
  return dt > 0 ? (next.value - prev.value) / dt : 0.0;
}

/// [PNum.hermite] keys sampled from [value] at 9 evenly spaced times (r =
/// 0.5), with Catmull-Rom tangents.
List<PHermiteKey> _sampledKeys(PNum value) {
  final flat = [
    for (var i = 0; i < 9; i++) PHermiteKey(i / 8, value.eval(i / 8, 0.5)),
  ];
  return [
    for (var i = 0; i < flat.length; i++)
      PHermiteKey(
        flat[i].time,
        flat[i].value,
        inTangent: _catmullSlope(flat, i),
        outTangent: _catmullSlope(flat, i),
      ),
  ];
}

/// Maps normalized time (0..1) and values ([min]..[max]) to pixels of a
/// graph of [size], with a margin around it for the key dots.
class _Plot {
  _Plot(this.size, this.min, this.max);

  final Size size;
  final double min;
  final double max;

  static const _margin = 8.0;

  double get _width => size.width - 2 * _margin;
  double get _height => size.height - 2 * _margin;

  Offset point(double time, double value) => Offset(
    _margin + time * _width,
    _margin + (1 - (value - min) / (max - min)) * _height,
  );

  double timeAt(double x) => (x - _margin) / _width;

  double valueAt(double y) => min + (1 - (y - _margin) / _height) * (max - min);
}

/// Edits a Hermite curve over the lifetime: drag a key to move it, tap empty
/// space to add one, tap a key to select it and long-press a key to remove
/// it (two keys always stay). The selected key's values are edited below.
class CurveGraph extends StatefulWidget {
  /// Creates an interactive Hermite curve editor.
  const CurveGraph({
    super.key,
    required this.keys,
    required this.onChanged,
    required this.min,
    required this.max,
    this.height = 120,
  });

  /// Keyframes in ascending time order.
  final List<PHermiteKey> keys;

  /// Receives the new value after a user edit.
  final ValueChanged<List<PHermiteKey>> onChanged;

  /// The value range shown on the vertical axis.
  final double min;

  /// Upper bound of the range.
  final double max;

  /// Graph height in logical pixels.
  final double height;

  @override
  State<CurveGraph> createState() => _CurveGraphState();
}

class _CurveGraphState extends State<CurveGraph> {
  late List<PHermiteKey> _keys = List.of(widget.keys);
  int? _selected;
  int? _dragging;
  int _handle = 0;
  bool _large = false;
  double _zoom = 1, _shift = 0;
  static List<PHermiteKey>? _clipboard;
  void _replace(List<PHermiteKey> keys) {
    setState(() {
      _keys = List.of(keys);
      _selected = null;
    });
    _notify();
  }

  void _linear() {
    double slope(int i, int j) => i < 0 || j >= _keys.length
        ? 0
        : (_keys[j].value - _keys[i].value) /
              math.max(_keyGap, _keys[j].time - _keys[i].time);
    _replace([
      for (final (i, k) in _keys.indexed)
        PHermiteKey(
          k.time,
          k.value,
          inTangent: slope(i - 1, i),
          outTangent: slope(i, i + 1),
        ),
    ]);
  }

  void _step() {
    _replace([
      for (final (i, k) in _keys.indexed) ...[
        if (i > 0 && k.time - _keys[i - 1].time > 2 * _keyGap)
          PHermiteKey(k.time - _keyGap, _keys[i - 1].value),
        PHermiteKey(k.time, k.value),
      ],
    ]);
  }

  @override
  void didUpdateWidget(CurveGraph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.keys, widget.keys)) {
      _keys = List.of(widget.keys);
      final selected = _selected;
      if (selected != null && selected >= _keys.length) _selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = _large ? 280.0 : widget.height;
    final center = (widget.min + widget.max) / 2 + _shift;
    final span = (widget.max - widget.min) / 2 / _zoom;
    final selected = _selected;
    final tangentRange = 10 * (widget.max - widget.min);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_large)
          Row(
            children: [
              IconButton(
                tooltip: 'Zoom in',
                onPressed: () => setState(() => _zoom = math.min(8, _zoom * 2)),
                icon: const Icon(Icons.add),
              ),
              IconButton(
                tooltip: 'Zoom out',
                onPressed: () =>
                    setState(() => _zoom = math.max(.25, _zoom / 2)),
                icon: const Icon(Icons.remove),
              ),
              IconButton(
                tooltip: 'Pan up',
                onPressed: () => setState(() => _shift += span / 3),
                icon: const Icon(Icons.arrow_upward),
              ),
              IconButton(
                tooltip: 'Pan down',
                onPressed: () => setState(() => _shift -= span / 3),
                icon: const Icon(Icons.arrow_downward),
              ),
              IconButton(
                tooltip: 'Reset view',
                onPressed: () => setState(() {
                  _shift = 0;
                  _zoom = 1;
                }),
                icon: const Icon(Icons.center_focus_strong),
              ),
            ],
          ),
        SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, height);
              final plot = _Plot(size, center - span, center + span);
              return GestureDetector(
                dragStartBehavior: DragStartBehavior.down,
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => _tap(d.localPosition, plot),
                onLongPressStart: (d) => _longPress(d.localPosition, plot),
                onPanStart: (d) => _panStart(d.localPosition, plot),
                onPanUpdate: (d) => _panUpdate(d.localPosition, plot),
                onPanEnd: (_) {
                  _dragging = null;
                },
                child: CustomPaint(
                  size: size,
                  painter: _CurvePainter(
                    keys: _keys,
                    min: center - span,
                    max: center + span,
                    selected: selected,
                  ),
                ),
              );
            },
          ),
        ),
        if (selected != null) ...[
          NumberField(
            key: ValueKey('time$selected'),
            label: 'Time',
            value: _keys[selected].time,
            min: 0,
            max: 1,
            onChanged: (v) => _setKey(selected, time: v),
          ),
          NumberField(
            key: ValueKey('value$selected'),
            label: 'Value',
            value: _keys[selected].value,
            min: widget.min,
            max: widget.max,
            onChanged: (v) => _setKey(selected, value: v),
          ),
          NumberField(
            key: ValueKey('in$selected'),
            label: 'In tangent',
            value: _keys[selected].inTangent,
            min: -tangentRange,
            max: tangentRange,
            onChanged: (v) => _setKey(selected, inTangent: v),
          ),
          NumberField(
            key: ValueKey('out$selected'),
            label: 'Out tangent',
            value: _keys[selected].outTangent,
            min: -tangentRange,
            max: tangentRange,
            onChanged: (v) => _setKey(selected, outTangent: v),
          ),
        ] else
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Tap to select or add a point. Drag to move it. '
              'Press and hold to remove it.',
              style: TextStyle(fontSize: 11),
            ),
          ),
        Wrap(
          children: [
            IconButton(
              tooltip: 'Expand graph',
              onPressed: () => setState(() => _large = !_large),
              icon: const Icon(Icons.open_in_full),
            ),
            PopupMenuButton<String>(
              tooltip: 'Curve tools',
              onSelected: (v) {
                switch (v) {
                  case 'Linear':
                    _linear();
                  case 'Steps':
                    _step();
                  case 'Copy curve':
                    _clipboard = List.of(_keys);
                  case 'Paste curve':
                    if (_clipboard != null) _replace(_clipboard!);
                  default:
                    _replace(
                      _sampledKeys(
                        PNum.tween(
                          widget.min,
                          widget.max,
                          curve: _tweenCurves[v]!,
                        ),
                      ),
                    );
                }
              },
              itemBuilder: (_) => [
                for (final v in [
                  'Linear',
                  'Steps',
                  'Copy curve',
                  'Paste curve',
                  ..._tweenCurves.keys,
                ])
                  PopupMenuItem(
                    value: v,
                    enabled: v != 'Paste curve' || _clipboard != null,
                    child: Text(v),
                  ),
              ],
            ),
            TextButton(onPressed: _smooth, child: const Text('Smooth')),
            TextButton(
              onPressed: selected == null ? null : () => _flatten(selected),
              child: const Text('Flat'),
            ),
          ],
        ),
      ],
    );
  }

  void _notify() => widget.onChanged(List.of(_keys));

  /// Index of the key nearest to [at] within the hit radius.
  int? _nearest(Offset at, _Plot plot) {
    int? best;
    var bestDistance = _keyHitRadius;
    for (var i = 0; i < _keys.length; i++) {
      final key = _keys[i];
      final distance = (plot.point(key.time, key.value) - at).distance;
      if (distance <= bestDistance) {
        best = i;
        bestDistance = distance;
      }
    }
    return best;
  }

  void _tap(Offset at, _Plot plot) {
    final hit = _nearest(at, plot);
    if (hit != null) {
      setState(() => _selected = hit);
      return;
    }
    _addKey(plot.timeAt(at.dx), plot.valueAt(at.dy));
  }

  void _addKey(double time, double value) {
    final t = time.clamp(0.0, 1.0).toDouble();
    final v = value.clamp(widget.min, widget.max).toDouble();
    var index = _keys.indexWhere((key) => key.time > t);
    if (index < 0) index = _keys.length;
    setState(() {
      _keys.insert(index, PHermiteKey(t, v));
      _selected = index;
    });
    _notify();
  }

  void _longPress(Offset at, _Plot plot) {
    final hit = _nearest(at, plot);
    if (hit == null || _keys.length <= 2) return;
    setState(() {
      _keys.removeAt(hit);
      _selected = null;
    });
    _notify();
  }

  void _panStart(Offset at, _Plot plot) {
    _handle = 0;
    if (_selected != null) {
      final k = _keys[_selected!];
      for (final sign in [-1, 1]) {
        if ((at - _tangentPoint(plot, k, sign)).distance < 11) {
          _dragging = _selected;
          _handle = sign;
          return;
        }
      }
    }
    final hit = _nearest(at, plot);
    _dragging = hit;
    if (hit != null) setState(() => _selected = hit);
  }

  void _panUpdate(Offset at, _Plot plot) {
    final index = _dragging;
    if (index == null) return;
    if (_handle != 0) {
      final k = _keys[index];
      final slope =
          (plot.valueAt(at.dy) - k.value) /
          (_handle * math.max(.02, (plot.timeAt(at.dx) - k.time).abs()));
      _setKey(
        index,
        inTangent: _handle < 0 ? slope : null,
        outTangent: _handle > 0 ? slope : null,
      );
      return;
    }
    _setKey(index, time: plot.timeAt(at.dx), value: plot.valueAt(at.dy));
  }

  /// Allowed time range of key [i]: between its neighbours. A first key at 0
  /// and a last key at 1 stay where they are.
  (double, double) _timeBounds(int i) {
    final last = _keys.length - 1;
    final time = _keys[i].time;
    if (i == 0 && time == 0) return (0.0, 0.0);
    if (i == last && time == 1) return (1.0, 1.0);
    final low = i == 0 ? 0.0 : _keys[i - 1].time + _keyGap;
    final high = i == last ? 1.0 : _keys[i + 1].time - _keyGap;
    return (low, high < low ? low : high);
  }

  void _setKey(
    int i, {
    double? time,
    double? value,
    double? inTangent,
    double? outTangent,
  }) {
    final old = _keys[i];
    final bounds = _timeBounds(i);
    final t = (time ?? old.time).clamp(bounds.$1, bounds.$2).toDouble();
    final v = (value ?? old.value).clamp(widget.min, widget.max).toDouble();
    setState(() {
      _keys[i] = PHermiteKey(
        t,
        v,
        inTangent: inTangent ?? old.inTangent,
        outTangent: outTangent ?? old.outTangent,
      );
    });
    _notify();
  }

  /// Every key gets its Catmull-Rom slope on both sides.
  void _smooth() {
    final slopes = [
      for (var i = 0; i < _keys.length; i++) _catmullSlope(_keys, i),
    ];
    setState(() {
      for (var i = 0; i < _keys.length; i++) {
        final key = _keys[i];
        _keys[i] = PHermiteKey(
          key.time,
          key.value,
          inTangent: slopes[i],
          outTangent: slopes[i],
        );
      }
    });
    _notify();
  }

  void _flatten(int i) {
    final key = _keys[i];
    setState(() {
      _keys[i] = PHermiteKey(key.time, key.value);
    });
    _notify();
  }
}

Offset _tangentPoint(_Plot plot, PHermiteKey k, int sign) {
  final v = sign < 0 ? k.inTangent : k.outTangent;
  final p = plot.point(k.time, k.value);
  final delta = plot.point(k.time + sign * .15, k.value + v * sign * .15) - p;
  return p + delta * (38 / math.max(1, delta.distance));
}

class _CurvePainter extends CustomPainter {
  const _CurvePainter({
    required this.keys,
    required this.min,
    required this.max,
    required this.selected,
  });

  final List<PHermiteKey> keys;
  final double min;
  final double max;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = _Plot(size, min, max);
    final frame = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(6),
    );
    canvas.save();
    canvas.clipRRect(frame);
    canvas.drawRRect(frame, Paint()..color = const Color(0x1A808080));

    final grid = Paint()
      ..color = const Color(0x33808080)
      ..strokeWidth = 1;
    for (final time in const [0.0, 0.5, 1.0]) {
      canvas.drawLine(plot.point(time, min), plot.point(time, max), grid);
    }
    for (final value in [min, (min + max) / 2, max]) {
      canvas.drawLine(plot.point(0, value), plot.point(1, value), grid);
    }

    final curve = PNum.hermite(keys, multiplier: 1);
    const steps = 96;
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final time = i / steps;
      final at = plot.point(time, curve.eval(time, 0));
      if (i == 0) {
        path.moveTo(at.dx, at.dy);
      } else {
        path.lineTo(at.dx, at.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFFDD561)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    for (var i = 0; i < keys.length; i++) {
      final key = keys[i];
      final isSelected = i == selected;
      canvas.drawCircle(
        plot.point(key.time, key.value),
        isSelected ? 5.5 : 4,
        Paint()..color = isSelected ? Colors.blueAccent : Colors.white,
      );
    }
    if (selected != null) {
      final key = keys[selected!];
      final p = plot.point(key.time, key.value);
      for (final sign in [-1, 1]) {
        final at = _tangentPoint(plot, key, sign);
        canvas.drawLine(p, at, Paint()..color = _mint);
        canvas.drawCircle(at, 4, Paint()..color = _mint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CurvePainter oldDelegate) => true;
}
