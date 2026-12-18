part of '../../particle_editor.dart';

/// Text style of the dense editor fields.
const _fieldTextStyle = TextStyle(fontSize: 12);

/// [_fieldTextStyle] for the dropdowns, with an explicit colour: without one
/// their text (the selected item and the menu) is drawn white on the light
/// panel, so it cannot be read.
TextStyle _dropdownTextStyle(BuildContext context) => _fieldTextStyle.copyWith(
  fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
  color:
      Theme.of(context).textTheme.bodyMedium?.color ?? const Color(0xFF000000),
);

/// A label, a [Slider] kept to [min]..[max] and a text box that takes any
/// number (also outside the slider's range) when submitted.
class NumberField extends StatelessWidget {
  /// Creates a numeric input with configurable precision.
  const NumberField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.unit,
    this.decimals = 2,
  });

  /// Caption displayed beside the control.
  final String label;

  /// Current value displayed by the control.
  final double value;

  /// Receives the new value after a user edit.
  final ValueChanged<double> onChanged;

  /// Lower bound of the range.
  final double min;

  /// Upper bound of the range.
  final double max;

  /// Suffix displayed with the numeric value.
  final String? unit;

  /// Number of fractional digits to display.
  final int decimals;

  @override
  Widget build(BuildContext context) => _SliderField(
    label: label,
    value: value,
    onChanged: onChanged,
    min: min,
    max: max,
    decimals: decimals,
    unit: unit,
  );
}

/// [NumberField] for whole numbers: the slider snaps to each integer.
class IntField extends StatelessWidget {
  /// Creates an integer input with optional bounds.
  const IntField({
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
  final int value;

  /// Receives the new value after a user edit.
  final ValueChanged<int> onChanged;

  /// Lower bound of the range.
  final int min;

  /// Upper bound of the range.
  final int max;

  /// Suffix displayed with the numeric value.
  final String? unit;

  @override
  Widget build(BuildContext context) => _SliderField(
    label: label,
    value: value.toDouble(),
    onChanged: (v) => onChanged(v.round()),
    min: min.toDouble(),
    max: max.toDouble(),
    divisions: max - min,
    decimals: 0,
    unit: unit,
  );
}

/// A labelled switch.
class BoolField extends StatelessWidget {
  /// Creates a toggle with a text label.
  const BoolField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  /// Caption displayed beside the control.
  final String label;

  /// Current value displayed by the control.
  final bool value;

  /// Receives the new value after a user edit.
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    title: Text(label, style: _fieldTextStyle),
    value: value,
    onChanged: onChanged,
  );
}

/// A labelled dropdown over [values]; [labelOf] names each one (default:
/// the enum's name).
class EnumField<T extends Enum> extends StatelessWidget {
  /// Creates a selector with a label for each option.
  const EnumField({
    super.key,
    required this.label,
    required this.value,
    required this.values,
    required this.onChanged,
    this.labelOf,
  });

  /// Caption displayed beside the control.
  final String label;

  /// Current value displayed by the control.
  final T value;

  /// Options available for selection.
  final List<T> values;

  /// Receives the new value after a user edit.
  final ValueChanged<T> onChanged;

  /// Converts each option to its display name.
  final String Function(T)? labelOf;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(width: 96, child: Text(label, style: _fieldTextStyle)),
      Expanded(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          isExpanded: true,
          style: _dropdownTextStyle(context),
          items: [
            for (final item in values)
              DropdownMenuItem<T>(
                value: item,
                child: Text(
                  labelOf?.call(item) ?? item.name,
                  style: _dropdownTextStyle(context),
                ),
              ),
          ],
          onChanged: (picked) {
            if (picked != null) onChanged(picked);
          },
        ),
      ),
    ],
  );
}

