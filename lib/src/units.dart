/// Display unit for weight. Readings are always stored canonically in kg;
/// this only controls presentation.
enum WeightUnit {
  kg('kg', 1.0, 2),
  lb('lb', 2.2046226218487757, 1);

  const WeightUnit(this.label, this.perKg, this.decimals);

  final String label;

  /// How many of this unit make one kilogram.
  final double perKg;

  /// Decimal places to show for this unit.
  final int decimals;

  double fromKg(double kg) => kg * perKg;

  /// e.g. "176.4 lb" or "80.00 kg".
  String format(double kg) => '${formatValue(kg)} $label';

  /// Just the number, e.g. "176.4". Kept separate from [label] so callers can
  /// style the value and its unit differently — a 57sp bold "lb" is not a look.
  String formatValue(double kg) => fromKg(kg).toStringAsFixed(decimals);

  /// A signed difference (in this unit), e.g. "+0.4" or "-1.2".
  String formatDelta(double kgDelta) {
    final v = fromKg(kgDelta);
    final sign = v >= 0 ? '+' : '';
    return '$sign${v.toStringAsFixed(decimals)}';
  }
}
