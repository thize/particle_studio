part of 'main.dart';

const _yellow = Color(0xffffd21a);
const _fade = PColor.gradient([Colors.white, Colors.white, Color(0x00ffffff)]);
const _sparkColors = PColor.pick([
  Color(0xffff579c),
  _gold,
  _mint,
  _purple,
  Color(0xff51bfff),
]);
const _coinTrail = PdTrail(
  ratio: 1,
  rearOffset: .52,
  lifetime: .255,
  minVertexDistance: 1,
  width: PNum.keys([PKey(0, 19), PKey(.35, 15), PKey(1, 0)]),
  colorOverTrail: PColor.gradient(
    [
      Color(0xa6ffed94),
      Color(0x66ffbe45),
      Color(0x18ffac28),
      Color(0x00ff9000),
    ],
    stops: [0, .28, .58, 1],
  ),
);
const _coin = 'assets/coin.webp';
const _celebration = 'Confetti Celebration';
const _collect = 'Collect to Target';
const _button = 'Button Feedback';
const _lab = 'Performance Playground';
const _potion = 'Magic Potion';
const _reward = 'Reward Explosion';

List<_Scene> _featured(ParticleData flight) => [
  (
    name: _celebration,
    detail: 'Texture sheets  /  Gravity',
    tint: _yellow,
    systems: [
      for (final foreground in [false, true])
        ParticleData(
          emission: PdEmission(
            ratePerSecond: foreground ? 10 : 42,
            shape: const PdEmissionShapeLine(fitRect: true, rotation: 180),
          ),
          movement: const PdMovement(
            gravity: PNum.constant(95),
            noise: PdMovementNoise(
              strength: PNum.constant(65),
              scrollSpeed: .6,
            ),
          ),
          settings: PdSettings(
            shape: PdShapeImage(
              foreground ? 'assets/ribbons.webp' : 'assets/celebration.webp',
              tile: const PdTileRandomFrame(columns: 3, rows: 3),
            ),
            time: const PdsTime(
              prewarm: true,
              duration: Duration(seconds: 4),
              lifetime: PNum.constant(4),
            ),
            startSize: PSize.uniform(
              foreground ? const PNum.range(50, 82) : const PNum.range(20, 54),
            ),
            startSpeed: const PNum.range(100, 235),
            startRotation: const PNum.range(0, 360),
            angularVelocity: const PNum.range(-170, 170),
          ),
        ),
    ],
  ),
  (
    name: _reward,
    detail: 'Burst  /  Random sprites',
    tint: _gold,
    systems: [
      const ParticleData(
        emission: PdEmission(
          shape: PdEmissionShapeDirectional(angle: 118),
          bursts: [PdBurst(time: Duration.zero, count: 65)],
        ),
        movement: PdMovement(gravity: PNum.constant(850)),
        settings: PdSettings(
          shape: PdShapeRandomImage([
            _coin,
            'assets/star.webp',
            'assets/diamond.webp',
          ]),
          time: PdsTime(
            duration: Duration(milliseconds: 2100),
            lifetime: PNum.range(1.1, 1.8),
          ),
          startSpeed: PNum.range(310, 680),
          startSize: PSize.uniform(PNum.range(22, 46)),
          angularVelocity: PNum.range(-200, 200),
          colorOverLifetime: _fade,
        ),
      ),
      const ParticleData(
        emission: PdEmission(
          bursts: [PdBurst(time: Duration.zero, count: 60)],
          shape: PdEmissionShapePoint(),
        ),
        settings: PdSettings(
          shape: PdShapeImage(_star),
          blend: ParticleBlend.additive,
          time: PdsTime(
            duration: Duration(milliseconds: 2100),
            lifetime: PNum.constant(.6),
          ),
          startSpeed: PNum.range(80, 450),
          startSize: PSize.square(24),
          startColor: PColor.solid(_gold),
          sizeOverLifetime: PNum.tween(1, 0),
        ),
      ),
    ],
  ),
  (
    name: _potion,
    detail: 'Noise  /  Additive light',
    tint: _purple,
    systems: [
      for (final haze in [true, false])
        ParticleData(
          emission: PdEmission(
            ratePerSecond: haze ? 38 : 24,
            shape: const PdEmissionShapeDirectional(angle: 25, radius: 10),
          ),
          movement: const PdMovement(
            noise: PdMovementNoise(
              strength: PNum.constant(95),
              frequency: .8,
              scrollSpeed: 1.5,
            ),
          ),
          settings: PdSettings(
            shape: PdShapeImage(haze ? _glow : _star),
            time: const PdsTime(lifetime: PNum.range(1, 2)),
            blend: ParticleBlend.additive,
            startColor: haze
                ? const PColor.range(Color(0xff341267), Color(0xff043b46))
                : const PColor.pick([_mint, _purple, Colors.white]),
            startSpeed: const PNum.range(80, 155),
            startSize: PSize.uniform(
              haze ? const PNum.range(40, 95) : const PNum.range(10, 26),
            ),
            colorOverLifetime: _fade,
            angularVelocity: const PNum.constant(70),
          ),
        ),
    ],
  ),
  (
    name: 'Fireworks',
    detail: 'Trails  /  Death sub-emitters',
    tint: const Color(0xffff799b),
    systems: [
      for (final (i, color) in [_mint, _purple, _gold].indexed)
        ParticleData(
          emission: const PdEmission(
            ratePerSecond: 1,
            shape: PdEmissionShapeDirectional(angle: 62),
          ),
          settings: PdSettings(
            shape: const PdShapeCircle(),
            startSpeed: const PNum.range(260, 400),
            startSize: const PSize.square(5),
            time: PdsTime(
              startDelay: Duration(milliseconds: i * 333),
              lifetime: const PNum.range(.55, .85),
            ),
            trail: const PdTrail(dieWithParticle: false),
          ),
          subEmitters: PdSubEmitters(
            death: ParticleData(
              emission: const PdEmission(
                shape: PdEmissionShapeCircle(
                  radius: 1,
                  arcMode: PdArcMode.burstSpread,
                ),
                bursts: [PdBurst(time: Duration.zero, count: 54)],
              ),
              movement: const PdMovement(gravity: PNum.constant(130)),
              settings: PdSettings(
                shape: const PdShapeCircle(),
                time: const PdsTime(
                  loop: false,
                  lifetime: PNum.range(.65, 1.25),
                ),
                blend: ParticleBlend.additive,
                startColor: PColor.solid(color),
                startSpeed: const PNum.range(65, 175),
                startSize: const PSize.square(4),
                colorOverLifetime: _fade,
                trail: const PdTrail(lifetime: .22, width: PNum.tween(2, 0)),
              ),
            ),
          ),
        ),
    ],
  ),
  (
    name: _button,
    detail: 'Tap to trigger  /  Burst',
    tint: _mint,
    systems: [
      ParticlePresets.sparkleBurst(
        texture: _star,
        count: 55,
        lifetime: .85,
        speed: 220,
        size: 30,
        color: _mint,
      ),
      ParticlePresets.sparks(count: 25, color: _purple),
    ],
  ),
  (
    name: _collect,
    detail: 'Widget attractor  /  Events',
    tint: _gold,
    systems: [
      flight.copyWith(
        movement: PdMovement(gravity: flight.movement.gravity),
        settings: flight.settings.copyWith(trail: _coinTrail),
        subEmitters: PdSubEmitters(deaths: _coinImpact(32)),
      ),
    ],
  ),
  (
    name: 'Premium Trails',
    detail: 'Arc sweep  /  Ribbon width',
    tint: _mint,
    systems: [
      for (var i = 0; i < 3; i++)
        ParticleData(
          emission: PdEmission(
            ratePerSecond: 13,
            shape: PdEmissionShapeCircle(
              radius: 22,
              arcRotation: 120.0 * i,
              arcSpeed: .31,
              arcMode: PdArcMode.loop,
              radiusThickness: 0,
            ),
          ),
          movement: const PdMovement(vortex: PNum.constant(-136)),
          settings: PdSettings(
            shape: const PdShapeCircle(),
            startColor: PColor.solid([_mint, _purple, _gold][i]),
            startSize: const PSize.square(6),
            time: const PdsTime(lifetime: PNum.constant(1.7)),
            startSpeed: const PNum.constant(100),
            colorOverLifetime: _fade,
            blend: ParticleBlend.additive,
            trail: const PdTrail(
              lifetime: .67,
              minVertexDistance: 1,
              width: PNum.tween(5, 0),
            ),
          ),
        ),
    ],
  ),
  (
    name: _lab,
    detail: 'Live CPU timings',
    tint: _mint,
    systems: [_stress(5000)],
  ),
];

