part of particle_studio;

/// How a trail texture runs along the ribbon.
enum PdTrailTextureMode {
  /// Once over the whole trail.
  stretch,

  /// Repeated every [PdTrail.tileLength] px.
  tile,
}

/// Ribbons behind particles (Unity's Trails module), drawn under them.
class PdTrail {
  /// Fraction of particles (0..1) that get a trail.
  final double ratio;

  /// How long each trail point lives, in seconds.
  final double lifetime;

  /// Minimum distance in px between recorded points.
  final double minVertexDistance;

  /// Shift the live ribbon behind the sprite along its direction of motion.
  /// A value of 1 anchors it one sprite radius back (half the larger side).
  final double rearOffset;

  /// Minimum visible length in logical pixels for a moving particle.
  /// Short paths start as a tapered segment and blend into recorded history.
  /// Detached trails use only the recorded points.
  final double minLength;

  /// Width in px along the trail (t = 0 at the particle, 1 at the tail).
  final PNum width;

  /// Color along the trail (t = 0 at the particle), multiplied by the
  /// particle's color when [inheritParticleColor].
  final PColor colorOverTrail;

  /// Whether the particle tint multiplies the ribbon color.
  final bool inheritParticleColor;

  /// false keeps the trail fading out on its own after its particle dies.
  final bool dieWithParticle;

  /// Texture along the ribbon (Unity's trail material); null draws plain
  /// colors. Its u runs from the particle (0) to the tail, its v across the
  /// width.
  final String? texture;

  /// How the texture stretches or repeats along the ribbon.
  final PdTrailTextureMode textureMode;

  /// Length of one repeat in px, for [PdTrailTextureMode.tile].
  final double tileLength;

  /// Multiplies the width by the particle's current size multiplier (size
  /// over lifetime, by speed, noise).
  final bool sizeAffectsWidth;

  /// Unity's Trails "World Space": points stay where they were recorded
  /// when the widget moves (a trail behind a moving emitter, like a
  /// TrailRenderer), instead of moving with it.
  final bool worldSpace;

  /// Creates a ribbon with configurable width, color and persistence.
  const PdTrail({
    this.ratio = 1,
    this.lifetime = 0.3,
    this.minVertexDistance = 4,
    this.rearOffset = 0,
    this.minLength = 0,
    this.width = const PNum.tween(6, 0),
    this.colorOverTrail = const PColor.gradient([
      Color(0xFFFFFFFF),
      Color(0x00FFFFFF),
    ]),
    this.inheritParticleColor = true,
    this.dieWithParticle = true,
    this.texture,
    this.textureMode = PdTrailTextureMode.stretch,
    this.tileLength = 32,
    this.sizeAffectsWidth = false,
    this.worldSpace = false,
  }) : assert(rearOffset >= 0),
       assert(minLength >= 0),
       assert(ratio >= 0 && ratio <= 1);

  /// Dart source that rebuilds this object (only non-default arguments).
  String toDart() {
    const d = PdTrail();
    final tex = texture;
    return _dCall('PdTrail', [
      _named('ratio', _dDouble(ratio), _dDouble(d.ratio)),
      _named('lifetime', _dDouble(lifetime), _dDouble(d.lifetime)),
      _named(
        'minVertexDistance',
        _dDouble(minVertexDistance),
        _dDouble(d.minVertexDistance),
      ),
      _named('rearOffset', _dDouble(rearOffset), _dDouble(d.rearOffset)),
      _named('minLength', _dDouble(minLength), _dDouble(d.minLength)),
      _named('width', width.toDart(), d.width.toDart()),
      _named(
        'colorOverTrail',
        colorOverTrail.toDart(),
        d.colorOverTrail.toDart(),
      ),
      _named(
        'inheritParticleColor',
        '$inheritParticleColor',
        '${d.inheritParticleColor}',
      ),
      _named('dieWithParticle', '$dieWithParticle', '${d.dieWithParticle}'),
      _Arg.named('texture', tex == null ? null : _dString(tex)),
      _named('textureMode', _dEnum(textureMode), _dEnum(d.textureMode)),
      _named('tileLength', _dDouble(tileLength), _dDouble(d.tileLength)),
      _named('sizeAffectsWidth', '$sizeAffectsWidth', '${d.sizeAffectsWidth}'),
      _named('worldSpace', '$worldSpace', '${d.worldSpace}'),
    ]);
  }

  /// A copy with the given fields replaced (nullable fields can't be cleared
  /// this way; build a new object for that).
  PdTrail copyWith({
    double? ratio,
    double? lifetime,
    double? minVertexDistance,
    double? rearOffset,
    double? minLength,
    PNum? width,
    PColor? colorOverTrail,
    bool? inheritParticleColor,
    bool? dieWithParticle,
    String? texture,
    PdTrailTextureMode? textureMode,
    double? tileLength,
    bool? sizeAffectsWidth,
    bool? worldSpace,
  }) {
    return PdTrail(
      ratio: ratio ?? this.ratio,
      lifetime: lifetime ?? this.lifetime,
      minVertexDistance: minVertexDistance ?? this.minVertexDistance,
      rearOffset: rearOffset ?? this.rearOffset,
      minLength: minLength ?? this.minLength,
      width: width ?? this.width,
      colorOverTrail: colorOverTrail ?? this.colorOverTrail,
      inheritParticleColor: inheritParticleColor ?? this.inheritParticleColor,
      dieWithParticle: dieWithParticle ?? this.dieWithParticle,
      texture: texture ?? this.texture,
      textureMode: textureMode ?? this.textureMode,
      tileLength: tileLength ?? this.tileLength,
      sizeAffectsWidth: sizeAffectsWidth ?? this.sizeAffectsWidth,
      worldSpace: worldSpace ?? this.worldSpace,
    );
  }
}
