part of particle_studio;

/// Render buffers for one config, refilled on every paint in draw order:
/// one batch per texture (`Canvas.drawRawAtlas`, or textured quads when the
/// config needs non-uniform scale) plus trail ribbons
/// (`Canvas.drawVertices`).
class ParticleDraw {
  _ParticlePlan? _plan;

  /// Sprite textures in configuration order.
  final List<ui.Image> images;

  /// Texture of the trail ribbons (PdTrail.texture); null draws plain
  /// colors.
  final ui.Image? trailImage;
  final List<_SpriteBatch> _batches;
  late _VertexBuilder _trails = _VertexBuilder(
    textured: trailImage != null,
    fade: _plan?.trailFade,
  );
  ui.ImageShader? _trailShader;
  PdTrailTextureMode? _trailShaderMode;

  /// Creates a single-texture batch.
  ParticleDraw({required ui.Image image}) : this.multi([image]);

  /// Creates a batch for each texture and an optional ribbon texture.
  ParticleDraw.multi(this.images, {this.trailImage})
    : _batches = [for (var i = 0; i < images.length; i++) _SpriteBatch()];

  /// First texture in the batch list.
  ui.Image get image => images.first;

  /// Particles written since the last [clear].
  int get count {
    var total = 0;
    for (final batch in _batches) {
      total += batch.count;
    }
    return total;
  }

  /// Trail triangle indices submitted since [clear], including shared vertices.
  int get trailVertexCount => _trails.count;

  /// Resets draw counts while retaining allocated storage.
  void clear() {
    for (final batch in _batches) {
      batch.clear();
    }
    _trails.clear();
  }

  // Drop retained high-water capacities, keeping externally owned textures.
  void _trim() {
    for (var i = 0; i < _batches.length; i++) {
      _batches[i] = _SpriteBatch();
    }
    _trails = _VertexBuilder(
      textured: trailImage != null,
      fade: _plan?.trailFade,
    );
    _trailShader = null;
  }

  /// [cullRect] is in local coordinates. A ribbon can remain visible after
  /// its sprite has left the viewport, so it is processed independently.
  void add(Particle particle, {bool stretched = false, Rect? cullRect}) {
    if (particle.hasTrail) particle._appendTrail(_trails);
    if ((particle.colorValue & 0xff000000) == 0) return;
    if (cullRect != null) {
      // Conservative bounds include rotation, projection and sprite padding.
      final radius = stretched
          ? (particle.drawWidth.abs() + particle.drawHeight.abs()) / 2 + 1
          : (particle._sprite.width + particle._sprite.height) *
                    particle._sprite.scale.abs() /
                    2 +
                1;
      if (!particle.projected3D &&
          (particle.renderX + radius < cullRect.left ||
              particle.renderY + radius < cullRect.top ||
              particle.renderX - radius > cullRect.right ||
              particle.renderY - radius > cullRect.bottom)) {
        return;
      }
    }
    final batch = _batches[min(particle.textureIndex, _batches.length - 1)];
    if (stretched) {
      batch.addQuad(particle);
    } else {
      batch.addSprite(particle);
    }
  }

  void _addOrphanTrail(
    _OrphanTrail trail,
    PdTrail settings,
    double now,
    ParticleEmitter emitter,
  ) {
    _appendRibbon(
      _trails,
      settings,
      trail.points,
      now: now,
      random: trail.random,
      color: trail.color,
      widthScale: trail.widthScale,
      texture: trailImage,
      textureMode: settings.textureMode,
      tileLength: settings.tileLength,
      worldEmitter: settings.worldSpace ? emitter : null,
    );
  }

  ui.Shader? _trailShaderFor(PdTrail? trail) {
    final image = trailImage;
    if (image == null || trail == null) return null;
    if (_trailShader == null || _trailShaderMode != trail.textureMode) {
      _trailShader = ui.ImageShader(
        image,
        trail.textureMode == PdTrailTextureMode.tile
            ? ui.TileMode.repeated
            : ui.TileMode.clamp,
        ui.TileMode.clamp,
        _SpriteBatch._identity,
      );
      _trailShaderMode = trail.textureMode;
    }
    return _trailShader;
  }

