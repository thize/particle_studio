part of '../../particle_editor.dart';

/// Curves offered by the tween mode of [PNumField].
const _tweenCurves = <String, Curve>{
  'linear': Curves.linear,
  'easeIn': Curves.easeIn,
  'easeOut': Curves.easeOut,
  'easeInOut': Curves.easeInOut,
  'easeInCubic': Curves.easeInCubic,
  'easeOutCubic': Curves.easeOutCubic,
  'easeInOutCubic': Curves.easeInOutCubic,
  'easeOutBack': Curves.easeOutBack,
  'elasticOut': Curves.elasticOut,
  'bounceOut': Curves.bounceOut,
  'fastOutSlowIn': Curves.fastOutSlowIn,
  'decelerate': Curves.decelerate,
  'easeInQuad': Ease.easeInQuad,
  'easeInOutQuad': Ease.easeInOut,
  'easeOutQuad': Ease.easeOut,
  'smootherStep': Ease.smootherStep,
};

enum _NumMode { constant, range, tween, curve, between, other }

String _numModeLabel(_NumMode mode) => switch (mode) {
  _NumMode.constant => 'Constant',
  _NumMode.range => 'Random',
  _NumMode.tween => 'Tween',
  _NumMode.curve => 'Curve',
  _NumMode.between => 'Between curves',
  _NumMode.other => 'Other',
};

_NumMode _numModeOf(PNum value) {
  if (value is PNumConstant) return _NumMode.constant;
  if (value is PNumRange) return _NumMode.range;
  if (value is PNumTween) return _NumMode.tween;
  if (value is PNumHermite) return _NumMode.curve;
  if (value is PNumBetween &&
      value.a is PNumHermite &&
      value.b is PNumHermite) {
    return _NumMode.between;
  }
  return _NumMode.other;
}

/// A flat two-key curve at [value].
PNumHermite _flatCurve(double value) =>
    PNumHermite([PHermiteKey(0, value), PHermiteKey(1, value)]);

/// [value] in [mode]: the value at t = 0 (r = 0.5) carries over.
PNum _numInMode(PNum value, _NumMode mode) {
  final v = value.eval(0, 0.5);
  return switch (mode) {
    _NumMode.constant => PNum.constant(v),
    _NumMode.range => PNum.range(v, v),
    _NumMode.tween => PNum.tween(v, v),
    _NumMode.curve => _flatCurve(v),
    _NumMode.between => PNum.between(_flatCurve(v), _flatCurve(v)),
    _NumMode.other => value,
  };
}

/// Keys of [curve] with its multiplier baked into the values and tangents.
List<PHermiteKey> _bakedKeys(PNumHermite curve) {
  final m = curve.multiplier;
  if (m == 1) return curve.keys;
  return [
    for (final k in curve.keys)
      PHermiteKey(
        k.time,
        k.value * m,
        inTangent: k.inTangent * m,
        outTangent: k.outTangent * m,
      ),
  ];
}

