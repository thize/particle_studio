part of particle_studio;

/// Ready-made effects to start from: use them as they are, or copy a body
/// and tweak it.
abstract final class ParticlePresets {
  /// Confetti shot upward in a cone, spinning and falling with gravity.
  /// [texture] is a sprite sheet of [columns] x [rows] pieces (one random
  /// piece per particle).
  static ParticleData confetti({
    required String texture,
    int columns = 3,
    int rows = 3,
    int count = 100,
    double spread = 25,
    PdEvents events = const PdEvents(),
  }) {
    return ParticleData(
      movement: const PdMovement(
        gravity: PNum.tween(0, 2943, curve: Ease.easeOut),
      ),
      emission: PdEmission(
        shape: PdEmissionShapeDirectional(angle: spread),
        bursts: [PdBurst(time: Duration.zero, count: count)],
      ),
      settings: PdSettings(
        shape: PdShapeImage(
          texture,
          tile: PdTileRandomFrame(columns: columns, rows: rows),
        ),
        rotationOverLifetime: const PNum.tween(0, 720, curve: Curves.easeInOut),
        time: const PdsTime(
          loop: false,
          duration: Duration(milliseconds: 300),
          lifetime: PNum.range(3, 5.5),
        ),
        startSpeed: const PNum.range(700, 1600),
        speedOverLifetime: const PNum.tween(1, 0, curve: Curves.easeInOut),
        startSize: const PSize.square(33.5),
        sizeOverLifetime: const PNum.tween(1, 0, curve: Ease.smootherStep),
      ),
      events: events,
    );
  }

  /// Radial burst of glowing sparks that shrink and fade (additive).
  static ParticleData sparkleBurst({
    String? texture,
    Color color = const Color(0xFFFDD561),
    int count = 25,
    double radius = 11,
    double speed = 80,
    double size = 22,
    double lifetime = 0.35,
    PdEvents events = const PdEvents(),
  }) {
    return ParticleData(
      emission: PdEmission(
        shape: PdEmissionShapeCircle(radius: radius),
        bursts: [PdBurst(time: Duration.zero, count: count)],
      ),
      settings: PdSettings(
        shape: texture == null ? const PdShapeCircle() : PdShapeImage(texture),
        time: PdsTime(
          loop: false,
          duration: const Duration(milliseconds: 100),
          lifetime: PNum.range(lifetime * 0.7, lifetime),
        ),
        startSpeed: PNum.range(speed * 0.5, speed),
        speedOverLifetime: const PNum.tween(1, 0.2, curve: Curves.easeOut),
        startSize: PSize.uniform(PNum.range(size * 0.6, size)),
        sizeOverLifetime: const PNum.tween(1, 0, curve: Curves.easeIn),
        startRotation: const PNum.range(0, 360),
        startColor: PColor.solid(color),
        colorOverLifetime: const PColor.gradient([
          Color(0xFFFFFFFF),
          Color(0x00FFFFFF),
        ], curve: Curves.easeIn),
        blend: ParticleBlend.additive,
      ),
      events: events,
    );
  }

  /// Soft looping glow around the emitter (badges, rewards). Runs until the
  /// controller stops it.
  static ParticleData glowLoop({
    String? texture,
    Color color = const Color(0xFFFFF3B0),
    double radius = 30,
    double ratePerSecond = 12,
    double size = 18,
  }) {
    return ParticleData(
      emission: PdEmission(
        ratePerSecond: ratePerSecond,
        // radiusThickness: 0 emits on the ring itself.
        shape: PdEmissionShapeCircle(radius: radius, radiusThickness: 0),
      ),
      settings: PdSettings(
        shape: texture == null ? const PdShapeCircle() : PdShapeImage(texture),
        time: const PdsTime(
          loop: true,
          duration: Duration(seconds: 1),
          lifetime: PNum.range(0.8, 1.4),
        ),
        startSpeed: const PNum.range(5, 20),
        startSize: PSize.uniform(PNum.range(size * 0.5, size)),
        sizeOverLifetime: const PNum.keys([
          PKey(0, 0, curve: Curves.easeOut),
          PKey(0.4, 1, curve: Curves.easeIn),
          PKey(1, 0),
        ]),
        startColor: PColor.solid(color),
        colorOverLifetime: const PColor.gradient([
          Color(0x00FFFFFF),
          Color(0xFFFFFFFF),
          Color(0x00FFFFFF),
        ]),
        blend: ParticleBlend.additive,
      ),
    );
  }

