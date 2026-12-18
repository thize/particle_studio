import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:particle_studio/particle_studio.dart';

void main() {
  const colors = [Color(0xFFFF0000), Color(0xFF0000FF)];

  test('PColor.gradient accepts t a hair outside 0..1', () {
    for (final curve in [Curves.linear, Curves.easeOut]) {
      final color = PColor.gradient(colors, curve: curve);
      expect(color.eval(-3e-16, 0), color.eval(0, 0));
      expect(color.eval(1 + 3e-16, 0), color.eval(1, 0));
    }
  });

  test('PNum.tween and PNum.curve accept t a hair outside 0..1', () {
    const tween = PNum.tween(0, 10, curve: Curves.easeOut);
    expect(tween.eval(-3e-16, 0), tween.eval(0, 0));
    expect(tween.eval(1 + 3e-16, 0), tween.eval(1, 0));

    const curved = PNum.curve(
      PNum.constant(0),
      PNum.constant(10),
      curve: Curves.easeOut,
    );
    expect(curved.eval(-3e-16, 0), curved.eval(0, 0));
    expect(curved.eval(1 + 3e-16, 0), curved.eval(1, 0));
  });
}