/// A number that is constant, random, a tween, a curve or two curves, with
/// the mode picked in a dropdown.
class PNumField extends StatelessWidget {
  /// Creates an editor for numeric particle properties.
  const PNumField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.unit,
  });

  /// Caption displayed beside the control.
  final String label;

  /// Current value displayed by the control.
  final PNum value;

  /// Receives the new value after a user edit.
  final ValueChanged<PNum> onChanged;

  /// Lower bound of the range.
  final double min;

  /// Upper bound of the range.
  final double max;

  /// Suffix displayed with the numeric value.
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final mode = _numModeOf(value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: _fieldTextStyle.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            SizedBox(
              width: 150,
              child: DropdownButton<_NumMode>(
                value: mode,
                isDense: true,
                isExpanded: true,
                style: _dropdownTextStyle(context),
                items: [
                  for (final item in _NumMode.values)
                    if (item != _NumMode.other || mode == _NumMode.other)
                      DropdownMenuItem<_NumMode>(
                        value: item,
                        child: Text(
                          _numModeLabel(item),
                          style: _dropdownTextStyle(context),
                        ),
                      ),
                ],
                onChanged: (picked) {
                  if (picked == null || picked == mode) return;
                  onChanged(_numInMode(value, picked));
                },
              ),
            ),
          ],
        ),
        _body(context),
      ],
    );
  }

  Widget _body(BuildContext context) {
    final v = value;
    if (v is PNumConstant) {
      return NumberField(
        label: 'value',
        value: v.value,
        min: min,
        max: max,
        unit: unit,
        onChanged: (x) => onChanged(PNum.constant(x)),
      );
    }
    if (v is PNumRange) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 32,
            child: RangeSlider(
              values: RangeValues(
                v.min.clamp(min, max).toDouble(),
                v.max.clamp(min, max).toDouble(),
              ),
              min: min,
              max: max,
              onChanged: (rv) => onChanged(PNum.range(rv.start, rv.end)),
            ),
          ),
          NumberField(
            label: 'min',
            value: v.min,
            min: min,
            max: max,
            unit: unit,
            onChanged: (x) => onChanged(PNum.range(x, v.max)),
          ),
          NumberField(
            label: 'max',
            value: v.max,
            min: min,
            max: max,
            unit: unit,
            onChanged: (x) => onChanged(PNum.range(v.min, x)),
          ),
        ],
      );
    }
    if (v is PNumTween) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NumberField(
            label: 'from',
            value: v.from,
            min: min,
            max: max,
            unit: unit,
            onChanged: (x) => onChanged(PNum.tween(x, v.to, curve: v.curve)),
          ),
          NumberField(
            label: 'to',
            value: v.to,
            min: min,
            max: max,
            unit: unit,
            onChanged: (x) => onChanged(PNum.tween(v.from, x, curve: v.curve)),
          ),
          _curveRow(context, v.curve, (curve) {
            onChanged(PNum.tween(v.from, v.to, curve: curve));
          }),
        ],
      );
    }
    if (v is PNumHermite) {
      return CurveGraph(
        keys: _bakedKeys(v),
        min: min,
        max: max,
        onChanged: (keys) => onChanged(PNum.hermite(keys, multiplier: 1)),
      );
    }
    if (v is PNumBetween) {
      final a = v.a;
      final b = v.b;
      if (a is PNumHermite && b is PNumHermite) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('min', style: _fieldTextStyle),
            CurveGraph(
              keys: _bakedKeys(a),
              min: min,
              max: max,
              onChanged: (keys) => onChanged(
                PNum.between(
                  PNum.hermite(keys, multiplier: 1),
                  PNum.hermite(_bakedKeys(b), multiplier: 1),
                ),
              ),
            ),
            Text('max', style: _fieldTextStyle),
            CurveGraph(
              keys: _bakedKeys(b),
              min: min,
              max: max,
              onChanged: (keys) => onChanged(
                PNum.between(
                  PNum.hermite(_bakedKeys(a), multiplier: 1),
                  PNum.hermite(keys, multiplier: 1),
                ),
              ),
            ),
          ],
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value.toDart(),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10),
        ),
        TextButton(
          onPressed: () => onChanged(PNum.hermite(_sampledKeys(value))),
          child: const Text('Convert to curve'),
        ),
      ],
    );
  }

  Widget _curveRow(
    BuildContext context,
    Curve current,
    ValueChanged<Curve> onPicked,
  ) {
    final name = _tweenCurves.entries
        .firstWhere(
          (entry) => entry.value == current,
          orElse: () => _tweenCurves.entries.first,
        )
        .key;
    return Row(
      children: [
        SizedBox(width: 96, child: Text('curve', style: _fieldTextStyle)),
        Expanded(
          child: DropdownButton<String>(
            value: name,
            isDense: true,
            isExpanded: true,
            style: _dropdownTextStyle(context),
            items: [
              for (final key in _tweenCurves.keys)
                DropdownMenuItem<String>(
                  value: key,
                  child: Text(key, style: _dropdownTextStyle(context)),
                ),
            ],
            onChanged: (key) {
              if (key != null) onPicked(_tweenCurves[key]!);
            },
          ),
        ),
      ],
    );
  }
}

enum _ColorMode { solid, range, gradient, randomGradient, pick, other }

String _colorModeLabel(_ColorMode mode) => switch (mode) {
  _ColorMode.solid => 'Solid',
  _ColorMode.range => 'Between two colors',
  _ColorMode.gradient => 'Gradient',
  _ColorMode.randomGradient => 'Random from gradient',
  _ColorMode.pick => 'Pick from list',
  _ColorMode.other => 'Other',
};