  /// Submits the accumulated geometry to the canvas.
  void draw(Canvas canvas, Paint paint, [PdTrail? trail]) {
    _trails.draw(canvas, paint, _trailShaderFor(trail));
    for (var i = 0; i < _batches.length; i++) {
      _batches[i].draw(canvas, images[i], paint);
    }
  }
}

/// Trail points, oldest first, in a ring of typed arrays: appending and
/// dropping the oldest point allocate nothing once grown.
class _TrailBuffer {
  Float64List _x = Float64List(8);
  Float64List _y = Float64List(8);
  Float64List _t = Float64List(8);

  /// Index of the oldest point (capacity is a power of two).
  int _head = 0;
  int length = 0;

  int _at(int i) => (_head + i) & (_x.length - 1);
  double x(int i) => _x[_at(i)];
  double y(int i) => _y[_at(i)];
  double time(int i) => _t[_at(i)];

  void clear() {
    _head = 0;
    length = 0;
  }

  void add(double x, double y, double time) {
    if (length == _x.length) _grow();
    final i = _at(length);
    _x[i] = x;
    _y[i] = y;
    _t[i] = time;
    length++;
  }

  void prepend(double x, double y, double time) {
    if (length == _x.length) _grow();
    _head = (_head - 1) & (_x.length - 1);
    _x[_head] = x;
    _y[_head] = y;
    _t[_head] = time;
    length++;
  }

  /// Drops the points recorded before [oldest] (ms).
  void dropBefore(double oldest) {
    while (length > 0 && _t[_head] < oldest) {
      _head = (_head + 1) & (_x.length - 1);
      length--;
    }
  }

  void _grow() {
    final capacity = _x.length * 2;
    final x = Float64List(capacity);
    final y = Float64List(capacity);
    final t = Float64List(capacity);
    for (var i = 0; i < length; i++) {
      final j = _at(i);
      x[i] = _x[j];
      y[i] = _y[j];
      t[i] = _t[j];
    }
    _x = x;
    _y = y;
    _t = t;
    _head = 0;
  }

  /// A copy ending with the point ([x], [y]) at [time].
  _TrailBuffer copyWithHead(double x, double y, double time) {
    final copy = _TrailBuffer();
    for (var i = 0; i < length; i++) {
      copy.add(this.x(i), this.y(i), this.time(i));
    }
    copy.add(x, y, time);
    return copy;
  }
}

/// A trail left behind by a dead particle (PdTrail.dieWithParticle false),
/// fading out on its own.
class _OrphanTrail {
  _OrphanTrail(this.points, this.random, this.color, this.widthScale);

  final _TrailBuffer points;
  final double random;
  final int color;

  /// Width factor (the particle's size multiplier when sizeAffectsWidth).
  final double widthScale;

  /// Drops expired points; false once nothing is left to draw.
  bool prune(double now, double lifetimeMs) {
    points.dropBefore(now - lifetimeMs);
    return points.length >= 2;
  }
}

