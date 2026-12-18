import 'package:flutter_test/flutter_test.dart';
import 'package:particle_studio/particle_studio.dart';

void main() {
  tearDown(() => ParticleImage.emissionScale = 1.0);

  group('ParticleImage.scaledEmissionCount', () {
    test('scale 1 returns the count unchanged', () {
      for (final count in [0, 1, 2, 7, 1000]) {
        expect(ParticleImage.scaledEmissionCount(count, 1.0), count);
      }
    });

    test('zero and negative counts are never changed', () {
      expect(ParticleImage.scaledEmissionCount(0, 0.5), 0);
      expect(ParticleImage.scaledEmissionCount(-3, 0.5), -3);
    });

    test('rounds half scale', () {
      expect(ParticleImage.scaledEmissionCount(10, 0.5), 5);
      expect(ParticleImage.scaledEmissionCount(7, 0.5), 4); // 3.5 -> 4
      expect(ParticleImage.scaledEmissionCount(9, 0.5), 5); // 4.5 -> 5
    });

    test('a positive count never drops below 1', () {
      expect(ParticleImage.scaledEmissionCount(1, 0.5), 1);
      expect(ParticleImage.scaledEmissionCount(1, 0.0), 1);
      expect(ParticleImage.scaledEmissionCount(2, 0.1), 1);
    });

    test('scale 0 with a positive count gives 1, not 0', () {
      expect(ParticleImage.scaledEmissionCount(50, 0.0), 1);
    });

    test('scale above 1 is clamped and returns the count', () {
      expect(ParticleImage.scaledEmissionCount(10, 3.0), 10);
    });

    test('NaN scale returns the count', () {
      expect(ParticleImage.scaledEmissionCount(10, double.nan), 10);
    });
  });

  group('ParticleImage.emissionScale', () {
    test('defaults to 1', () {
      expect(ParticleImage.emissionScale, 1.0);
    });

    test('is clamped to 0..1', () {
      ParticleImage.emissionScale = 0.5;
      expect(ParticleImage.emissionScale, 0.5);
      ParticleImage.emissionScale = 2.0;
      expect(ParticleImage.emissionScale, 1.0);
      ParticleImage.emissionScale = -1.0;
      expect(ParticleImage.emissionScale, 0.0);
    });

    test('NaN resets to 1', () {
      ParticleImage.emissionScale = 0.5;
      ParticleImage.emissionScale = double.nan;
      expect(ParticleImage.emissionScale, 1.0);
    });
  });
}
