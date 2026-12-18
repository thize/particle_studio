part of particle_studio;

/// A lightweight and performant curve system for particle animations.
/// This replaces the heavy Bezier calculation system with optimized easing functions.
class EaseCurve extends Curve {
  /// Shape of the easing function.
  final EaseType type;

  /// Exponent for power-based easing.
  final double power;

  /// Creates an easing function with a configurable exponent.
  const EaseCurve(this.type, {this.power = 2.0});

  @override
  double transformInternal(double t) {
    switch (type) {
      case EaseType.linear:
        return t;

      case EaseType.easeIn:
        return pow(t, power).toDouble();

      case EaseType.easeOut:
        return 1 - pow(1 - t, power).toDouble();

      case EaseType.easeInOut:
        return t < 0.5
            ? pow(2 * t, power).toDouble() / 2
            : 1 - pow(2 * (1 - t), power).toDouble() / 2;

      case EaseType.easeInBack:
        const c1 = 1.70158;
        const c3 = c1 + 1;
        return c3 * t * t * t - c1 * t * t;

      case EaseType.easeOutBack:
        const c1 = 1.70158;
        const c3 = c1 + 1;
        final t2 = t - 1;
        return 1 + c3 * t2 * t2 * t2 + c1 * t2 * t2;

      case EaseType.easeInElastic:
        const c4 = (2 * pi) / 3;
        if (t == 0 || t == 1) return t;
        return -pow(2, 10 * t - 10) * sin((t * 10 - 10.75) * c4);

      case EaseType.easeOutElastic:
        const c4 = (2 * pi) / 3;
        if (t == 0 || t == 1) return t;
        return pow(2, -10 * t) * sin((t * 10 - 0.75) * c4) + 1;

      case EaseType.easeOutBounce:
        const n1 = 7.5625;
        const d1 = 2.75;

        if (t < 1 / d1) {
          return n1 * t * t;
        } else if (t < 2 / d1) {
          final t2 = t - (1.5 / d1);
          return n1 * t2 * t2 + 0.75;
        } else if (t < 2.5 / d1) {
          final t2 = t - (2.25 / d1);
          return n1 * t2 * t2 + 0.9375;
        } else {
          final t2 = t - (2.625 / d1);
          return n1 * t2 * t2 + 0.984375;
        }

      case EaseType.smoothStep:
        return t * t * (3 - 2 * t);

      case EaseType.smootherStep:
        return t * t * t * (t * (t * 6 - 15) + 10);
    }
  }
}

/// Interpolation families supported by [EaseCurve].
enum EaseType {
  /// Constant rate of change.
  linear,

  /// Accelerates from rest.
  easeIn,

  /// Decelerates toward the end.
  easeOut,

  /// Accelerates and then decelerates symmetrically.
  easeInOut,

  /// Pulls backward before accelerating.
  easeInBack,

  /// Overshoots the endpoint before settling.
  easeOutBack,

  /// Oscillates before accelerating toward the endpoint.
  easeInElastic,

  /// Oscillates around the endpoint with decreasing amplitude.
  easeOutElastic,

  /// Bounces to rest at the endpoint.
  easeOutBounce,

  /// Cubic interpolation with zero endpoint slopes.
  smoothStep,

  /// Quintic interpolation with zero endpoint velocity and acceleration.
  smootherStep,
}

/// Quick helper to create common ease curves
abstract final class Ease {
  /// Constant rate of change.
  static const linear = EaseCurve(EaseType.linear);

  /// Accelerates from rest.
  static const easeIn = EaseCurve(EaseType.easeIn, power: 2.0);

  /// Decelerates toward the end.
  static const easeOut = EaseCurve(EaseType.easeOut, power: 2.0);

  /// Accelerates and then decelerates symmetrically.
  static const easeInOut = EaseCurve(EaseType.easeInOut, power: 2.0);

  /// Quadratic acceleration.
  static const easeInQuad = EaseCurve(EaseType.easeIn, power: 2.0);

  /// Quadratic deceleration.
  static const easeOutQuad = EaseCurve(EaseType.easeOut, power: 2.0);

  /// Cubic acceleration.
  static const easeInCubic = EaseCurve(EaseType.easeIn, power: 3.0);

  /// Cubic deceleration.
  static const easeOutCubic = EaseCurve(EaseType.easeOut, power: 3.0);

  /// Quartic acceleration.
  static const easeInQuart = EaseCurve(EaseType.easeIn, power: 4.0);

  /// Quartic deceleration.
  static const easeOutQuart = EaseCurve(EaseType.easeOut, power: 4.0);

  /// Pulls backward before accelerating.
  static const easeInBack = EaseCurve(EaseType.easeInBack);

  /// Overshoots the endpoint before settling.
  static const easeOutBack = EaseCurve(EaseType.easeOutBack);

  /// Oscillates before accelerating toward the endpoint.
  static const easeInElastic = EaseCurve(EaseType.easeInElastic);

  /// Oscillates around the endpoint with decreasing amplitude.
  static const easeOutElastic = EaseCurve(EaseType.easeOutElastic);

  /// Bounces to rest at the endpoint.
  static const easeOutBounce = EaseCurve(EaseType.easeOutBounce);

  /// Cubic interpolation with zero endpoint slopes.
  static const smoothStep = EaseCurve(EaseType.smoothStep);

  /// Quintic interpolation with zero endpoint velocity and acceleration.
  static const smootherStep = EaseCurve(EaseType.smootherStep);
}