/// A time in seconds, from 0 to [maxSeconds].
class DurationField extends StatelessWidget {
  /// Creates a time input bounded by a maximum duration.
  const DurationField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.maxSeconds = 10,
  });

  /// Caption displayed beside the control.
  final String label;

  /// Current value displayed by the control.
  final Duration value;

  /// Receives the new value after a user edit.
  final ValueChanged<Duration> onChanged;

  /// Upper duration limit in seconds.
  final double maxSeconds;

  @override
  Widget build(BuildContext context) => NumberField(
    label: label,
    value: value.inMicroseconds / Duration.microsecondsPerSecond,
    min: 0,
    max: maxSeconds,
    unit: 's',
    onChanged: (seconds) {
      final clamped = seconds < 0 ? 0.0 : seconds;
      onChanged(
        Duration(
          microseconds: (clamped * Duration.microsecondsPerSecond).round(),
        ),
      );
    },
  );
}

/// A 2D offset in px, each axis within -[range]..[range].
class OffsetField extends StatelessWidget {
  /// Creates a pair of controls for horizontal and vertical offsets.
  const OffsetField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.range = 300,
  });

  /// Caption displayed beside the control.
  final String label;

  /// Current value displayed by the control.
  final Offset value;

  /// Receives the new value after a user edit.
  final ValueChanged<Offset> onChanged;

  /// Extent of the coordinate controls.
  final double range;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: _fieldTextStyle.copyWith(fontWeight: FontWeight.bold)),
      NumberField(
        label: 'x',
        value: value.dx,
        min: -range,
        max: range,
        unit: 'px',
        decimals: 1,
        onChanged: (x) => onChanged(Offset(x, value.dy)),
      ),
      NumberField(
        label: 'y',
        value: value.dy,
        min: -range,
        max: range,
        unit: 'px',
        decimals: 1,
        onChanged: (y) => onChanged(Offset(value.dx, y)),
      ),
    ],
  );
}

/// The slider and text box of [NumberField] and [IntField].
class _SliderField extends StatefulWidget {
  const _SliderField({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.min,
    required this.max,
    required this.decimals,
    this.divisions,
    this.unit,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;
  final int decimals;
  final int? divisions;
  final String? unit;

  @override
  State<_SliderField> createState() => _SliderFieldState();
}

Object? _activeField;

class _SliderFieldState extends State<_SliderField> {
  late final TextEditingController _text = TextEditingController(
    text: _format(widget.value),
  );

  String _format(double value) => value.toStringAsFixed(widget.decimals);

  double? _parse(String raw) =>
      double.tryParse(raw.trim().replaceAll(',', '.'));

  @override
  void didUpdateWidget(_SliderField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Follow outside changes (slider drags, presets) but keep what is typed
    // while the value stays the same.
    if (oldWidget.value != widget.value && _parse(_text.text) != widget.value) {
      _text.text = _format(widget.value);
    }
  }

  void _change(double value) {
    if (!value.isFinite) return;
    _activeField = this;
    try {
      widget.onChanged(value);
    } finally {
      _activeField = null;
    }
  }

  late final double _initial;
  @override
  void initState() {
    super.initState();
    _initial = widget.value;
  }

  double _drag = 0;
  void _submit(String raw) {
    final parsed = _parse(raw);
    if (parsed == null || !parsed.isFinite) {
      _text.text = _format(widget.value);
      return;
    }
    _change(parsed);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.value.clamp(widget.min, widget.max).toDouble();
    final unit = widget.unit;
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Tooltip(
            message:
                '${widget.label} · Drag to adjust, double-click to restore',
            child: MouseRegion(
              cursor: SystemMouseCursors.resizeLeftRight,
              child: GestureDetector(
                onDoubleTap: () => _change(_initial),
                onHorizontalDragStart: (_) => _drag = widget.value,
                onHorizontalDragUpdate: (d) {
                  _drag += d.delta.dx * (widget.max - widget.min) / 300;
                  _change(_drag.clamp(widget.min, widget.max));
                },
                child: Text(
                  widget.label,
                  style: _fieldTextStyle,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 32,
            child: Slider(
              value: shown,
              min: widget.min,
              max: widget.max,
              divisions: widget.divisions,
              onChanged: _change,
            ),
          ),
        ),
        SizedBox(
          width: 60,
          child: TextField(
            controller: _text,
            style: _fieldTextStyle,
            textAlign: TextAlign.end,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              border: OutlineInputBorder(),
            ),
            onSubmitted: _submit,
          ),
        ),
        if (unit != null)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(unit, style: _fieldTextStyle),
          ),
      ],
    );
  }
}
