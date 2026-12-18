part of 'main.dart';

class _Brand extends StatelessWidget {
  const _Brand();
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const ColoredBox(
        color: _yellow,
        child: CustomPaint(size: Size(74, 82), painter: _Mark()),
      ),
      const SizedBox(height: 14),
      Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            decoration: BoxDecoration(
              color: _yellow,
              border: Border.all(color: Colors.black, width: 3),
            ),
            child: const Text(
              'Particle\nStudio',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.black,
                fontSize: 88,
                fontWeight: FontWeight.w900,
                height: .96,
                letterSpacing: -4,
              ),
            ),
          ),
          for (final x in [-1.0, 0.0, 1.0])
            for (final y in [-1.0, 0.0, 1.0])
              if (x != 0 || y != 0)
                Positioned.fill(
                  child: Align(
                    alignment: Alignment(x, y),
                    child: Transform.translate(
                      offset: Offset(5 * x, 5 * y),
                      child: Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.black, width: 2.5),
                        ),
                      ),
                    ),
                  ),
                ),
          const Positioned(
            bottom: -36,
            right: -36,
            child: CustomPaint(size: Size(39, 40), painter: _Pointer()),
          ),
        ],
      ),
      const SizedBox(height: 34),
    ],
  );
}

class _Mark extends CustomPainter {
  const _Mark();
  @override
  void paint(Canvas canvas, Size size) {
    final mark = Path()
      ..moveTo(0, 41)
      ..lineTo(41, 0)
      ..lineTo(68, 0)
      ..lineTo(14, 55)
      ..close()
      ..moveTo(20, 61)
      ..lineTo(41, 40)
      ..lineTo(68, 40)
      ..lineTo(47, 61)
      ..lineTo(68, 82)
      ..lineTo(41, 82)
      ..close();
    canvas.drawPath(mark, Paint()..color = Colors.black);
  }

  @override
  bool shouldRepaint(_Mark oldDelegate) => false;
}

class _Flask extends CustomPainter {
  const _Flask();
  @override
  void paint(Canvas canvas, Size size) {
    final glass = Path()
      ..moveTo(35, 6)
      ..lineTo(35, 26)
      ..cubicTo(-18, 53, 6, 105, 50, 105)
      ..cubicTo(94, 105, 118, 53, 65, 26)
      ..lineTo(65, 6)
      ..close();
    canvas.drawPath(glass, Paint()..color = const Color(0x446b65c7));
    canvas.save();
    canvas.clipPath(glass);
    final liquid = Path()
      ..moveTo(0, 54)
      ..cubicTo(40, 30, 55, 75, 100, 45)
      ..lineTo(100, 108)
      ..lineTo(0, 108)
      ..close();
    canvas.drawPath(
      liquid,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_mint, Color(0xff6c51ff), Color(0xffc147f7)],
        ).createShader(const Rect.fromLTWH(0, 44, 100, 62)),
    );
    canvas.restore();
    canvas.drawPath(
      glass,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = _purple,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(29, 1, 42, 10),
        const Radius.circular(5),
      ),
      Paint()..color = _purple,
    );
    canvas.drawPath(
      Path()
        ..moveTo(29, 44)
        ..quadraticBezierTo(18, 52, 21, 67),
      Paint()
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 5,
    );
  }

  @override
  bool shouldRepaint(_Flask oldDelegate) => false;
}

// Rebuild only the readout, never the stage, when sampling diagnostics.
class _Meter extends StatefulWidget {
  const _Meter({
    required this.controller,
    required this.count,
    required this.onLoad,
    required this.compact,
  });
  final ParticleController controller;
  final int count;
  final ValueChanged<int> onLoad;
  final bool compact;
  @override
  State<_Meter> createState() => _MeterState();
}

