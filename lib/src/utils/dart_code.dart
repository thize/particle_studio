part of particle_studio;

/// One argument of a constructor call written by `toDart`. A null [code]
/// drops the argument; a comment is written as its own line.
class _Arg {
  final String? name;
  final String? code;
  final bool isComment;

  const _Arg._(this.name, this.code, this.isComment);

  const _Arg.positional(String? code) : this._(null, code, false);

  const _Arg.named(String name, String? code) : this._(name, code, false);

  const _Arg.comment(String text) : this._(null, text, true);
}

/// Argument of a call printed as [code] unless it equals [defaultCode]
/// (defaults are left out of the source).
_Arg _named(String name, String code, String defaultCode) {
  return _Arg.named(name, code == defaultCode ? null : code);
}

String _argText(_Arg arg) {
  return arg.name == null ? arg.code! : '${arg.name}: ${arg.code}';
}

/// `name(args)` on one line when it fits in 70 columns and no argument spans
/// lines; otherwise one argument per line, indented by two spaces.
String _dCall(String name, List<_Arg> args) {
  final live = [
    for (final arg in args)
      if (arg.code != null) arg,
  ];
  if (live.isEmpty) return '$name()';
  final multiline = live.any((a) => a.isComment || a.code!.contains('\n'));
  if (!multiline) {
    final single = '$name(${live.map(_argText).join(', ')})';
    if (single.length <= 70) return single;
  }
  final lines = <String>[];
  for (final arg in live) {
    if (arg.isComment) {
      lines.add('  /* ${arg.code} */');
    } else {
      lines.add('  ${_argText(arg).replaceAll('\n', '\n  ')},');
    }
  }
  return '$name(\n${lines.join('\n')}\n)';
}

/// `[a, b]` on one line when it fits in 70 columns and no item spans lines;
/// otherwise one item per line with trailing commas.
String _dList(List<String> items) {
  if (items.isEmpty) return '[]';
  final multiline = items.any((item) => item.contains('\n'));
  if (!multiline) {
    final single = '[${items.join(', ')}]';
    if (single.length <= 70) return single;
  }
  final buffer = StringBuffer('[\n');
  for (final item in items) {
    buffer.write('  ${item.replaceAll('\n', '\n  ')},\n');
  }
  buffer.write(']');
  return buffer.toString();
}

/// A double without trailing zeros: `2943`, `0.35`, `-0.5`.
String _dDouble(double v) {
  if (v == double.infinity) return 'double.infinity';
  if (v == double.negativeInfinity) return 'double.negativeInfinity';
  if (v.isNaN) return 'double.nan';
  var s = v.toStringAsFixed(6);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '');
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  }
  return s == '-0' ? '0' : s;
}

String _dDuration(Duration d) {
  if (d == Duration.zero) return 'Duration.zero';
  if (d.inMicroseconds % Duration.microsecondsPerSecond == 0) {
    return 'Duration(seconds: ${d.inSeconds})';
  }
  if (d.inMicroseconds % Duration.microsecondsPerMillisecond == 0) {
    return 'Duration(milliseconds: ${d.inMilliseconds})';
  }
  return 'Duration(microseconds: ${d.inMicroseconds})';
}

String _dColor(Color c) {
  final hex = c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();
  return 'Color(0x$hex)';
}

String _dOffset(Offset o) {
  if (o == Offset.zero) return 'Offset.zero';
  return 'Offset(${_dDouble(o.dx)}, ${_dDouble(o.dy)})';
}

String _dSize(Size s) {
  return 'Size(${_dDouble(s.width)}, ${_dDouble(s.height)})';
}

