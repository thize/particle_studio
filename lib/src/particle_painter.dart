part of particle_studio;

/// Draws an emitter's particles: per config, its trails, then its sprites
/// (in spawn order, or reversed for oldest-on-top).
class ParticleImagePainter extends CustomPainter {
  /// Simulation owning the particles being drawn.
  final ParticleEmitter? emitter;

  late final Paint _debugPaint = Paint()
    ..color = const Color(0xff6FFFFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;

  /// Paints by blend mode and filter quality, built once per combination.
  final Map<int, Paint> _paints = {};

  /// Optional viewport in painter coordinates. Defaults to unbounded.
  final Rect? cullRect;

  /// Whether to draw emission outlines.
  final bool? showShape;

  /// Creates a painter that listens to the emitter for repaint requests.
  ParticleImagePainter({
    this.cullRect,
    this.showShape,
    super.repaint,
    required this.emitter,
  });

  Paint _paintFor(PdSettings settings) {
    final blend = settings.blend;
    final quality = settings.renderer.filterQuality;
    return _paints[blend.index * 8 + quality.index] ??= Paint()
      ..filterQuality = quality
      ..isAntiAlias = false
      ..blendMode = switch (blend) {
        ParticleBlend.normal => BlendMode.srcOver,
        ParticleBlend.additive => BlendMode.plus,
        ParticleBlend.multiply => BlendMode.multiply,
        ParticleBlend.screen => BlendMode.screen,
      };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final emitter = this.emitter;
    if (emitter == null) return;
    final controller = emitter.controller;
    if (!controller.collectTimings) {
      _draw(canvas, size, emitter);
      return;
    }
    controller._paintTimer
      ..reset()
      ..start();
    try {
      _draw(canvas, size, emitter);
    } finally {
      controller._paintTimer.stop();
      controller._paintCount++;
    }
  }

  void _draw(Canvas canvas, Size size, ParticleEmitter emitter) {
    final oldestOnTopAll = !emitter.controller.newParticlesAtTop;
    for (final particleData in emitter.drawOrder) {
      final list = emitter.particles[particleData];
      if (list == null) continue;
      final draw = emitter.particlesDraw[particleData];
      if (draw == null) continue;
      if ((showShape ?? ParticleImage.withDebug) &&
          emitter.particlesData.contains(particleData)) {
        final shape = particleData.emission.shape;
        final center = size.center(Offset.zero);
        canvas
          ..save()
          ..translate(center.dx + shape.offset.dx, center.dy + shape.offset.dy)
          ..rotate(shape.rotation * pi / 180)
          ..scale(shape.scaleX, shape.scaleY);
        shape.paint(canvas, Offset.zero, _debugPaint, size);
        canvas.restore();
      }
      final settings = particleData.settings;
      final stretched = settings.usesQuads;
      draw.clear();
      if (oldestOnTopAll ||
          settings.renderer.sortMode == ParticleSortMode.oldestOnTop) {
        for (var i = list.length - 1; i >= 0; i--) {
          final particle = list[i];
          if (!particle.isDead) {
            draw.add(particle, stretched: stretched, cullRect: cullRect);
          }
        }
      } else {
        for (final particle in list) {
          if (!particle.isDead) {
            draw.add(particle, stretched: stretched, cullRect: cullRect);
          }
        }
      }
      final orphans = emitter._orphanTrails[particleData];
      final trail = settings.trail;
      if (orphans != null && trail != null) {
        for (final orphan in orphans) {
          draw._addOrphanTrail(orphan, trail, emitter._nowMs, emitter);
        }
      }
      draw.draw(canvas, _paintFor(settings), settings.trail);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
