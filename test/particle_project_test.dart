import 'package:flutter_test/flutter_test.dart';
import 'package:particle_studio/particle_editor.dart';
import 'package:particle_studio/particle_studio.dart';

void main() {
  test('Versioned project round trips catalog and nested emitters', () {
    final systems = [
      for (final p in ParticlePresets.catalog.values) p(),
      ParticleData(
        settings: const PdSettings(
          trail: PdTrail(rearOffset: .52, minLength: 34),
        ),
        movement: const PdMovement(
          attractor: PdMovementAttractor.fixed(
            Offset(20, 32),
            lerp: PNum.tween(0, 1),
          ),
          noise: PdMovementNoise(remap: PNum.tween(-1, 1)),
        ),
        subEmitters: PdSubEmitters(
          births: [ParticlePresets.snow(), ParticlePresets.sparks()],
          deaths: [ParticlePresets.smoke()],
        ),
      ),
    ];
    final json = ParticleProject.encode(systems);
    final restored = ParticleProject.decode(json);
    expect(restored.map((d) => d.toDart()), systems.map((d) => d.toDart()));
    expect(ParticleProject.encode(restored), json);
  });
  test('Reject unknown project formats', () {
    for (final s in [
      '{}',
      '{"version":2}',
      '{"version":1,"systems":[]}',
      'bad',
    ]) {
      expect(() => ParticleProject.decode(s), throwsFormatException);
    }
  });
}