_ColorMode _colorModeOf(PColor value) {
  if (value is PColorSolid) return _ColorMode.solid;
  if (value is PColorRange) return _ColorMode.range;
  if (value is PColorGradient) return _ColorMode.gradient;
  if (value is PColorRandomGradient) return _ColorMode.randomGradient;
  if (value is PColorPick) return _ColorMode.pick;
  return _ColorMode.other;
}

/// The colors of [value] (at least one).
List<Color> _colorsOf(PColor value) {
  final List<Color> colors;
  if (value is PColorSolid) {
    colors = [value.color];
  } else if (value is PColorRange) {
    colors = [value.a, value.b];
  } else if (value is PColorGradient) {
    colors = value.colors;
  } else if (value is PColorRandomGradient) {
    colors = value.colors;
  } else if (value is PColorPick) {
    colors = value.colors;
  } else {
    colors = [Color(value.eval(0, 0.5))];
  }
  return colors.isEmpty ? const [Color(0xFFFFFFFF)] : colors;
}

/// The stops of [value] when it has one for each of [count] colors.
List<double>? _stopsFor(PColor value, int count) {
  final stops = switch (value) {
    PColorGradient(:final stops) => stops,
    PColorRandomGradient(:final stops) => stops,
    _ => null,
  };
  return stops != null && stops.length == count ? stops : null;
}

/// [value] in [mode], keeping its colors where the modes allow it.
PColor _colorInMode(PColor value, _ColorMode mode) {
  final colors = _colorsOf(value);
  final first = colors.first;
  final last = colors.last;
  final pair = colors.length >= 2 ? colors : [first, first];
  return switch (mode) {
    _ColorMode.solid => PColor.solid(first),
    _ColorMode.range => PColor.range(first, last),
    _ColorMode.gradient => PColor.gradient(
      pair,
      stops: _stopsFor(value, pair.length),
    ),
    _ColorMode.randomGradient => PColor.randomFromGradient(
      pair,
      stops: _stopsFor(value, pair.length),
    ),
    _ColorMode.pick => PColor.pick(colors),
    _ColorMode.other => value,
  };
}

/// Colors sorted by their stops (stable for equal stops).
(List<Color>, List<double>) _sortStops(List<Color> colors, List<double> stops) {
  final order = List.generate(colors.length, (i) => i)
    ..sort((a, b) => stops[a].compareTo(stops[b]));
  return (
    [for (final i in order) colors[i]],
    [for (final i in order) stops[i]],
  );
}

/// A color over the lifetime or a random pick, with a dropdown for the mode.
class PColorField extends StatelessWidget {
  static (List<Color>, List<double>)? _savedGradient;

  /// Creates an editor for solid colors, palettes and gradients.
  const PColorField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  /// Caption displayed beside the control.
  final String label;

  /// Current value displayed by the control.
  final PColor value;

  /// Receives the new value after a user edit.
  final ValueChanged<PColor> onChanged;