/// Writes a trail ribbon through the points (oldest first) and an optional
/// head, with width and color by point age (0 = newest). On a textured
/// builder with a [texture], u runs from the head (0) to the tail, in texels
/// (stretched over the whole ribbon, or repeated every [tileLength] px), and
/// v runs across the width. With a [worldEmitter] (PdTrail.worldSpace) the
/// stored points are root-overlay px, mapped back into its current local
/// space; the head is local already.
void _appendRibbon(
  _VertexBuilder out,
  PdTrail trail,
  _TrailBuffer points, {
  required double now,
  required double random,
  required int color,
  double? headX,
  double? headY,
  double widthScale = 1,
  ui.Image? texture,
  PdTrailTextureMode textureMode = PdTrailTextureMode.stretch,
  double tileLength = 32,
  ParticleEmitter? worldEmitter,
}) {
  final n = points.length;
  final hasHead = headX != null && headY != null;
  final m = hasHead ? n + 1 : n;
  if (m < 2) return;
  final lifetimeMs = trail.lifetime * 1000;
  final image = out.textured ? texture : null;
  final vEnd = image == null ? 0.0 : image.height.toDouble();
  // Keep a rolling window. Transform each point once per pass.
  (double, double) point(int i) {
    if (i == n) return (headX!, headY!);
    final x = points.x(i), y = points.y(i);
    if (worldEmitter == null) return (x, y);
    final dx = x - worldEmitter.globalOrigin.dx,
        dy = y - worldEmitter.globalOrigin.dy;
    return (
      dx * worldEmitter._ga + dy * worldEmitter._gc,
      dx * worldEmitter._gb + dy * worldEmitter._gd,
    );
  }

  var (x, y) = point(0);
  var ax = x, ay = y, total = 0.0;
  if (image != null) {
    var px = x, py = y;
    for (var i = 1; i < m; i++) {
      final (qx, qy) = point(i);
      final dx = qx - px, dy = qy - py;
      total += math.sqrt(dx * dx + dy * dy);
      px = qx;
      py = qy;
    }
  }
  var walked = 0.0;
  final fade = out.fade;
  var page = out.current;

  var prevLx = 0.0, prevLy = 0.0, prevRx = 0.0, prevRy = 0.0;
  var prevColor = 0;
  var prevU = 0.0;
  for (var i = 0; i < m; i++) {
    final time = i < n ? points.time(i) : now;
    final t = lifetimeMs <= 0
        ? 0.0
        : ParticleUtils.clamp01((now - time) / lifetimeMs);
    // Tangent from the neighbours.
    final (bx, by) = i + 1 < m ? point(i + 1) : (x, y);
    var dx = bx - ax;
    var dy = by - ay;
    final length = math.sqrt(dx * dx + dy * dy);
    if (length < 1e-6) {
      dx = 0;
      dy = 1;
    } else {
      dx /= length;
      dy /= length;
    }
    final halfWidth = trail.width.eval(t, random) * widthScale / 2;
    final nx = -dy * halfWidth;
    final ny = dx * halfWidth;
    var pointColor = fade?.at(t) ?? trail.colorOverTrail.eval(t, random);
    if (trail.inheritParticleColor) {
      pointColor = ParticleUtils.multiplyArgb(pointColor, color);
    }
    final lx = x + nx, ly = y + ny, rx = x - nx, ry = y - ny;
    var u = 0.0;
    if (image != null) {
      if (i > 0) {
        final sx = x - ax, sy = y - ay;
        walked += math.sqrt(sx * sx + sy * sy);
      }
      final fromHead = total - walked;
      u = textureMode == PdTrailTextureMode.stretch
          ? (total <= 0 ? 0.0 : fromHead / total) * image.width
          : fromHead / (tileLength <= 0 ? 1.0 : tileLength) * image.width;
    }
    if (i > 0) {
      final continuation = i > 1 && page.roomFor(2);
      if (!continuation) {
        page = out.reserve(4);
        page
          ..add(prevLx, prevLy, prevColor, prevU, 0)
          ..add(prevRx, prevRy, prevColor, prevU, vEnd);
      }
      final base = page.count - 2;
      page
        ..add(lx, ly, pointColor, u, 0)
        ..add(rx, ry, pointColor, u, vEnd)
        ..triangles(base, base + 1, base + 2, base + 1, base + 3, base + 2);
      out.count += 6;
    }
    ax = x;
    ay = y;
    x = bx;
    y = by;
    prevLx = lx;
    prevLy = ly;
    prevRx = rx;
    prevRy = ry;
    prevColor = pointColor;
    prevU = u;
  }
}

class _SpriteBatch {
  static final Float64List _identity = Float64List.fromList([
    1,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    1,
  ]);

  Float32List _transforms = Float32List(0);
  Float32List _rects = Float32List(0);
  Int32List _colors = Int32List(0);
  int _spriteCount = 0;
  Float32List _activeTransforms = Float32List(0);
  Float32List _activeRects = Float32List(0);
  Int32List _activeColors = Int32List(0);
  final _VertexBuilder _quads = _VertexBuilder(textured: true);
  ui.ImageShader? _shader;
  ui.Image? _shaderImage;