class _MeterState extends State<_Meter> {
  late final Timer timer;
  double? pending;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final value = pending ?? widget.count.toDouble();
    String ms(int us) => (us / 1000).toStringAsFixed(2);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xf014151f),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${c.particleCount} live   ·   Update ${ms(c.updateMicros)} ms   ·   Paint ${ms(c.paintMicros)} ms',
                  style: const TextStyle(color: _mint),
                ),
              ),
              if (!widget.compact)
                const Text(
                  'Latest CPU sample · excludes GPU time',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
              Row(
                children: [
                  Text('${value.round()}'),
                  Expanded(
                    child: Slider(
                      min: 1000,
                      max: 20000,
                      divisions: 19,
                      value: value,
                      label: '${value.round()}',
                      onChanged: (v) => setState(() => pending = v),
                      onChangeEnd: (v) {
                        pending = null;
                        widget.onLoad(v.round());
                      },
                    ),
                  ),
                ],
              ),
              if (!widget.compact)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final n in [5000, 10000, 20000])
                      TextButton(
                        onPressed: () => widget.onLoad(n),
                        child: Text('${n ~/ 1000}k'),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pointer extends CustomPainter {
  const _Pointer();
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(2, 2)
      ..lineTo(13, 36)
      ..lineTo(19, 24)
      ..lineTo(29, 38)
      ..lineTo(35, 34)
      ..lineTo(25, 20)
      ..lineTo(37, 18)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Pointer oldDelegate) => false;
}

// A static foreground layer gives the opening scene a dense bottom edge
// without retaining hundreds of finished particles in the simulation.
class _ConfettiBed extends StatefulWidget {
  const _ConfettiBed();
  @override
  State<_ConfettiBed> createState() => _ConfettiBedState();
}

class _ConfettiBedState extends State<_ConfettiBed> {
  late final texture = ParticleEmitter.loadTexture('assets/celebration.webp');
  @override
  Widget build(BuildContext context) => FutureBuilder<ui.Image>(
    future: texture,
    builder: (_, frame) {
      if (!frame.hasData) return const SizedBox.shrink();
      return RepaintBoundary(
        child: CustomPaint(
          size: Size(double.infinity, MediaQuery.sizeOf(context).height * .13),
          painter: _BedPainter(frame.data!),
        ),
      );
    },
  );
}

class _BedPainter extends CustomPainter {
  const _BedPainter(this.texture);
  final ui.Image texture;
  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(29);
    final paint = Paint()..filterQuality = FilterQuality.low;
    final w = texture.width / 3, h = texture.height / 3;
    final step = size.height * .26;
    for (var row = 0; row < 5; row++) {
      for (double x = -step; x < size.width + step; x += step) {
        final i = random.nextInt(9);
        final side = size.height * (.64 + random.nextDouble() * .52);
        canvas.save();
        canvas.translate(
          x + random.nextDouble() * step,
          size.height * (.24 + row * .21 + random.nextDouble() * .2),
        );
        canvas.rotate(random.nextDouble() * math.pi * 2);
        canvas.drawImageRect(
          texture,
          Rect.fromLTWH((i % 3) * w, (i ~/ 3) * h, w, h),
          Rect.fromCenter(center: Offset.zero, width: side, height: side),
          paint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_BedPainter oldDelegate) => oldDelegate.texture != texture;
}

class _Punch extends StatefulWidget {
  const _Punch(this.trigger, {required this.child, this.counter = false});
  final bool counter;
  final Object trigger;
  final Widget child;
  @override
  State<_Punch> createState() => _PunchState();
}

class _PunchState extends State<_Punch> with SingleTickerProviderStateMixin {
  late final pulse = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.counter ? 100 : 380),
  );
  @override
  void didUpdateWidget(_Punch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger &&
        !MediaQuery.disableAnimationsOf(context)) {
      pulse.forward(from: 0);
    }
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: pulse,
    child: widget.child,
    builder: (_, child) {
      final t = pulse.value;
      if (widget.counter) {
        return Transform.scale(
          key: const ValueKey('counter-bounce'),
          scale: 1 - .2 * (1 - (2 * t - 1).abs()),
          child: child,
        );
      }
      final kick = -math.sin(t * 4 * math.pi) * (1 - t) * (1 - t);
      return Transform.translate(
        offset: Offset(0, -9 * kick),
        child: Transform.rotate(
          angle: .085 * kick,
          child: Transform.scale(
            scaleX: 1 + .16 * kick,
            scaleY: 1 + .24 * kick,
            child: child,
          ),
        ),
      );
    },
  );
}

