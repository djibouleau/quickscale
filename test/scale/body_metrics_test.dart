import 'package:quickscale/src/scale/scale.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // A reference subject. The numbers are arbitrary: what the tests check is
  // that the formulas agree with their published definitions and that the
  // curve fitting reproduces whatever target it is given.
  const w = 80.0, h = 180.0, age = 40;

  test('BMI', () {
    expect(BodyMetrics.bmi(w, h), closeTo(24.69, 0.01));
  });

  test('Deurenberg male ~ 22.6%', () {
    final bf = BodyMetrics.deurenbergBodyFat(
        weightKg: w, heightCm: h, age: age, sex: BiologicalSex.male);
    expect(bf, closeTo(22.63, 0.05));
  });

  test('CUN-BAE male ~ 23.0%', () {
    final bf = BodyMetrics.cunBaeBodyFat(
        weightKg: w, heightCm: h, age: age, sex: BiologicalSex.male);
    expect(bf, closeTo(22.97, 0.3));
  });

  test('bodyFatEstimates returns labeled estimates', () {
    final list = BodyMetrics.bodyFatEstimates(
        weightKg: w, heightCm: h, age: age, sex: BiologicalSex.male);
    expect(list.map((e) => e.method), containsAll(['Deurenberg', 'CUN-BAE']));
    expect(list.every((e) => e.percent > 15 && e.percent < 30), isTrue);
  });

  test('estimate splits fat and lean mass consistently', () {
    final c = BodyMetrics.estimate(
        weightKg: w, heightCm: h, age: age, sex: BiologicalSex.male);
    expect(c.fatMassKg + c.leanMassKg, closeTo(w, 1e-9));
    expect(c.fatMassKg, closeTo(w * c.bodyFatPercent / 100, 1e-9));
  });

  test('fitDeurenberg recovers a formula that reproduces the target', () {
    // Fit the offset so the formula reproduces the stock app's figure at a
    // calibration point.
    final fit = BodyMetrics.fitDeurenberg([
      (weightKg: w, heightCm: h, age: age, sex: BiologicalSex.male, bf: 19.5),
    ]);
    // With one point we can only pin the offset (slope stays textbook 1.20).
    final reproduced = fit.bmiCoeff * BodyMetrics.bmi(w, h) +
        0.23 * age -
        10.8 * BiologicalSex.male.code +
        fit.offset;
    expect(reproduced, closeTo(19.5, 0.2));
  });
}
