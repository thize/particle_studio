part of '../../particle_editor.dart';

/// Shortest and longest timeline of the time slider, in seconds.
const _minTimeline = 0.1;
const _maxTimeline = 300.0;

/// Preview backgrounds: dark and light.
const _darkBackground = Color(0xFF101119);
const _lightBackground = Color(0xFFF2F2F2);

/// Seconds until the last particle of [systems] is gone (each system's
/// delay, duration and longest lifetime), kept within the slider's range.
double _timelineSeconds(List<ParticleData> systems) {
  var longest = 0.0;
  for (final data in systems) {
    final time = data.settings.time;
    final total =
        (time.startDelay.inMicroseconds + time.duration.inMicroseconds) /
            Duration.microsecondsPerSecond +
        [
          for (var i = 0; i <= 16; i++)
            for (final r in [0.0, 1.0]) time.lifetime.eval(i / 16, r),
        ].reduce(math.max) +
        math.max(
          data.settings.trail?.lifetime ?? 0.0,
          data.subEmitters.hasBirth || data.subEmitters.hasDeath
              ? _timelineSeconds([
                  ...data.subEmitters.allBirths,
                  ...data.subEmitters.allDeaths,
                ])
              : 0.0,
        );
    if (total > longest) longest = total;
  }
  return longest.clamp(_minTimeline, _maxTimeline).toDouble();
}

/// The systems playing in a box that can be dragged across the preview, with
/// the transport controls. The state lives in the view; this widget only
/// shows it and reports the user's changes.
class _EditorPreview extends StatefulWidget {
  final ValueChanged<Uint8List>? onFrame;
  final ValueChanged<int> onSlide;
  final int slide;
  final String Function(ParticleData, int) trackName;
  final GlobalKey capture;
  final bool present, stats;
  final VoidCallback onExit, onPresent;
  final ParticleData selected;
  final ValueChanged<PdEmissionShape> onShape;
  const _EditorPreview({
    super.key,
    this.onFrame,
    required this.capture,
    required this.onSlide,
    required this.slide,
    required this.trackName,
    required this.present,
    required this.stats,
    required this.onExit,
    required this.onPresent,
    required this.selected,
    required this.onShape,
    required this.controller,
    required this.systems,
    required this.dark,
    required this.boxSize,
    required this.offset,
    required this.timeScale,
    required this.seconds,
    required this.restartOnEdit,
    required this.onMove,
    required this.onCenter,
    required this.onBoxSize,
    required this.onTimeScale,
    required this.onSeek,
    required this.onTogglePause,
    required this.onRestart,
    required this.onRestartOnEdit,
  });

  final ParticleController controller;
  final List<ParticleData> systems;
  final bool dark;

  /// Side of the box the particles are emitted in, in px.
  final double boxSize;

  /// Box center relative to the center of the preview, in px.
  final Offset offset;
  final double timeScale;
  final double seconds;
  final bool restartOnEdit;
  final ValueChanged<Offset> onMove;
  final VoidCallback onCenter;
  final ValueChanged<double> onBoxSize;
  final ValueChanged<double> onTimeScale;
  final ValueChanged<double> onSeek;
  final VoidCallback onTogglePause;
  final VoidCallback onRestart;
  final ValueChanged<bool> onRestartOnEdit;

  @override
  State<_EditorPreview> createState() => _EditorPreviewState();
}