  int get count => _spriteCount + _quads.count ~/ 6;

  void clear() {
    _spriteCount = 0;
    _quads.clear();
  }

  void addSprite(Particle particle) {
    if (_spriteCount == _colors.length) _grow();
    final i = _spriteCount * 4;
    _transforms[i] = particle.scos;
    _transforms[i + 1] = particle.ssin;
    _transforms[i + 2] = particle.tx;
    _transforms[i + 3] = particle.ty;
    final sprite = particle._sprite;
    _rects[i] = sprite.left;
    _rects[i + 1] = sprite.top;
    _rects[i + 2] = sprite.left + sprite.width;
    _rects[i + 3] = sprite.top + sprite.height;
    _colors[_spriteCount] = particle.colorValue;
    _spriteCount++;
  }

  /// A quad of the particle's drawn size (non-uniform scale), rotated by its
  /// angle.
  void addQuad(Particle particle) {
    final sprite = particle._sprite;
    final c = particle.projected3D || particle.angle == 0
        ? 1.0
        : math.cos(particle.angle);
    final s = particle.projected3D || particle.angle == 0
        ? 0.0
        : math.sin(particle.angle);
    final hw = particle.drawWidth / 2;
    final hh = particle.drawHeight / 2;
    final cx = particle.renderX;
    final cy = particle.renderY;
    // Half axes: the quad's right side and its "up" side.
    var ax = hw * c, ay = hw * s, bx = hh * s, by = -hh * c;
    if (particle.projected3D) {
      ax = particle.axisAx;
      ay = particle.axisAy;
      bx = particle.axisBx;
      by = particle.axisBy;
    }
    // Corners: top-left, top-right, bottom-right, bottom-left.
    final x0 = cx - ax + bx, y0 = cy - ay + by;
    final x1 = cx + ax + bx, y1 = cy + ay + by;
    final x2 = cx + ax - bx, y2 = cy + ay - by;
    final x3 = cx - ax - bx, y3 = cy - ay - by;
    var l = sprite.left, t = sprite.top;
    var r = sprite.left + sprite.width, b = sprite.top + sprite.height;
    // Flipped particles sample the atlas mirrored.
    if (particle.flipX) (l, r) = (r, l);
    if (particle.flipY) (t, b) = (b, t);
    final color = particle.colorValue;
    final page = _quads.reserve(4);
    final base = page.count;
    page
      ..add(x0, y0, color, l, t)
      ..add(x1, y1, color, r, t)
      ..add(x2, y2, color, r, b)
      ..add(x3, y3, color, l, b)
      ..triangles(base, base + 1, base + 2, base, base + 2, base + 3);
    _quads.count += 6;
  }

  void _grow() {
    final capacity = max(16, _colors.length * 2);
    _activeColors = Int32List(0);
    _transforms = Float32List(capacity * 4)..setAll(0, _transforms);
    _rects = Float32List(capacity * 4)..setAll(0, _rects);
    _colors = Int32List(capacity)..setAll(0, _colors);
  }

  void draw(Canvas canvas, ui.Image image, Paint paint) {
    if (_quads.count > 0) {
      if (!identical(_shaderImage, image)) {
        _shader = ui.ImageShader(
          image,
          ui.TileMode.clamp,
          ui.TileMode.clamp,
          _identity,
        );
        _shaderImage = image;
      }
      _quads.draw(canvas, paint, _shader);
    }
    if (_spriteCount == 0) return;
    // The views share storage with the batch and remain valid until growth.
    if (_activeColors.length != _spriteCount) {
      _activeTransforms = Float32List.sublistView(
        _transforms,
        0,
        _spriteCount * 4,
      );
      _activeRects = Float32List.sublistView(_rects, 0, _spriteCount * 4);
      _activeColors = Int32List.sublistView(_colors, 0, _spriteCount);
    }
    canvas.drawRawAtlas(
      image,
      _activeTransforms,
      _activeRects,
      _activeColors,
      BlendMode.modulate,
      null,
      paint,
    );
  }
}