  @override
  Widget build(BuildContext context) {
    final mode = _colorModeOf(value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: _fieldTextStyle.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            SizedBox(
              width: 170,
              child: DropdownButton<_ColorMode>(
                value: mode,
                isDense: true,
                isExpanded: true,
                style: _dropdownTextStyle(context),
                items: [
                  for (final item in _ColorMode.values)
                    if (item != _ColorMode.other || mode == _ColorMode.other)
                      DropdownMenuItem<_ColorMode>(
                        value: item,
                        child: Text(
                          _colorModeLabel(item),
                          style: _dropdownTextStyle(context),
                        ),
                      ),
                ],
                onChanged: (picked) {
                  if (picked == null || picked == mode) return;
                  onChanged(_colorInMode(value, picked));
                },
              ),
            ),
          ],
        ),
        _body(),
      ],
    );
  }

  Widget _body() {
    final v = value;
    if (v is PColorSolid) {
      return ColorField(
        label: 'color',
        value: v.color,
        onChanged: (c) => onChanged(PColor.solid(c)),
      );
    }
    if (v is PColorRange) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ColorField(
            label: 'color A',
            value: v.a,
            onChanged: (c) => onChanged(PColor.range(c, v.b)),
          ),
          ColorField(
            label: 'color B',
            value: v.b,
            onChanged: (c) => onChanged(PColor.range(v.a, c)),
          ),
        ],
      );
    }
    if (v is PColorGradient) {
      return _gradientEditor(_colorsOf(v), _stopsOrEven(v), random: false);
    }
    if (v is PColorRandomGradient) {
      return _gradientEditor(_colorsOf(v), _stopsOrEven(v), random: true);
    }
    if (v is PColorPick) {
      return _pickEditor(_colorsOf(v));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value.toDart(),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10),
        ),
        TextButton(
          onPressed: () => onChanged(
            PColor.gradient([
              for (var i = 0; i < 5; i++) Color(value.eval(i / 4, 0.5)),
            ]),
          ),
          child: const Text('Convert to gradient'),
        ),
      ],
    );
  }

  /// The stops of [color], evenly spaced when it has none.
  List<double> _stopsOrEven(PColor color) {
    final count = _colorsOf(color).length;
    final stops = _stopsFor(color, count);
    if (stops != null) return stops;
    return [for (var i = 0; i < count; i++) count == 1 ? 0.0 : i / (count - 1)];
  }

  void _emitGradient(
    List<Color> colors,
    List<double> stops, {
    required bool random,
  }) {
    final sorted = _sortStops(colors, stops);
    onChanged(
      random
          ? PColor.randomFromGradient(sorted.$1, stops: sorted.$2)
          : PColor.gradient(sorted.$1, stops: sorted.$2),
    );
  }

  /// Adds a stop in the middle of the widest gap, with the color the
  /// gradient has there.
  void _addStop(
    List<Color> colors,
    List<double> stops, {
    required bool random,
  }) {
    var index = 0;
    var widest = -1.0;
    for (var i = 0; i < stops.length - 1; i++) {
      final gap = stops[i + 1] - stops[i];
      if (gap > widest) {
        widest = gap;
        index = i;
      }
    }
    final List<Color> nextColors;
    final List<double> nextStops;
    if (stops.length < 2) {
      nextColors = [...colors, colors.last];
      nextStops = [...stops, 1.0];
    } else {
      final at = (stops[index] + stops[index + 1]) / 2;
      final color = Color(PColorGradient(colors, stops: stops).eval(at, 0));
      nextColors = [...colors]..insert(index + 1, color);
      nextStops = [...stops]..insert(index + 1, at);
    }
    _emitGradient(nextColors, nextStops, random: random);
  }

  Widget _gradientEditor(
    List<Color> colors,
    List<double> stops, {
    required bool random,
  }) {
    final canRemove = colors.length > 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _GradientBar(colors: colors, stops: stops),
        Wrap(
          children: [
            IconButton(
              tooltip: 'Copy gradient',
              onPressed: () =>
                  _savedGradient = (List.of(colors), List.of(stops)),
              icon: const Icon(Icons.copy),
            ),
            IconButton(
              tooltip: 'Paste gradient',
              onPressed: () {
                final g = _savedGradient;
                if (g != null) _emitGradient(g.$1, g.$2, random: random);
              },
              icon: const Icon(Icons.content_paste),
            ),
            for (final palette in const [
              [Color(0xFFFFF3A9), Color(0xFFFF734C), Color(0x00BD284C)],
              [Color(0xFF75F8FE), Color(0xFF9966FF), Color(0x003647AA)],
              [Color(0xFFFFFFFF), Color(0xFF65F5C1), Color(0x00053535)],
            ])
              TextButton(
                onPressed: () =>
                    _emitGradient(palette, [0, .5, 1], random: random),
                child: SizedBox(
                  width: 43,
                  child: _GradientBar(colors: palette, stops: const [0, .5, 1]),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < colors.length; i++)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: ColorField(
                      label: 'Color ${i + 1}',
                      value: colors[i],
                      onChanged: (c) {
                        final next = [...colors]..[i] = c;
                        _emitGradient(next, stops, random: random);
                      },
                    ),
                  ),
                  if (canRemove)
                    IconButton(
                      tooltip: 'Remove color',
                      icon: const Icon(Icons.close, size: 16),
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        final nextColors = [...colors]..removeAt(i);
                        final nextStops = [...stops]..removeAt(i);
                        _emitGradient(nextColors, nextStops, random: random);
                      },
                    ),
                ],
              ),
              NumberField(
                label: 'Position',
                value: stops[i],
                min: 0,
                max: 1,
                onChanged: (s) {
                  final nextStops = [...stops]..[i] = s;
                  _emitGradient(colors, nextStops, random: random);
                },
              ),
              const SizedBox(height: 6),
            ],
          ),
        TextButton(
          onPressed: () => _addStop(colors, stops, random: random),
          child: const Text('Add color'),
        ),
      ],
    );
  }

  Widget _pickEditor(List<Color> colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < colors.length; i++)
          Row(
            children: [
              Expanded(
                child: ColorField(
                  label: 'Color ${i + 1}',
                  value: colors[i],
                  onChanged: (c) {
                    final next = [...colors]..[i] = c;
                    onChanged(PColor.pick(next));
                  },
                ),
              ),
              if (colors.length > 1)
                IconButton(
                  tooltip: 'Remove color',
                  icon: const Icon(Icons.close, size: 16),
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    final next = [...colors]..removeAt(i);
                    onChanged(PColor.pick(next));
                  },
                ),
            ],
          ),
        TextButton(
          onPressed: () => onChanged(PColor.pick([...colors, colors.last])),
          child: const Text('Add color'),
        ),
      ],
    );
  }
}