class _EditorPreviewState extends State<_EditorPreview> {
  /// Refreshes the particle count shown over the preview.
  Timer? _refresh;
  bool _grid = true,
      _scene = true,
      _checker = false,
      _loop = false,
      _hud = true;
  double _zoom = 2, _aspect = 0;
  Offset _pan = Offset.zero;
  Color? _back;
  RangeValues _range = const RangeValues(0, 1);
  final _history = <double>[];
  final _clock = Stopwatch()..start();
  int _frames = 0, _fps = 0;
  late double _duration;
  bool _firstLayout = true;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_firstLayout) {
      _zoom = MediaQuery.sizeOf(context).width < 700 ? 1 : 2;
      _firstLayout = false;
    }
  }

  @override
  void didUpdateWidget(_EditorPreview old) {
    super.didUpdateWidget(old);
    if (!identical(old.systems, widget.systems)) {
      _duration = _timelineSeconds(widget.systems);
    }
    if (widget.present != old.present) _hud = true;
  }

  void _timings(List<ui.FrameTiming> frames) {
    _frames += frames.length;
  }

  @override
  void initState() {
    super.initState();
    _duration = _timelineSeconds(widget.systems);
    WidgetsBinding.instance.addTimingsCallback(_timings);
    _refresh = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      if (_clock.elapsedMilliseconds >= 500) {
        _fps = (_frames * 1000 / _clock.elapsedMilliseconds).round();
        _frames = 0;
        _clock.reset();
        if (widget.stats) {
          _history.add(
            (widget.controller.updateMicros + widget.controller.paintMicros) /
                1000,
          );
          if (_history.length > 42) _history.removeAt(0);
        }
      }
      final max = _duration;
      if (_loop &&
          !widget.controller.isPaused &&
          widget.controller.seconds >= max * _range.end) {
        widget.controller.simulate(_durationOf(max * _range.start));
      }
      if (!widget.controller.isPaused) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeTimingsCallback(_timings);
    _refresh?.cancel();
    super.dispose();
  }

  void _fit() {
    setState(() {
      _zoom = 1;
      _pan = Offset.zero;
    });
    widget.onCenter();
  }

  void _step(int frames) => widget.onSeek(
    (widget.controller.seconds + frames / 60).clamp(
      0,
      _timelineSeconds(widget.systems),
    ),
  );
  Future<void> _sample() async {
    final boundary =
        widget.capture.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return;
    final image = await boundary.toImage();
    try {
      final pixels = await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      if (!mounted || pixels == null) return;
      final picked = await showDialog<Color>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Pick a color to pin'),
          content: SizedBox(
            width: 600,
            child: AspectRatio(
              aspectRatio: image.width / image.height,
              child: LayoutBuilder(
                builder: (c, b) => MouseRegion(
                  cursor: SystemMouseCursors.precise,
                  child: GestureDetector(
                    onTapDown: (d) {
                      final x = (d.localPosition.dx / b.maxWidth * image.width)
                          .floor()
                          .clamp(0, image.width - 1);
                      final y =
                          (d.localPosition.dy / b.maxHeight * image.height)
                              .floor()
                              .clamp(0, image.height - 1);
                      final i = (y * image.width + x) * 4;
                      Navigator.pop(
                        c,
                        Color.fromARGB(
                          pixels.getUint8(i + 3),
                          pixels.getUint8(i),
                          pixels.getUint8(i + 1),
                          pixels.getUint8(i + 2),
                        ),
                      );
                    },
                    child: RawImage(image: image, fit: BoxFit.fill),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      if (picked != null && mounted) {
        _ColorPickerDialogState.pin(picked);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Color pinned in the color picker')),
        );
      }
    } finally {
      image.dispose();
    }
  }

  Future<void> _snapshot() async {
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        widget.capture.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return;
    final image = await boundary.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (!mounted || data == null) return;
    final bytes = data.buffer.asUint8List();
    if (widget.onFrame != null) {
      widget.onFrame!(bytes);
      return;
    }
    await Clipboard.setData(
      ClipboardData(text: 'data:image/png;base64,${base64Encode(bytes)}'),
    );
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('PNG data URL copied')));
    }
  }

  Widget _icon(
    String tip,
    IconData icon,
    VoidCallback on, {
    bool active = false,
    Key? key,
  }) => IconButton(
    key: key,
    tooltip: tip,
    onPressed: on,
    icon: Icon(icon, size: 18, color: active ? _accent : null),
  );
  Widget _bar() => SizedBox(
    height: 44,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          const SizedBox(width: 9),
          for (final mode in [true, false])
            TextButton.icon(
              onPressed: () => setState(() => _scene = mode),
              style: TextButton.styleFrom(
                foregroundColor: _scene == mode ? _accent : Colors.white54,
                backgroundColor: _scene == mode ? _accent.withAlpha(26) : null,
              ),
              icon: Icon(
                mode ? Icons.open_with : Icons.play_circle_outline,
                size: 16,
              ),
              label: Text(mode ? 'Scene' : 'Game'),
            ),
          const VerticalDivider(indent: 10, endIndent: 10, width: 22),
          _icon(
            'Grid',
            Icons.grid_4x4,
            () => setState(() => _grid = !_grid),
            active: _grid,
          ),
          _icon(
            'Checkerboard',
            Icons.grid_on,
            () => setState(() => _checker = !_checker),
            active: _checker,
          ),
          PopupMenuButton<Color>(
            tooltip: 'Backdrop',
            icon: const Icon(Icons.palette_outlined),
            onSelected: (c) =>
                setState(() => _back = c == Colors.transparent ? null : c),
            itemBuilder: (c) => [
              for (final color in [
                Colors.transparent,
                _darkBackground,
                _lightBackground,
                const Color(0xff262348),
                const Color(0xff0a3437),
                Colors.green,
              ])
                PopupMenuItem(
                  value: color,
                  child: color == Colors.transparent
                      ? const Text('Default')
                      : Container(height: 24, color: color),
                ),
            ],
          ),
          _icon(
            'Zoom out',
            Icons.remove,
            () => setState(() => _zoom = math.max(.25, _zoom / 1.25)),
          ),
          Text('${(_zoom * 100).round()}%', style: _fieldTextStyle),
          _icon(
            'Zoom in',
            Icons.add,
            () => setState(() => _zoom = math.min(8, _zoom * 1.25)),
          ),
          _icon(
            'Frame effect',
            Icons.center_focus_strong,
            _fit,
            key: const ValueKey('preview.center'),
          ),
          PopupMenuButton<double>(
            tooltip: 'Capture format',
            onSelected: (v) => setState(() => _aspect = v),
            itemBuilder: (_) => [
              for (final e in {
                'Fit': 0.0,
                '16:9': 16 / 9,
                '9:16': 9 / 16,
                '1:1': 1.0,
              }.entries)
                PopupMenuItem(value: e.value, child: Text(e.key)),
            ],
            icon: const Icon(Icons.aspect_ratio),
          ),
          _icon('Capture PNG', Icons.photo_camera_outlined, _snapshot),
          _icon('Sample color', Icons.colorize, _sample),
          _icon('Custom backdrop', Icons.format_color_fill, () async {
            final c = await showDialog<Color>(
              context: context,
              builder: (_) =>
                  ColorPickerDialog(initial: _back ?? _darkBackground),
            );
            if (c != null && mounted) setState(() => _back = c);
          }),
          _icon('Presentation', Icons.slideshow, widget.onPresent),
        ],
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final max = _duration;
    final t = (c.isPaused ? widget.seconds : c.seconds).clamp(0.0, max);
    final view = Center(
      child: AspectRatio(
        aspectRatio: _aspect == 0 ? 1 : _aspect,
        child: _canvas(),
      ),
    );
    final area = Stack(
      fit: StackFit.expand,
      children: [
        if (widget.present)
          TweenAnimationBuilder<double>(
            key: ValueKey(widget.slide),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 250),
            builder: (_, opacity, child) =>
                Opacity(opacity: opacity, child: child),
            child: _aspect == 0 ? _canvas() : view,
          )
        else if (_aspect == 0)
          _canvas()
        else
          view,
        if (!widget.present &&
            widget.stats &&
            MediaQuery.sizeOf(context).width > 660)
          Positioned(top: 14, left: 14, child: _monitor(c)),
        if (widget.present && _hud)
          Positioned(
            right: 8,
            top: 8,
            child: Material(
              color: _surface,
              child: Row(
                children: [
                  _icon(
                    'Previous effect',
                    Icons.chevron_left,
                    () => widget.onSlide(-1),
                  ),
                  _icon(
                    'Next effect',
                    Icons.chevron_right,
                    () => widget.onSlide(1),
                  ),
                  _icon('Capture PNG', Icons.photo_camera_outlined, _snapshot),
                  _icon(
                    'Exit presentation',
                    Icons.fullscreen_exit,
                    widget.onExit,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
    if (widget.present) {
      return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => setState(() => _hud = !_hud),
        child: area,
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        final small = box.maxWidth < 590 || box.maxHeight < 430;
        return Column(
          children: [
            _bar(),
            Expanded(child: area),
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  _icon(
                    c.isPaused ? 'Resume' : 'Pause',
                    c.isPaused ? Icons.play_arrow : Icons.pause,
                    widget.onTogglePause,
                    key: const ValueKey('preview.playPause'),
                    active: true,
                  ),
                  _icon(
                    'Restart',
                    Icons.replay,
                    widget.onRestart,
                    key: const ValueKey('preview.restart'),
                  ),
                  if (!small) ...[
                    _icon('Previous frame', Icons.skip_previous, _stepBack),
                    _icon('Next frame', Icons.skip_next, () => _step(1)),
                  ],
                  Expanded(
                    child: Slider(
                      key: const ValueKey('preview.seek'),
                      value: t,
                      max: max,
                      onChanged: widget.onSeek,
                    ),
                  ),
                  Text(
                    '${t.toStringAsFixed(2)} / ${max.toStringAsFixed(2)} s',
                    style: _fieldTextStyle,
                  ),
                  _icon(
                    'Loop region',
                    Icons.repeat,
                    () => setState(() => _loop = !_loop),
                    active: _loop,
                  ),
                ],
              ),
            ),
            if (_loop)
              RangeSlider(
                values: _range,
                onChanged: (v) {
                  if (v.end - v.start > .01) setState(() => _range = v);
                },
              ),
            if (!small)
              SizedBox(
                height: math.min(100, widget.systems.length * 24.0),
                child: ListView(
                  children: [
                    for (final (i, d) in widget.systems.indexed)
                      SizedBox(
                        height: 24,
                        child: Row(
                          children: [
                            SizedBox(
                              width: 100,
                              child: Text(
                                '    ${widget.trackName(d, i)}',
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: _fieldTextStyle,
                              ),
                            ),
                            Expanded(
                              child: CustomPaint(
                                size: const Size(double.infinity, 18),
                                painter: _Track(d, max, t),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            SizedBox(
              height: 46,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    SizedBox(
                      width: small ? 245 : 285,
                      child: NumberField(
                        key: const ValueKey('preview.speed'),
                        label: 'Speed (×)',
                        value: widget.timeScale,
                        min: .1,
                        max: 4,
                        onChanged: (v) => widget.onTimeScale(v.clamp(.1, 4)),
                      ),
                    ),
                    const SizedBox(width: 15),
                    SizedBox(
                      width: 225,
                      child: BoolField(
                        key: const ValueKey('preview.restartOnEdit'),
                        label: 'Restart on edit',
                        value: widget.restartOnEdit,
                        onChanged: widget.onRestartOnEdit,
                      ),
                    ),
                    SizedBox(
                      width: 270,
                      child: NumberField(
                        key: const ValueKey('preview.size'),
                        label: 'Box size',
                        value: widget.boxSize,
                        min: 40,
                        max: 400,
                        decimals: 0,
                        unit: 'px',
                        onChanged: (v) => widget.onBoxSize(v.clamp(1, 4096)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _stepBack() => _step(-1);
  Widget _monitor(ParticleController c) => IgnorePointer(
    child: Container(
      width: 205,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xe5191b24),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.circle, color: _mint, size: 7),
              const SizedBox(width: 7),
              Text(c.isPaused ? 'PAUSED' : 'LIVE', style: _caption),
              const Spacer(),
              Text(
                c.isPaused ? '— FPS' : '$_fps FPS',
                style: const TextStyle(fontSize: 12, color: _mint),
              ),
            ],
          ),
          const SizedBox(height: 7),
          for (final item in {
            'Particles': '${c.particleCount}',
            'Systems': '${widget.systems.length}',
            'Batches': '${c.batches}',
            'Trails': '${c.trails}',
            'Pool': '${c.pooled}',
            'Update': '${(c.updateMicros / 1000).toStringAsFixed(2)} ms',
            'Record': '${(c.paintMicros / 1000).toStringAsFixed(2)} ms',
          }.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Text(
                    item.key,
                    style: const TextStyle(fontSize: 12, color: Colors.white60),
                  ),
                  const Spacer(),
                  Text(item.value, style: _fieldTextStyle),
                ],
              ),
            ),
          if (!c.isPaused)
            CustomPaint(size: const Size(146, 30), painter: _Graph(_history)),
        ],
      ),
    ),
  );
  Widget _canvas() {
    final s = widget.boxSize;
    final shape = widget.selected.emission.shape;
    final editing = _scene && !widget.present;
    return RepaintBoundary(
      key: widget.capture,
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, box) {
            final center = box.biggest.center(Offset.zero) + _pan;
            final origin = center + widget.offset * _zoom;
            final pivot = origin + shape.offset * _zoom;
            final r = switch (shape) {
              PdEmissionShapeCircle(:final radius) => radius,
              PdEmissionShapeSphere(:final radius) => radius,
              PdEmissionShapeDirectional(:final radius) => radius,
              _ => s / 2,
            };
            return Listener(
              onPointerSignal: (e) {
                if (e is PointerScrollEvent) {
                  setState(
                    () => _zoom = (_zoom * math.exp(-e.scrollDelta.dy / 600))
                        .clamp(.25, 8),
                  );
                }
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      onPanUpdate: (e) => setState(() => _pan += e.delta),
                      child: ColoredBox(
                        color:
                            _back ??
                            (widget.dark ? _darkBackground : _lightBackground),
                        child: CustomPaint(
                          painter: _Grid(editing && _grid, _checker, center),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: origin.dx - s / 2,
                    top: origin.dy - s / 2,
                    width: s,
                    height: s,
                    child: Transform.scale(
                      scale: _zoom,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanUpdate: (e) =>
                            widget.onMove(widget.offset + e.delta),
                        child: ParticleImage(
                          showShape: editing,
                          controller: widget.controller,
                          particlesData: widget.systems,
                          simulationSpeed: widget.timeScale,
                        ),
                      ),
                    ),
                  ),
                  if (editing) ...[
                    _handle(
                      pivot,
                      Icons.open_with,
                      'Move emitter',
                      (d) => widget.onShape(
                        _copyShape(shape, offset: shape.offset + d / _zoom),
                      ),
                    ),
                    _handle(
                      pivot + Offset(math.max(40, r * _zoom), 0),
                      Icons.unfold_more,
                      'Resize emitter',
                      (d) {
                        final value = math.max(0.0, r + d.dx / _zoom);
                        widget.onShape(
                          shape is PdEmissionShapeCircle ||
                                  shape is PdEmissionShapeSphere ||
                                  shape is PdEmissionShapeDirectional
                              ? _copyShape(shape, radius: value, fitRect: false)
                              : _copyShape(
                                  shape,
                                  scaleX: shape.scaleX + d.dx / 100,
                                  scaleY: shape.scaleY + d.dx / 100,
                                ),
                        );
                      },
                    ),
                    _handle(
                      pivot +
                          Offset.fromDirection(
                            shape.rotation * math.pi / 180 - math.pi / 2,
                            math.max(45, r * _zoom + 22),
                          ),
                      Icons.rotate_right,
                      'Rotate emitter',
                      (d) => widget.onShape(
                        _copyShape(shape, rotation: shape.rotation + d.dx),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _handle(
    Offset p,
    IconData icon,
    String tip,
    ValueChanged<Offset> move,
  ) => Positioned(
    left: p.dx - 11,
    top: p.dy - 11,
    child: Tooltip(
      message: tip,
      child: GestureDetector(
        onPanUpdate: (e) => move(e.delta),
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: _surface,
            border: Border.all(color: _mint),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: _mint, size: 14),
        ),
      ),
    ),
  );
}

class _Grid extends CustomPainter {
  _Grid(this.enabled, this.checker, this.center);
  final bool enabled, checker;
  final Offset center;
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = Colors.white.withAlpha(13);
    if (checker) {
      for (int y = 0; y < s.height; y += 16) {
        for (int x = (y ~/ 16 % 2) * 16; x < s.width; x += 32) {
          c.drawRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 16, 16), p);
        }
      }
    }
    if (!enabled) return;
    for (double x = center.dx % 32; x < s.width; x += 32) {
      c.drawLine(Offset(x, 0), Offset(x, s.height), p);
    }
    for (double y = center.dy % 32; y < s.height; y += 32) {
      c.drawLine(Offset(0, y), Offset(s.width, y), p);
    }
    p.color = _accent.withAlpha(56);
    c.drawLine(Offset(center.dx, 0), Offset(center.dx, s.height), p);
    c.drawLine(Offset(0, center.dy), Offset(s.width, center.dy), p);
  }

  @override
  bool shouldRepaint(_Grid old) =>
      old.enabled != enabled || old.checker != checker || old.center != center;
}

class _Graph extends CustomPainter {
  _Graph(this.values);
  final List<double> values;
  @override
  void paint(Canvas c, Size s) {
    final scale = values.fold<double>(1, math.max);
    final path = Path();
    for (final (i, v) in values.indexed) {
      final y = s.height - v / scale * 24;
      if (i == 0) {
        path.moveTo(0, y);
      } else {
        path.lineTo(i * s.width / 42, y);
      }
    }
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = _mint
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_Graph old) => true;
}

class _Track extends CustomPainter {
  _Track(this.data, this.max, this.t);
  final ParticleData data;
  final double max, t;
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = _line;
    c.drawRect(Offset.zero & s, p);
    final time = data.settings.time;
    final start = time.startDelay.inMicroseconds / 1e6;
    final k = s.width / max;
    c.drawRect(
      Rect.fromLTWH(start * k, 1, time.duration.inMicroseconds / 1e6 * k, 16),
      p..color = _accent.withAlpha(100),
    );
    for (final b in data.emission.bursts) {
      c.drawCircle(
        Offset((start + b.time.inMicroseconds / 1e6) * k, 9),
        4,
        p..color = _mint,
      );
    }
    c.drawLine(Offset(t * k, 0), Offset(t * k, 18), p..color = Colors.white);
  }

  @override
  bool shouldRepaint(_Track old) =>
      data != old.data || max != old.max || t != old.t;
}
