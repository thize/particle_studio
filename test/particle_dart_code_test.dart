import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:particle_studio/particle_studio.dart';

int _count(String text, String char) => text.split(char).length - 1;

void main() {
  group('toDart', () {
    test('defaults print as bare constructors', () {
      expect(const PdSettings().toDart(), 'PdSettings()');
      expect(const ParticleData().toDart(), 'ParticleData()');
      expect(const PdEmission().toDart(), 'PdEmission()');
    });

    test('a tween omits its linear curve and keeps a named one', () {
      expect(
        PNum.tween(1, 0, curve: Curves.easeOut).toDart(),
        'PNum.tween(1, 0, curve: Curves.easeOut)',
      );
    });

    test('a whole constant drops the trailing .0', () {
      expect(const PNum.constant(2943.0).toDart(), 'PNum.constant(2943)');
    });

    test('a hermite past 70 columns breaks its arguments onto lines', () {
      final value = PNum.hermite([
        PHermiteKey(0, 0, outTangent: 2),
        PHermiteKey(1, 1),
      ], multiplier: 100);
      expect(
        value.toDart(),
        'PNum.hermite(\n'
        '  [PHermiteKey(0, 0, outTangent: 2), PHermiteKey(1, 1)],\n'
        '  multiplier: 100,\n'
        ')',
      );
    });

    test('a solid color writes its ARGB literal', () {
      expect(
        PColor.solid(Color(0xFFFDD561)).toDart(),
        'PColor.solid(Color(0xFFFDD561))',
      );
    });

    test('a duration uses the largest exact unit', () {
      expect(
        PdsTime(duration: Duration(milliseconds: 650)).toDart(),
        'PdsTime(duration: Duration(milliseconds: 650))',
      );
    });

    test('a full preset prints every nested config', () {
      final code = ParticlePresets.confetti(texture: 'a.png').toDart();
      expect(code, contains("PdShapeImage('a.png'"));
      expect(code, contains('PdTileRandomFrame('));
      expect(code, contains('loop: false'));
      expect(code, contains('PdEmissionShapeDirectional('));
      expect(_count(code, '('), _count(code, ')'));
    });
  });

  group('copyWith', () {
    test('replaces one field and leaves the others at their defaults', () {
      final copy = const PdSettings().copyWith(maxParticles: 5);
      expect(copy.maxParticles, 5);
      expect(copy.toDart(), 'PdSettings(maxParticles: 5)');
    });

    test('keeps the untouched emission by identity', () {
      final base = ParticlePresets.sparkleBurst();
      final copy = base.copyWith(settings: const PdSettings(maxParticles: 5));
      expect(identical(copy.emission, base.emission), isTrue);
    });
  });

  test('every preset survives a copyWith() round trip', () {
    final presets = <String, ParticleData>{
      'confetti': ParticlePresets.confetti(texture: 'a.png'),
      'sparkleBurst': ParticlePresets.sparkleBurst(),
      'glowLoop': ParticlePresets.glowLoop(),
    };
    presets.forEach((name, preset) {
      expect(preset.copyWith().toDart(), preset.toDart(), reason: name);
    });
  });
}
