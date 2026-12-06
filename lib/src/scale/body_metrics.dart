import 'dart:math' as math;

/// Biological sex, as a parameter to body-composition formulas (not an identity
/// claim — these regressions were fit with sex as a 0/1 term).
enum BiologicalSex {
  male(1),
  female(0);

  const BiologicalSex(this.code);

  /// The 0/1 value the formulas use.
  final int code;
}

/// One named body-fat estimate, so the UI can show several side by side.
class BodyFatEstimate {
  const BodyFatEstimate(this.method, this.percent);

  final String method;
  final double percent;

  @override
  String toString() => '$method: ${percent.toStringAsFixed(1)}%';
}

/// Derived body-composition estimate.
class BodyComposition {
  const BodyComposition({
    required this.bmi,
    required this.bodyFatPercent,
    required this.fatMassKg,
    required this.leanMassKg,
  });

  final double bmi;
  final double bodyFatPercent;
  final double fatMassKg;
  final double leanMassKg;

  @override
  String toString() => 'BMI ${bmi.toStringAsFixed(1)}  '
      'fat ${bodyFatPercent.toStringAsFixed(1)}%  '
      '(${fatMassKg.toStringAsFixed(1)}kg fat, '
      '${leanMassKg.toStringAsFixed(1)}kg lean)';
}

/// Profile-based body-composition math. This scale's app does NOT do real
/// bio-impedance (proven: a reading still appears with slippers on), so body
/// fat is a regression on BMI + age + sex. We use published formulas rather
/// than the vendor's undisclosed constants — swap the formula freely.
class BodyMetrics {
  BodyMetrics._();

  /// Body Mass Index (kg/m²).
  static double bmi(double weightKg, double heightCm) {
    final m = heightCm / 100.0;
    return weightKg / (m * m);
  }

  /// Deurenberg (1991) body-fat estimate, the most widely used BMI regression.
  static double deurenbergBodyFat({
    required double weightKg,
    required double heightCm,
    required int age,
    required BiologicalSex sex,
  }) =>
      1.20 * bmi(weightKg, heightCm) + 0.23 * age - 10.8 * sex.code - 5.4;

  /// CUN-BAE (Gómez-Ambrosi 2012) — a validated quadratic BMI estimator; here
  /// the sex term is 1 for female, 0 for male (as the paper defines it).
  static double cunBaeBodyFat({
    required double weightKg,
    required double heightCm,
    required int age,
    required BiologicalSex sex,
  }) {
    final b = bmi(weightKg, heightCm);
    final b2 = b * b;
    final s = sex == BiologicalSex.female ? 1 : 0;
    return -44.988 +
        0.503 * age +
        10.689 * s +
        3.172 * b -
        0.026 * b2 +
        0.181 * b * s -
        0.02 * b * age -
        0.005 * b2 * s +
        0.00021 * b2 * age;
  }

  /// All available body-fat estimates, labeled, for display in the app. These
  /// are BMI-based regressions (this scale does no real impedance measurement),
  /// so treat them as estimates, not measurements.
  static List<BodyFatEstimate> bodyFatEstimates({
    required double weightKg,
    required double heightCm,
    required int age,
    required BiologicalSex sex,
  }) =>
      [
        BodyFatEstimate(
          'Deurenberg',
          deurenbergBodyFat(
              weightKg: weightKg, heightCm: heightCm, age: age, sex: sex),
        ),
        BodyFatEstimate(
          'CUN-BAE',
          cunBaeBodyFat(
              weightKg: weightKg, heightCm: heightCm, age: age, sex: sex),
        ),
      ];

  /// Full estimate using [bodyFat] (defaults to Deurenberg).
  static BodyComposition estimate({
    required double weightKg,
    required double heightCm,
    required int age,
    required BiologicalSex sex,
    double Function({
      required double weightKg,
      required double heightCm,
      required int age,
      required BiologicalSex sex,
    })? bodyFat,
  }) {
    final fatPct =
        (bodyFat ?? deurenbergBodyFat)(
      weightKg: weightKg,
      heightCm: heightCm,
      age: age,
      sex: sex,
    ).clamp(0.0, 75.0).toDouble();
    final fatMass = weightKg * fatPct / 100.0;
    return BodyComposition(
      bmi: bmi(weightKg, heightCm),
      bodyFatPercent: fatPct,
      fatMassKg: fatMass,
      leanMassKg: weightKg - fatMass,
    );
  }

  /// Fit a Deurenberg-style formula's two dominant constants (slope on BMI and
  /// overall offset) to a set of observed (weightKg, heightCm, age, sex, bf%)
  /// points, so we can match a vendor app's numbers if you capture a few. Ages
  /// are folded into the offset via the fixed 0.23/age·sex terms; returns
  /// (bmiCoeff, offset) for: bf = bmiCoeff*BMI + 0.23*age - 10.8*sex + offset.
  static ({double bmiCoeff, double offset}) fitDeurenberg(
    List<({double weightKg, double heightCm, int age, BiologicalSex sex, double bf})>
        points,
  ) {
    // Linear least squares on y = a*x + b, where
    //   x = BMI, y = bf - 0.23*age + 10.8*sex.
    final xs = <double>[];
    final ys = <double>[];
    for (final p in points) {
      xs.add(bmi(p.weightKg, p.heightCm));
      ys.add(p.bf - 0.23 * p.age + 10.8 * p.sex.code);
    }
    final n = xs.length;
    final sx = xs.reduce((a, b) => a + b);
    final sy = ys.reduce((a, b) => a + b);
    var sxx = 0.0, sxy = 0.0;
    for (var i = 0; i < n; i++) {
      sxx += xs[i] * xs[i];
      sxy += xs[i] * ys[i];
    }
    final denom = n * sxx - sx * sx;
    if (denom.abs() < 1e-9) {
      // Not enough spread to fit the slope (e.g. a single point): keep the
      // textbook BMI slope of 1.20 and pin only the offset so the formula
      // reproduces the observed value(s) exactly.
      const a = 1.20;
      final b = sy / n - a * sx / n;
      return (bmiCoeff: a, offset: b);
    }
    final a = (n * sxy - sx * sy) / denom;
    final b = (sy - a * sx) / n;
    return (bmiCoeff: a, offset: b);
  }

  /// Guard against NaN/inf leaking from bad inputs.
  static bool isFinitePositive(num v) => v.isFinite && v > 0 && v < math.pow(2, 30);
}