class _TrailControl extends StatefulWidget {
  const _TrailControl({required this.ratio, required this.onChange});
  final double ratio;
  final ValueChanged<double> onChange;
  @override
  State<_TrailControl> createState() => _TrailControlState();
}

class _TrailControlState extends State<_TrailControl> {
  double? pending;
  @override
  Widget build(BuildContext context) {
    final value = pending ?? widget.ratio;
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xf014151f),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Text('Trails', style: TextStyle(fontSize: 12)),
          Expanded(
            child: Slider(
              key: const ValueKey('coin-trails'),
              activeColor: _gold,
              value: value,
              divisions: 10,
              semanticFormatterCallback: (v) =>
                  '${(v * 100).round()} percent trail chance',
              onChanged: (v) => setState(() => pending = v),
              onChangeEnd: (v) {
                setState(() => pending = null);
                if (v != widget.ratio) widget.onChange(v);
              },
            ),
          ),
          Text(
            '${(value * 100).round()}%',
            style: const TextStyle(color: _gold),
          ),
        ],
      ),
    );
  }
}

class _Stats extends StatefulWidget {
  const _Stats({super.key, required this.controller, required this.compact});
  final ParticleController controller;
  final bool compact;
  @override
  State<_Stats> createState() => _StatsState();
}

class _StatsState extends State<_Stats> {
  Duration? start;
  int frames = 0;
  int? fps;
  int previousPaints = 0, paintedFrames = 0, longest = 0;
  Duration? lastPaint;
  String cadence = 'Paint –/s · Max – ms';
  bool idle = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(sample);
  }

  // Observe existing Flutter frames without driving an extra ticker.
  void sample(Duration now) {
    if (!mounted) return;
    final c = widget.controller;
    final stopped = c.state == ParticleState.killed;
    if (idle != stopped) {
      setState(() => idle = stopped);
    }
    if (start == null || c.isPaused || stopped) {
      start = c.isPaused || stopped ? null : now;
      lastPaint = now;
      previousPaints = c.paintCount;
      paintedFrames = longest = 0;
      frames = 0;
    } else {
      frames++;
      longest = math.max(longest, (now - lastPaint!).inMicroseconds);
      if (previousPaints != c.paintCount) {
        previousPaints = c.paintCount;
        paintedFrames++;
        lastPaint = now;
      }
      final elapsed = (now - start!).inMicroseconds;
      if (elapsed >= 500000) {
        final rate = (frames * 1000000 / elapsed).round();
        start = now;
        frames = 0;
        cadence =
            'Paint ${(paintedFrames * 1000000 / elapsed).round()}/s · Max ${(longest / 1000).toStringAsFixed(1)} ms';
        paintedFrames = longest = 0;
        setState(() => fps = rate);
      }
    }
    WidgetsBinding.instance.addPostFrameCallback(sample);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    String ms(int us) => (us / 1000).toStringAsFixed(2);
    final rate = c.isPaused
        ? 'Paused'
        : idle
        ? 'Idle'
        : '${fps ?? "–"} FPS';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xf014151f),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontFeatures: [ui.FontFeature.tabularFigures()],
        ),
        child: widget.compact
            ? FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$rate · $cadence · ${c.particleCount} live',
                  style: const TextStyle(color: _mint),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rate,
                    style: const TextStyle(
                      color: _mint,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(cadence),
                  Text('Particles  ${c.particleCount}'),
                  Text('Batches  ${c.batches}'),
                  const SizedBox(height: 5),
                  Text('Update  ${ms(c.updateMicros)} ms'),
                  Text('Paint     ${ms(c.paintMicros)} ms'),
                  const Text(
                    'CPU only',
                    style: TextStyle(color: Colors.white60),
                  ),
                ],
              ),
      ),
    );
  }
}