ParticleData _stress(int count) => ParticleData(
  emission: PdEmission(
    shape: const PdEmissionShapeCircle(radius: 145),
    bursts: [PdBurst(time: Duration.zero, count: count)],
  ),
  movement: const PdMovement(vortex: PNum.range(-65, 65)),
  settings: PdSettings(
    randomSeed: 42,
    shape: const PdShapeCircle(),
    maxParticles: count,
    time: const PdsTime(
      duration: Duration(seconds: 30),
      lifetime: PNum.constant(30),
    ),
    startSpeed: const PNum.constant(0),
    startSize: const PSize.uniform(PNum.range(1, 3)),
    startColor: _sparkColors,
  ),
);

const _flakes = ['assets/snow_flake_small.webp', 'assets/snow_flake_big.webp'];

ParticleData _snow(Size size) {
  final w = math.max(1.0, size.width);
  final speed = .26 * w;
  final lifetime = (size.height + 40) / speed;
  return ParticleData(
    emission: PdEmission(
      ratePerSecond: 15 * speed / (size.height + 20),
      shape: PdEmissionShapeLine(
        length: w,
        offset: Offset(0, -size.height / 2 - 10),
      ),
    ),
    movement: PdMovement(
      velocity: PVec2(const PNum.constant(0), PNum.constant(speed)),
    ),
    settings: PdSettings(
      shape: const PdShapeRandomImage(_flakes),
      time: PdsTime(
        prewarm: true,
        duration: Duration(microseconds: (lifetime * 1e6).ceil()),
        lifetime: PNum.constant(lifetime),
      ),
      startSpeed: const PNum.constant(0),
      startSize: PSize.uniform(PNum.range(.004 * w, .026 * w)),
      startColor: const PColor.solid(Colors.white),
    ),
  );
}

