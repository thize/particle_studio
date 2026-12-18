part of '../../particle_editor.dart';

/// A label with a color swatch; tapping the swatch opens [ColorPickerDialog].
class ColorField extends StatelessWidget {
  /// Creates a color swatch that opens a picker.
  const ColorField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  /// Caption displayed beside the control.
  final String label;

  /// Current value displayed by the control.
  final Color value;

  /// Receives the new value after a user edit.
  final ValueChanged<Color> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label, style: _fieldTextStyle)),
      GestureDetector(
        onTap: () async {
          final picked = await showDialog<Color>(
            context: context,
            builder: (_) => ColorPickerDialog(initial: value),
          );
          if (picked != null) onChanged(picked);
        },
        child: _ColorSwatch(color: value, width: 44, height: 22),
      ),
    ],
  );
}

/// Picks a color with HSV and alpha sliders, a hex box and presets. Returns
/// the color on OK and null on cancel.
class ColorPickerDialog extends StatefulWidget {
  /// Creates a picker initialized with the current color.
  const ColorPickerDialog({super.key, required this.initial});

  /// Color selected when the dialog opens.
  final Color initial;

  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  static final _palette = <Color>[];
  static void pin(Color c) {
    _palette.remove(c);
    _palette.insert(0, c);
    if (_palette.length > 12) _palette.removeLast();
  }

  static const _presets = [
    Color(0xFFFFFFFF),
    Color(0xFF000000),
    Color(0xFF9E9E9E),
    Color(0xFFFF4D4D),
    Color(0xFFFF9F1C),
    Color(0xFFFDD561),
    Color(0xFF6BFF8A),
    Color(0xFF4DFFF3),
    Color(0xFF4DA6FF),
    Color(0xFFA06BFF),
    Color(0xFFFF6BD6),
    Color(0xFF8D6E63),
  ];

  late Color _color = widget.initial;
  late final TextEditingController _hex = TextEditingController(
    text: _hexOf(widget.initial),
  );

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  /// A color from the sliders or presets: the hex box follows it.
  void _pick(Color color) {
    setState(() => _color = color);
    _hex.text = _hexOf(color);
  }

  /// A typed hex color; the box keeps what was typed.
  void _typedHex(String raw) {
    final parsed = _parseHex(raw);
    if (parsed != null) setState(() => _color = parsed);
  }

  @override
  Widget build(BuildContext context) {
    final hsv = HSVColor.fromColor(_color);
    return AlertDialog(
      title: const Text('Color'),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ColorSwatch(color: _color, width: 300, height: 28),
            _dialogSlider(
              'Hue',
              hsv.hue,
              0,
              360,
              (v) => _pick(hsv.withHue(v).toColor()),
            ),
            _dialogSlider(
              'Saturation',
              hsv.saturation,
              0,
              1,
              (v) => _pick(hsv.withSaturation(v).toColor()),
            ),
            _dialogSlider(
              'Brightness',
              hsv.value,
              0,
              1,
              (v) => _pick(hsv.withValue(v).toColor()),
            ),
            _dialogSlider(
              'Alpha',
              _color.a,
              0,
              1,
              (v) => _pick(_color.withValues(alpha: v)),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _hex,
              style: _fieldTextStyle,
              onChanged: _typedHex,
              decoration: const InputDecoration(
                labelText: 'Hex (AARRGGBB)',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final preset in [..._presets, ..._palette])
                  GestureDetector(
                    onTap: () => _pick(preset),
                    child: _ColorSwatch(color: preset, width: 24, height: 24),
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'Pin color',
          icon: const Icon(Icons.bookmark_add_outlined),
          onPressed: () => setState(() {
            _palette.remove(_color);
            _palette.insert(0, _color);
            if (_palette.length > 12) _palette.removeLast();
          }),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_color),
          child: const Text('OK'),
        ),
      ],
    );
  }

  Widget _dialogSlider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Row(
      children: [
        SizedBox(width: 72, child: Text(label, style: _fieldTextStyle)),
        Expanded(
          child: SizedBox(
            height: 32,
            child: Slider(
              value: value.clamp(min, max).toDouble(),
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

/// A rounded swatch; a checkerboard shows through translucent colors.
class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.color,
    required this.width,
    required this.height,
  });

  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: const Color(0x66000000)),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        const CustomPaint(painter: _CheckerPainter()),
        ColoredBox(color: color),
      ],
    ),
  );
}

class _CheckerPainter extends CustomPainter {
  const _CheckerPainter();

  static const _cell = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    final dark = Paint()..color = const Color(0xFFBDBDBD);
    for (var y = 0.0, row = 0; y < size.height; y += _cell, row++) {
      for (var x = 0.0, col = 0; x < size.width; x += _cell, col++) {
        if ((row + col).isOdd) {
          canvas.drawRect(Rect.fromLTWH(x, y, _cell, _cell), dark);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_CheckerPainter oldDelegate) => false;
}

/// `AARRGGBB` in upper case.
String _hexOf(Color color) =>
    color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();

/// Parses `AARRGGBB` or `RRGGBB` (alpha full); null when it is not a color.
Color? _parseHex(String raw) {
  var digits = raw.trim().replaceFirst('#', '');
  if (digits.length == 6) digits = 'FF$digits';
  if (digits.length != 8) return null;
  final value = int.tryParse(digits, radix: 16);
  return value == null ? null : Color(value);
}