/// Indexed batches keep the original triangle order, splitting before a
/// 16-bit index would overflow. A split ribbon repeats its last edge.
class _VertexBuilder {
  _VertexBuilder({this.textured = false, this.fade});
  final bool textured;
  final _LinearFade? fade;
  late final _TrailBuffer adjustedTrail = _TrailBuffer();
  int count = 0;
  final List<_MeshPage> _pages = [];
  int _index = 0;
  _MeshPage get current {
    if (_index == _pages.length) _pages.add(_MeshPage(textured));
    return _pages[_index];
  }

  _MeshPage reserve(int vertices) {
    if (!current.roomFor(vertices)) _index++;
    return current;
  }

  void clear() {
    if (count == 0) return;
    for (var i = 0; i <= _index; i++) {
      _pages[i].clear();
    }
    count = 0;
    _index = 0;
  }

  void draw(Canvas canvas, Paint paint, ui.Shader? shader) {
    if (count == 0) return;
    final old = paint.shader;
    paint.shader = shader;
    try {
      for (var i = 0; i <= _index; i++) {
        _pages[i].draw(canvas, paint, shader);
      }
    } finally {
      paint.shader = old;
    }
  }
}

class _MeshPage {
  _MeshPage(this.textured);
  final bool textured;
  bool roomFor(int n) => count + n <= 65534;
  Uint16List _indices = Uint16List(0), _activeIndices = Uint16List(0);
  int _used = 0;

  void triangles(int a, int b, int c, int d, int e, int f) {
    if (_used + 6 > _indices.length) {
      _indices = Uint16List(max(96, _indices.length * 2))..setAll(0, _indices);
      _activeIndices = Uint16List(0);
    }
    _indices[_used++] = a;
    _indices[_used++] = b;
    _indices[_used++] = c;
    _indices[_used++] = d;
    _indices[_used++] = e;
    _indices[_used++] = f;
  }

  Float32List _positions = Float32List(0);
  Float32List _texture = Float32List(0);
  Int32List _colors = Int32List(0);
  int count = 0;
  Float32List _activePositions = Float32List(0);
  Float32List? _activeTexture;
  Int32List _activeColors = Int32List(0);

  void clear() {
    count = 0;
    _used = 0;
  }

  void add(double x, double y, int color, [double u = 0, double v = 0]) {
    if (count == _colors.length) _grow();
    _positions[count * 2] = x;
    _positions[count * 2 + 1] = y;
    if (textured) {
      _texture[count * 2] = u;
      _texture[count * 2 + 1] = v;
    }
    _colors[count] = color;
    count++;
  }

  void _grow() {
    final capacity = max(64, _colors.length * 2);
    _activeColors = Int32List(0);
    _positions = Float32List(capacity * 2)..setAll(0, _positions);
    if (textured) _texture = Float32List(capacity * 2)..setAll(0, _texture);
    _colors = Int32List(capacity)..setAll(0, _colors);
  }

  /// Draws the triangles: vertex colors modulate [shader] when given,
  /// otherwise they are drawn as they are.
  void draw(Canvas canvas, Paint paint, ui.Shader? shader) {
    if (count == 0) return;
    if (_activeColors.length != count) {
      _activePositions = Float32List.sublistView(_positions, 0, count * 2);
      if (textured) {
        _activeTexture = Float32List.sublistView(_texture, 0, count * 2);
      }
      _activeColors = Int32List.sublistView(_colors, 0, count);
    }
    if (_activeIndices.length != _used) {
      _activeIndices = Uint16List.sublistView(_indices, 0, _used);
    }
    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      _activePositions,
      textureCoordinates: _activeTexture,
      colors: _activeColors,
      indices: _activeIndices,
    );
    try {
      canvas.drawVertices(
        vertices,
        shader == null ? BlendMode.dst : BlendMode.modulate,
        paint,
      );
    } finally {
      vertices.dispose();
    }
  }
}
