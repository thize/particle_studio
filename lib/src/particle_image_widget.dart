part of particle_studio;

/// Renders particle systems ([particlesData]) inside its layout box. The
/// box only positions and sizes the emission; particles can be drawn
/// outside it.
class ParticleImage extends StatefulWidget {
  /// Systems played together in the same coordinate space.
  final List<ParticleData> particlesData;

  /// Playback controls for the attached effect.
  final ParticleController? controller;

  /// Rotation of the whole effect, in degrees.
  final double rotation;

  /// Time scale of the simulation (Unity's `simulationSpeed`).
  final double simulationSpeed;

  /// Optional local viewport for sprite culling. The widget's own box is
  /// not a clip: particles can travel beyond it. Trails are never culled.
  final Rect? cullRect;

  /// Override global outlines for this widget only.
  final bool? showShape;

  /// Default visibility of emission outlines when [showShape] is null.
  static bool withDebug = false;

  static double _emissionScale = 1.0;

  /// Global emission multiplier, 0..1 (default 1), for low-end devices. It
  /// scales every system's `ratePerSecond` and `rateOverDistance`, its burst
  /// counts, `rateOverDuration` and `maxParticles` while emitting. Values are
  /// clamped; at 1 the emitter behaves exactly as without the knob. Counts
  /// go through [scaledEmissionCount] (never below 1 when the original is).
  /// Set it before the effects start; running systems pick it up on their
  /// next emission tick.
  static double get emissionScale => _emissionScale;

  static set emissionScale(double value) {
    _emissionScale = value.isNaN ? 1.0 : value.clamp(0.0, 1.0).toDouble();
  }

  /// [count] multiplied by [scale] (clamped to 0..1) and rounded. Zero or
  /// negative counts and a scale of 1 return [count] unchanged; a positive
  /// count never scales below 1.
  static int scaledEmissionCount(int count, double scale) {
    final s = scale.isNaN ? 1.0 : scale.clamp(0.0, 1.0).toDouble();
    if (count <= 0 || s >= 1) return count;
    final scaled = (count * s).round();
    return scaled < 1 ? 1 : scaled;
  }

  /// Creates a widget that plays the supplied systems together.
  const ParticleImage({
    required this.particlesData,
    super.key,
    this.rotation = 0.0,
    this.simulationSpeed = 1.0,
    this.showShape,
    this.cullRect,
    this.controller,
  });

  @override
  State<ParticleImage> createState() => _ParticleImageState();
}

class _ParticleImageState extends State<ParticleImage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  ParticleImagePainter? _painter;
  @override
  void didHaveMemoryPressure() => _emitter.trimMemory();
  final GlobalKey _paintKey = GlobalKey();
  late ParticleController _controller;
  late final ParticleEmitter _emitter;
  late final Ticker _ticker;
  ParticleState? _appliedState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = widget.controller ?? ParticleController();
    _controller._host = this;
    _emitter =
        ParticleEmitter(
            controller: _controller,
            particlesData: widget.particlesData,
            widgetRotation: widget.rotation,
            simulationSpeed: widget.simulationSpeed,
          )
          ..toLocal = _toLocal
          ..toGlobal = _toGlobal;
    _ticker = createTicker((elapsed) {
      if (!_controller.collectTimings) {
        _emitter.onTick(elapsed);
        return;
      }
      _controller._updateTimer
        ..reset()
        ..start();
      try {
        _emitter.onTick(elapsed);
      } finally {
        _controller._updateTimer.stop();
        _controller._ticks++;
      }
    });
    _controller.addListener(_controllerListener);
    _controller.onInit();
    _applyTickerByController();
  }

  @override
  void didUpdateWidget(covariant ParticleImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showShape != oldWidget.showShape ||
        widget.cullRect != oldWidget.cullRect) {
      _painter = null;
    }
    // Callers usually pass a list literal, so compare the contents: a plain
    // rebuild must not touch the running emission.
    if (!listEquals(widget.particlesData, oldWidget.particlesData)) {
      _emitter.onChangeParticlesData(widget.particlesData);
    }
    _emitter
      ..simulationSpeed = widget.simulationSpeed
      ..widgetRotation = widget.rotation;
    if (!identical(widget.controller, oldWidget.controller)) {
      _controller.removeListener(_controllerListener);
      if (identical(_controller._host, this)) _controller._host = null;
      _controller = widget.controller ?? ParticleController();
      _controller._host = this;
      _emitter.controller = _controller;
      _controller.addListener(_controllerListener);
      _controller.onInit();
      _applyTickerByController();
    }
  }

  void _controllerListener() {
    if (!mounted) return;
    _applyTickerByController();
  }

  void _applyTickerByController() {
    switch (_controller.state) {
      case ParticleState.killed:
        if (_ticker.isActive) {
          _ticker.stop();
          _emitter.kill();
        }
      case ParticleState.running:
        if (!_ticker.isActive) {
          _emitter.init();
          _ticker.start();
        } else if (_appliedState == ParticleState.ended) {
          _emitter.restartEmission();
        }
      case ParticleState.ended:
        break;
    }
    _appliedState = _controller.state;
    final paused = _controller.isPaused;
    if (paused != _ticker.muted) {
      if (!paused) _emitter.resyncClock();
      _ticker.muted = paused;
    }
  }

  void _emit(int count, Offset? at, ParticleData? data) {
    if (!_ticker.isActive) {
      // Stopped: play only these particles, then end again.
      _emitter.init();
      _ticker.start();
      _controller.stop();
    }
    _emitter.emit(count, at: at, data: data);
  }

  void _simulate(Duration time, bool restart) {
    if (_controller.state != ParticleState.running) _controller.start();
    _emitter.simulate(time.inMicroseconds / 1000, restart: restart);
  }

  RenderObject? get _overlayBox {
    final box = Overlay.maybeOf(
      context,
      rootOverlay: true,
    )?.context.findRenderObject();
    return box != null && box.attached ? box : null;
  }

  RenderBox? get _paintBox {
    final box = _paintKey.currentContext?.findRenderObject();
    return box is RenderBox && box.attached && box.hasSize ? box : null;
  }

  /// Root-overlay point -> the particles' local space (the CustomPaint),
  /// honoring any rotation/scale between them.
  Offset _toLocal(Offset rootOverlayPoint) {
    final box = _paintBox;
    if (box == null) return rootOverlayPoint - _emitter.position;
    return box.globalToLocal(rootOverlayPoint, ancestor: _overlayBox);
  }

  Offset _toGlobal(Offset localPoint) {
    final box = _paintBox;
    if (box == null) return localPoint + _emitter.position;
    return box.localToGlobal(localPoint, ancestor: _overlayBox);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        _emitter.size = size.isFinite ? size : Size.zero;
        return RepaintBoundary(
          child: IgnorePointer(
            child: Transform.rotate(
              angle: ParticleUtils.toRadians(widget.rotation),
              child: CustomPaint(
                key: _paintKey,
                willChange: true,
                painter: _painter ??= ParticleImagePainter(
                  cullRect: widget.cullRect,
                  emitter: _emitter,
                  showShape: widget.showShape,
                  repaint: _emitter.notifier,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _controller.removeListener(_controllerListener);
    if (identical(_controller._host, this)) _controller._host = null;
    _emitter.dispose();
    super.dispose();
  }
}