// The original portrait layout uses a 1080-wide design and a 0.8 scale
// around each cannon. Keep both emitters in a portrait stage on wide screens.
List<ParticleData> _cannons(Size size) {
  final unit = math.min(size.width, size.height * 9 / 16) / 1080;
  const scale = .8;
  return [
    for (final side in [-1, 1])
      ParticleData(
        emission: PdEmission(
          shape: PdEmissionShapeDirectional(
            angle: 25,
            rotation: -side * 20.0,
            offset: Offset(side * 750 * unit, size.height * .41),
          ),
          bursts: const [PdBurst(time: Duration.zero, count: 100)],
        ),
        movement: const PdMovement(
          gravity: PNum.tween(0, 2943 * scale, curve: Ease.easeOut),
        ),
        settings: PdSettings(
          shape: const PdShapeImage(
            'assets/celebration.webp',
            tile: PdTileRandomFrame(columns: 3, rows: 3),
          ),
          time: const PdsTime(
            loop: false,
            duration: Duration(milliseconds: 300),
            lifetime: PNum.range(3, 5.5),
          ),
          startSpeed: const PNum.range(700 * scale, 1600 * scale),
          speedOverLifetime: const PNum.tween(1, 0, curve: Curves.easeInOut),
          startSize: PSize.square(90 * unit * scale),
          sizeOverLifetime: const PNum.tween(1, 0, curve: Ease.smootherStep),
          startRotation: PNum.constant(-side * 20.0),
          rotationOverLifetime: const PNum.tween(
            0,
            720,
            curve: Curves.easeInOut,
          ),
        ),
      ),
  ];
}

List<ParticleData> _plume() => [
  for (final mist in [true, false])
    ParticleData(
      emission: PdEmission(
        ratePerSecond: mist ? 23 : 12,
        shape: const PdEmissionShapeDirectional(angle: 16, radius: 9),
      ),
      movement: const PdMovement(
        noise: PdMovementNoise(
          strength: PNum.constant(34),
          frequency: .65,
          scrollSpeed: .55,
        ),
      ),
      settings: PdSettings(
        shape: const PdShapeImage('assets/mist.webp'),
        time: const PdsTime(
          prewarm: true,
          duration: Duration(seconds: 4),
          lifetime: PNum.range(2.4, 3.8),
        ),
        startSpeed: const PNum.range(71, 106),
        startSize: PSize.uniform(
          mist ? const PNum.range(62, 94) : const PNum.range(26, 44),
        ),
        sizeOverLifetime: const PNum.tween(.35, 3.4),
        startColor: PColor.solid(
          mist ? const Color(0x308faac4) : const Color(0x36e8f2ff),
        ),
        colorOverLifetime: const PColor.gradient([
          Color(0x00ffffff),
          Colors.white,
          Color(0x88ffffff),
          Color(0x00ffffff),
        ]),
      ),
    ),
];

List<ParticleData> _twinkles() => [
  for (final halo in [true, false])
    ParticleData(
      emission: PdEmission(
        ratePerSecond: halo ? 85 : 32,
        shape: const PdEmissionShapeCircle(radius: 135),
      ),
      settings: PdSettings(
        shape: PdShapeImage(halo ? _glow : _star),
        blend: ParticleBlend.additive,
        time: const PdsTime(
          prewarm: true,
          duration: Duration(seconds: 2),
          lifetime: PNum.range(.48, 1.3),
        ),
        startSize: PSize.uniform(
          halo ? const PNum.range(5, 19) : const PNum.range(16, 68),
        ),
        startSpeed: const PNum.range(4, 24),
        angularVelocity: const PNum.range(-45, 45),
        startColor: halo
            ? const PColor.solid(Color(0xffffbd60))
            : const PColor.pick([Colors.white, _gold, Color(0xffffdf83)]),
        colorOverLifetime: const PColor.gradient([
          Color(0x00ffffff),
          Colors.white,
          Colors.white,
          Color(0x00ffffff),
        ]),
        sizeOverLifetime: const PNum.keys([
          PKey(0, .22, curve: Curves.easeOut),
          PKey(.32, 1),
          PKey(.55, .64),
          PKey(1, .22),
        ]),
      ),
    ),
];