  /// Items flying from the emitter into [target] (coins or stars into a
  /// counter): one every [interval], arcing with gravity before homing in,
  /// popping in size on the way.
  static ParticleData flyToTarget({
    required BuildContext context,
    required GlobalKey target,
    required String texture,
    PdTile? tile,
    int count = 10,
    Duration interval = const Duration(milliseconds: 100),
    double size = 37,
    double lifetime = 0.7,
    PdEvents events = const PdEvents(),
  }) {
    return ParticleData(
      movement: PdMovement(
        // px/s²: falls first, then lifts toward the target.
        gravity: const PNum.tween(47.09, -70.63, curve: Ease.easeInQuad),
        attractor: PdMovementAttractor(
          context: context,
          targetKey: target,
          lerp: const PNum.tween(
            0,
            1,
            curve: Interval(
              0.2,
              1.0,
              curve: EaseCurve(EaseType.easeIn, power: 3.5),
            ),
          ),
        ),
      ),
      emission: PdEmission(
        shape: const PdEmissionShapeLine(length: 100),
        bursts: [
          for (var i = 0; i < count; i++) PdBurst(time: interval * i, count: 1),
        ],
      ),
      settings: PdSettings(
        shape: PdShapeImage(texture, tile: tile),
        time: PdsTime(
          loop: false,
          lifetime: PNum.constant(lifetime),
          duration: interval * count,
        ),
        startSpeed: const PNum.range(50, 150),
        speedOverLifetime: const PNum.tween(0, 1, curve: Ease.easeInOut),
        startSize: PSize.square(size),
        // Starts at 40%, pops to ~150%, then settles at 100%.
        sizeOverLifetime: const PNum.keys([
          PKey(0, 0.4, curve: Ease.easeOut),
          PKey(0.15, 1.498, curve: Ease.easeIn),
          PKey(1, 1),
        ]),
      ),
      events: events,
    );
  }

  /// Editor "Sparkle": a small burst of additive sparkles that spin and
  /// shrink.
  static ParticleData sparkle({
    Color color = const Color(0xFFFDD561),
    int count = 25,
  }) {
    return ParticleData(
      emission: PdEmission(
        shape: PdEmissionShapeCircle(radius: 10),
        bursts: [PdBurst(time: Duration.zero, count: count)],
      ),
      settings: PdSettings(
        shape: const PdShapeCircle(),
        time: const PdsTime(
          loop: false,
          duration: Duration(milliseconds: 100),
          lifetime: PNum.range(0.25, 0.35),
        ),
        startSpeed: const PNum.range(40, 80),
        speedOverLifetime: const PNum.tween(1, 0.2),
        startSize: PSize.uniform(PNum.range(13, 22)),
        sizeOverLifetime: const PNum.tween(1, 0),
        startRotation: const PNum.range(0, 360),
        startColor: PColor.solid(color),
        colorOverLifetime: PColor.gradient([
          const Color(0xFFFFFFFF),
          const Color(0x00FFFFFF),
        ]),
        blend: ParticleBlend.additive,
      ),
    );
  }

  /// Editor "Sparks": a short burst of stretched, additive sparks that fall
  /// with gravity.
  static ParticleData sparks({
    Color color = const Color(0xFFFF9F1C),
    int count = 40,
  }) {
    return ParticleData(
      emission: PdEmission(
        shape: PdEmissionShapeDirectional(angle: 70),
        bursts: [PdBurst(time: Duration.zero, count: count)],
      ),
      movement: const PdMovement(gravity: PNum.constant(900)),
      settings: PdSettings(
        shape: const PdShapeCircle(),
        time: const PdsTime(
          loop: false,
          duration: Duration(milliseconds: 100),
          lifetime: PNum.range(0.6, 1),
        ),
        startSpeed: const PNum.range(300, 600),
        startSize: PSize.uniform(PNum.range(4, 6)),
        startColor: PColor.solid(color),
        colorOverLifetime: PColor.gradient([
          const Color(0xFFFFFFFF),
          const Color(0x00FFFFFF),
        ]),
        blend: ParticleBlend.additive,
        renderer: PdRenderer(stretch: PdStretch(speedScale: 0.05)),
      ),
    );
  }

