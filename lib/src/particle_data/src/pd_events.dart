part of particle_studio;

/// A particle's state handed to the per-particle events.
class ParticleInfo {
  /// The config that spawned it.
  final ParticleData data;

  /// Where it is drawn, inside the ParticleImage (local coordinates).
  final Offset position;

  /// Same point in root-overlay coordinates (the space of
  /// [ParticleFx.rectOf]).
  final Offset globalPosition;

  /// Spawn order within its system, from 0.
  final int index;

  /// Seconds since it was emitted.
  final double age;

  /// Creates a snapshot of a particle at a lifecycle event.
  const ParticleInfo({
    required this.data,
    required this.position,
    required this.globalPosition,
    required this.index,
    required this.age,
  });
}

/// Optional callbacks for particle births and deaths.
class PdEvents {
  /// Called whenever a particle starts.
  final void Function()? onEachParticleStart;

  /// Called when the first particle finishes.
  final void Function()? onFirstParticleFinished;

  /// Called for every finished particle.
  final void Function()? onEachParticleFinished;

  /// Called when the last particle finishes.
  final void Function()? onLastParticleFinished;

  /// Like [onEachParticleStart], with the particle's position.
  final void Function(ParticleInfo particle)? onParticleBirth;

  /// Like [onEachParticleFinished], with where the particle ended.
  final void Function(ParticleInfo particle)? onParticleDeath;

  /// Creates a set of optional lifecycle callbacks.
  const PdEvents({
    this.onEachParticleStart,
    this.onFirstParticleFinished,
    this.onEachParticleFinished,
    this.onLastParticleFinished,
    this.onParticleBirth,
    this.onParticleDeath,
  });

  bool get _hasCallbacks =>
      onEachParticleStart != null ||
      onFirstParticleFinished != null ||
      onEachParticleFinished != null ||
      onLastParticleFinished != null ||
      onParticleBirth != null ||
      onParticleDeath != null;

  /// Dart source that rebuilds this object (only non-default arguments).
  /// Callbacks are not written out: they can't be expressed as source.
  String toDart() => 'PdEvents()';

  /// A copy with the given fields replaced (nullable fields can't be cleared
  /// this way; build a new object for that).
  PdEvents copyWith({
    void Function()? onEachParticleStart,
    void Function()? onFirstParticleFinished,
    void Function()? onEachParticleFinished,
    void Function()? onLastParticleFinished,
    void Function(ParticleInfo particle)? onParticleBirth,
    void Function(ParticleInfo particle)? onParticleDeath,
  }) {
    return PdEvents(
      onEachParticleStart: onEachParticleStart ?? this.onEachParticleStart,
      onFirstParticleFinished:
          onFirstParticleFinished ?? this.onFirstParticleFinished,
      onEachParticleFinished:
          onEachParticleFinished ?? this.onEachParticleFinished,
      onLastParticleFinished:
          onLastParticleFinished ?? this.onLastParticleFinished,
      onParticleBirth: onParticleBirth ?? this.onParticleBirth,
      onParticleDeath: onParticleDeath ?? this.onParticleDeath,
    );
  }
}