List<ParticleData> _coinImpact(double unit) => [
  _impactGlow(
    unit,
    size: 1.5,
    color: const PColor.solid(Color(0xFFFFE600)),
    count: 1,
    offset: const Offset(-0.03, -0.07),
  ),
  _glints(
    unit,
    texture: 'assets/hit_spark.webp',
    count: 30,
    lifetime: const PNum.range(0.25, 0.3),
    speed: (5.01, 6),
    size: (0.08, 0.15),
    sizeCurve: const PNum.hermite([
      PHermiteKey(0.0, 1.0),
      PHermiteKey(0.9794, 0.6991, inTangent: -0.6892, outTangent: -0.6892),
    ], multiplier: 1.5),
    spin: 1200,
    color: const PColor.solid(Color(0xFFFFEB34)),
    fadeOutFrom: 0.75,
    shape: PdEmissionShapeCircle(
      radius: 0.33 * unit,
      arcSpeed: 1.3,
      offset: const Offset(-0.03, -0.07) * unit,
      randomizeDirection: 0.09,
      randomizePosition: 0.11 * unit,
    ),
    seed: 20,
  ),
];
ParticleData _impactGlow(
  double unit, {
  required double size,
  required PColor color,
  required int count,
  required Offset offset,
}) => ParticleData(
  settings: PdSettings(
    shape: PdShapeImage('assets/hit_dot.webp'),
    time: const PdsTime(
      loop: false,
      duration: Duration(milliseconds: 600),
      lifetime: PNum.constant(0.3),
    ),
    startSpeed: const PNum.constant(0),
    startSize: PSize.uniform(PNum.constant(size * unit)),
    sizeOverLifetime: const PNum.hermite([
      PHermiteKey(0.0, 0.0, inTangent: 2.0, outTangent: 2.0),
      PHermiteKey(1.0, 0.7108, inTangent: -1.942, outTangent: -1.942),
    ]),

    startColor: color,
    colorOverLifetime: PColor.gradient(
      [Colors.white, const Color(0x00ffffff)],
      stops: const [0, 1],
    ),
    blend: ParticleBlend.additive,
    randomSeed: 9,
    renderer: const PdRenderer(filterQuality: FilterQuality.medium),
  ),
  emission: PdEmission(
    bursts: [PdBurst(time: Duration.zero, count: count)],
    shape: PdEmissionShapeCircle(
      radius: 0.0001 * unit,
      offset: offset * unit,
      scaleY: 0,
    ),
  ),
  movement: PdMovement(
    limitVelocity: PdLimitVelocity(limit: PNum.constant(unit), dampen: 0.24),
  ),
);

/// The glints (`Starv1`): flung out of [shape], spinning, braked to one
/// unit a second, fading in fast and out from [fadeOutFrom].
ParticleData _glints(
  double unit, {
  required String texture,
  required int count,
  required PNum lifetime,
  required (double, double) speed,
  required (double, double) size,
  required PNum sizeCurve,
  required double spin,
  required PColor color,
  required double fadeOutFrom,
  required PdEmissionShape shape,
  required int seed,
}) => ParticleData(
  settings: PdSettings(
    shape: PdShapeImage(texture),
    time: PdsTime(
      loop: false,
      duration: const Duration(milliseconds: 500),
      lifetime: lifetime,
    ),
    startSpeed: PNum.range(speed.$1 * unit, speed.$2 * unit),
    startSize: PSize.uniform(PNum.range(size.$1 * unit, size.$2 * unit)),
    sizeOverLifetime: sizeCurve,
    angularVelocity: PNum.range(-spin, spin),
    startColor: color,
    colorOverLifetime: PColor.gradient(
      [
        const Color(0x00ffffff),
        Colors.white,
        Colors.white,
        const Color(0x00ffffff),
      ],
      stops: [0, 0.1353, fadeOutFrom, 1],
    ),
    blend: ParticleBlend.additive,
    randomSeed: seed,
    renderer: const PdRenderer(filterQuality: FilterQuality.medium),
  ),
  emission: PdEmission(
    bursts: [PdBurst(time: Duration.zero, count: count)],
    shape: shape,
  ),
  movement: PdMovement(
    limitVelocity: PdLimitVelocity(limit: PNum.constant(unit), dampen: 0.3),
  ),
);