  /// Editor "Fountain": a continuous upward jet of [color] droplets that arc
  /// down with gravity and fade.
  static ParticleData fountain({
    Color color = const Color(0xFF4DA6FF),
    double ratePerSecond = 60,
  }) {
    return ParticleData(
      emission: PdEmission(
        ratePerSecond: ratePerSecond,
        shape: PdEmissionShapeDirectional(angle: 30),
      ),
      movement: const PdMovement(gravity: PNum.constant(900)),
      settings: PdSettings(
        shape: const PdShapeCircle(),
        time: const PdsTime(
          loop: true,
          duration: Duration(milliseconds: 2000),
          lifetime: PNum.range(1.2, 1.8),
        ),
        startSpeed: const PNum.range(400, 600),
        startSize: PSize.uniform(PNum.range(8, 14)),
        sizeOverLifetime: const PNum.tween(1, 0.3),
        startColor: PColor.solid(color),
        colorOverLifetime: PColor.gradient([
          const Color(0xFFFFFFFF),
          const Color(0x66FFFFFF),
        ]),
      ),
    );
  }

  /// Editor "Snow": soft flakes drifting down across a wide line, swaying
  /// with noise. Runs until the controller stops it.
  static ParticleData snow({double ratePerSecond = 15}) {
    return ParticleData(
      emission: PdEmission(
        ratePerSecond: ratePerSecond,
        shape: PdEmissionShapeLine(length: 300),
      ),
      movement: PdMovement(
        gravity: const PNum.constant(40),
        noise: PdMovementNoise(
          strength: const PNum.constant(25),
          frequency: 0.5,
        ),
      ),
      settings: PdSettings(
        shape: const PdShapeCircle(),
        time: const PdsTime(
          loop: true,
          duration: Duration(milliseconds: 5000),
          lifetime: PNum.range(4, 6),
        ),
        startSpeed: const PNum.range(0, 10),
        startSize: PSize.uniform(PNum.range(4, 10)),
        colorOverLifetime: PColor.gradient([
          const Color(0xFFFFFFFF),
          const Color(0x80FFFFFF),
        ]),
      ),
    );
  }

  /// Editor "Smoke": slow, growing puffs of [color] with noise, looping
  /// until the controller stops it.
  static ParticleData smoke({
    Color color = const Color(0xFF9E9E9E),
    double ratePerSecond = 20,
  }) {
    return ParticleData(
      emission: PdEmission(
        ratePerSecond: ratePerSecond,
        shape: PdEmissionShapeCircle(radius: 20),
      ),
      movement: PdMovement(
        noise: PdMovementNoise(
          strength: const PNum.constant(20),
          frequency: 0.6,
        ),
      ),
      settings: PdSettings(
        shape: const PdShapeCircle(),
        time: const PdsTime(
          loop: true,
          duration: Duration(milliseconds: 2000),
          lifetime: PNum.range(1.5, 2.5),
        ),
        startSpeed: const PNum.range(10, 30),
        startSize: PSize.uniform(PNum.range(20, 40)),
        sizeOverLifetime: const PNum.tween(1, 2.5),
        startColor: PColor.solid(color),
        colorOverLifetime: PColor.gradient([
          const Color(0xFFFFFFFF),
          const Color(0x00FFFFFF),
        ]),
      ),
    );
  }

  /// Every preset that needs no arguments, by name (for editors and
  /// previews).
  static Map<String, ParticleData Function()> get catalog => {
    'sparkleBurst': sparkleBurst,
    'glowLoop': glowLoop,
    'sparkle': sparkle,
    'sparks': sparks,
    'fountain': fountain,
    'snow': snow,
    'smoke': smoke,
  };
}
