part of particle_studio;

/// One particle system (Unity's Particle System modules). Immutable; can be
/// `const` unless it holds an attractor or event callbacks.
class ParticleData {
  /// Lifetime, appearance and rendering options.
  final PdSettings settings;

  /// Spawn schedule and placement.
  final PdEmission emission;

  /// Forces and velocity applied after spawning.
  final PdMovement movement;

  /// Lifecycle callbacks for this system.
  final PdEvents events;

  /// Systems spawned where its particles are born or die.
  final PdSubEmitters subEmitters;

  /// Creates a system from independent simulation and rendering modules.
  const ParticleData({
    this.settings = const PdSettings(),
    this.emission = const PdEmission(),
    this.movement = const PdMovement(),
    this.events = const PdEvents(),
    this.subEmitters = const PdSubEmitters(),
  });

  // Intentionally using identity-based equality/hashCode (the default from
  // Object): this class is the key of several Map<ParticleData, ...> in
  // ParticleEmitter, and two different configs must never share state even
  // when their values are equal.
  //
  // Identical `const` configs are canonicalized into one instance, so the
  // same const config listed twice in one ParticleImage shares its state.

  /// Dart source that rebuilds this object (only non-default arguments).
  /// Event callbacks can't be written as source and are left out with a
  /// comment.
  String toDart() {
    const d = ParticleData();
    return _dCall('ParticleData', [
      _named('settings', settings.toDart(), d.settings.toDart()),
      _named('emission', emission.toDart(), d.emission.toDart()),
      _named('movement', movement.toDart(), d.movement.toDart()),
      if (events._hasCallbacks)
        _Arg.comment('events: callbacks are not exported'),
      _named('subEmitters', subEmitters.toDart(), d.subEmitters.toDart()),
    ]);
  }

  /// A copy with the given fields replaced (nullable fields can't be cleared
  /// this way; build a new object for that).
  ParticleData copyWith({
    PdSettings? settings,
    PdEmission? emission,
    PdMovement? movement,
    PdEvents? events,
    PdSubEmitters? subEmitters,
  }) {
    return ParticleData(
      settings: settings ?? this.settings,
      emission: emission ?? this.emission,
      movement: movement ?? this.movement,
      events: events ?? this.events,
      subEmitters: subEmitters ?? this.subEmitters,
    );
  }
}