/// The gradient over [stops] as a full-width bar. A single color is a flat
/// bar (a gradient needs two).
class _GradientBar extends StatelessWidget {
  const _GradientBar({required this.colors, required this.stops});

  final List<Color> colors;
  final List<double> stops;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 14,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0x66000000)),
        gradient: colors.length >= 2
            ? LinearGradient(colors: colors, stops: stops)
            : null,
        color: colors.length >= 2 ? null : colors.first,
      ),
    ),
  );
}

/// Two numbers side by side: [PVec2] with an x and a y [PNumField].
class PVec2Field extends StatelessWidget {
  /// Creates an editor for both vector components.
  const PVec2Field({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
  });

  /// Caption displayed beside the control.
  final String label;

  /// Current value displayed by the control.
  final PVec2 value;

  /// Receives the new value after a user edit.
  final ValueChanged<PVec2> onChanged;

  /// Lower bound of the range.
  final double min;

  /// Upper bound of the range.
  final double max;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: _fieldTextStyle.copyWith(fontWeight: FontWeight.bold)),
      PNumField(
        label: 'x',
        value: value.x,
        min: min,
        max: max,
        onChanged: (x) => onChanged(PVec2(x, value.y)),
      ),
      PNumField(
        label: 'y',
        value: value.y,
        min: min,
        max: max,
        onChanged: (y) => onChanged(PVec2(value.x, y)),
      ),
    ],
  );
}

/// A [PSize]: one value for both sides, or a switch to set width and height
/// apart.
class PSizeField extends StatelessWidget {
  /// Creates an editor for particle dimensions.
  const PSizeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
  });

  /// Caption displayed beside the control.
  final String label;

  /// Current value displayed by the control.
  final PSize value;

  /// Receives the new value after a user edit.
  final ValueChanged<PSize> onChanged;

  /// Lower bound of the range.
  final double min;

  /// Upper bound of the range.
  final double max;

  @override
  Widget build(BuildContext context) {
    final separate = !value.isUniform;
    final width = value.width ?? PNum.constant(value.squareSize ?? 0);
    final height = value.height ?? width;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: _fieldTextStyle.copyWith(fontWeight: FontWeight.bold),
        ),
        BoolField(
          label: 'Separate X and Y',
          value: separate,
          onChanged: (on) =>
              onChanged(on ? PSize(width, height) : PSize.uniform(width)),
        ),
        if (separate) ...[
          PNumField(
            label: 'width',
            value: width,
            min: min,
            max: max,
            onChanged: (w) => onChanged(PSize(w, height)),
          ),
          PNumField(
            label: 'height',
            value: height,
            min: min,
            max: max,
            onChanged: (h) => onChanged(PSize(width, h)),
          ),
        ] else
          PNumField(
            label: 'size',
            value: width,
            min: min,
            max: max,
            onChanged: (w) => onChanged(PSize.uniform(w)),
          ),
      ],
    );
  }
}