/// A single-quoted Dart string literal.
String _dString(String s) {
  final escaped = s
      .replaceAll(r'\', r'\\')
      .replaceAll("'", r"\'")
      .replaceAll(r'$', r'\$');
  return "'$escaped'";
}

/// `EnumType.value`.
String _dEnum(Enum e) => '${e.runtimeType}.${e.name}';

/// `{EnumType.a, EnumType.b}`, or `{}` when empty.
String _dSet(Iterable<Enum> items) {
  if (items.isEmpty) return '{}';
  return '{${items.map(_dEnum).join(', ')}}';
}

/// Every named curve that can be written by its code, matched by identity.
const Map<String, Curve> _knownCurves = {
  'Curves.linear': Curves.linear,
  'Curves.decelerate': Curves.decelerate,
  'Curves.fastLinearToSlowEaseIn': Curves.fastLinearToSlowEaseIn,
  'Curves.fastEaseInToSlowEaseOut': Curves.fastEaseInToSlowEaseOut,
  'Curves.ease': Curves.ease,
  'Curves.easeIn': Curves.easeIn,
  'Curves.easeInToLinear': Curves.easeInToLinear,
  'Curves.easeInSine': Curves.easeInSine,
  'Curves.easeInQuad': Curves.easeInQuad,
  'Curves.easeInCubic': Curves.easeInCubic,
  'Curves.easeInQuart': Curves.easeInQuart,
  'Curves.easeInQuint': Curves.easeInQuint,
  'Curves.easeInExpo': Curves.easeInExpo,
  'Curves.easeInCirc': Curves.easeInCirc,
  'Curves.easeInBack': Curves.easeInBack,
  'Curves.easeOut': Curves.easeOut,
  'Curves.linearToEaseOut': Curves.linearToEaseOut,
  'Curves.easeOutSine': Curves.easeOutSine,
  'Curves.easeOutQuad': Curves.easeOutQuad,
  'Curves.easeOutCubic': Curves.easeOutCubic,
  'Curves.easeOutQuart': Curves.easeOutQuart,
  'Curves.easeOutQuint': Curves.easeOutQuint,
  'Curves.easeOutExpo': Curves.easeOutExpo,
  'Curves.easeOutCirc': Curves.easeOutCirc,
  'Curves.easeOutBack': Curves.easeOutBack,
  'Curves.easeInOut': Curves.easeInOut,
  'Curves.easeInOutSine': Curves.easeInOutSine,
  'Curves.easeInOutQuad': Curves.easeInOutQuad,
  'Curves.easeInOutCubic': Curves.easeInOutCubic,
  'Curves.easeInOutCubicEmphasized': Curves.easeInOutCubicEmphasized,
  'Curves.easeInOutQuart': Curves.easeInOutQuart,
  'Curves.easeInOutQuint': Curves.easeInOutQuint,
  'Curves.easeInOutExpo': Curves.easeInOutExpo,
  'Curves.easeInOutCirc': Curves.easeInOutCirc,
  'Curves.easeInOutBack': Curves.easeInOutBack,
  'Curves.fastOutSlowIn': Curves.fastOutSlowIn,
  'Curves.slowMiddle': Curves.slowMiddle,
  'Curves.bounceIn': Curves.bounceIn,
  'Curves.bounceOut': Curves.bounceOut,
  'Curves.bounceInOut': Curves.bounceInOut,
  'Curves.elasticIn': Curves.elasticIn,
  'Curves.elasticOut': Curves.elasticOut,
  'Curves.elasticInOut': Curves.elasticInOut,
  'Ease.linear': Ease.linear,
  'Ease.easeIn': Ease.easeIn,
  'Ease.easeOut': Ease.easeOut,
  'Ease.easeInOut': Ease.easeInOut,
  'Ease.easeInQuad': Ease.easeInQuad,
  'Ease.easeOutQuad': Ease.easeOutQuad,
  'Ease.easeInCubic': Ease.easeInCubic,
  'Ease.easeOutCubic': Ease.easeOutCubic,
  'Ease.easeInQuart': Ease.easeInQuart,
  'Ease.easeOutQuart': Ease.easeOutQuart,
  'Ease.easeInBack': Ease.easeInBack,
  'Ease.easeOutBack': Ease.easeOutBack,
  'Ease.easeInElastic': Ease.easeInElastic,
  'Ease.easeOutElastic': Ease.easeOutElastic,
  'Ease.easeOutBounce': Ease.easeOutBounce,
  'Ease.smoothStep': Ease.smoothStep,
  'Ease.smootherStep': Ease.smootherStep,
};

/// Dart source for [c]: a known constant by name, else its constructor call.
String _dCurve(Curve c) {
  for (final entry in _knownCurves.entries) {
    if (identical(entry.value, c)) return entry.key;
  }
  if (c is EaseCurve) {
    return _dCall('EaseCurve', [
      _Arg.positional(_dEnum(c.type)),
      _named('power', _dDouble(c.power), _dDouble(2)),
    ]);
  }
  if (c is Interval) {
    return _dCall('Interval', [
      _Arg.positional(_dDouble(c.begin)),
      _Arg.positional(_dDouble(c.end)),
      _named('curve', _dCurve(c.curve), 'Curves.linear'),
    ]);
  }
  if (c is Cubic) {
    return _dCall('Cubic', [
      _Arg.positional(_dDouble(c.a)),
      _Arg.positional(_dDouble(c.b)),
      _Arg.positional(_dDouble(c.c)),
      _Arg.positional(_dDouble(c.d)),
    ]);
  }
  if (c is Threshold) {
    return _dCall('Threshold', [_Arg.positional(_dDouble(c.threshold))]);
  }
  if (c is FlippedCurve) {
    return _dCall('FlippedCurve', [_Arg.positional(_dCurve(c.curve))]);
  }
  if (c is CurvePoints) {
    final points = [
      for (final p in c.points)
        _dCall('CurvePoint', [
          _Arg.named('y', _dDouble(p.y)),
          _named('force', '${p.force}', '1'),
        ]),
    ];
    return _dCall('CurvePoints', [_Arg.positional(_dList(points))]);
  }
  return 'Curves.linear /* unknown curve: ${c.runtimeType} */';
}
