/// Data model returned by the decoder. No BLE types leak in here.
library;

/// Weight unit as encoded in bits 4-3 of the "message properties" byte
/// (Table 1 of the protocol spec).
enum ScaleUnit {
  kg('kg'),
  lb('lb'),
  stLb('st:lb'),
  jin('jin');

  const ScaleUnit(this.label);

  /// Human-readable unit label.
  final String label;
}

/// Where a measurement came from. The same numeric weight can arrive three ways:
///  - [broadcast]: manufacturer advertising data, no connection (section 2).
///  - [live]: notifications on FFF1 while stepping on, still settling (1.1).
///  - [stabilized]: the final "locked" value, indicated on 0x2A9C (1.2).
enum MeasurementSource { broadcast, live, stabilized }

/// Decoded "message properties" byte (Table 1): unit + decimal places.
///
/// The scale sends weight as an integer that has been multiplied by a power of
/// ten; [divisor] is that power so the real value is `raw / divisor`.
class MessageProperties {
  const MessageProperties(this.raw);

  /// The raw properties byte.
  final int raw;

  /// Unit selection, bits 4-3. Values 00 and 01 both mean kg.
  ScaleUnit get unit => switch ((raw >> 3) & 0x03) {
        2 => ScaleUnit.lb,
        3 => ScaleUnit.stLb,
        _ => ScaleUnit.kg,
      };

  /// Number of decimal places, bits 2-1.
  /// 00 = 2 places (default), 01 = 0 places, 10 = 1 place.
  int get decimals => switch ((raw >> 1) & 0x03) {
        1 => 0,
        2 => 1,
        _ => 2,
      };

  /// The power of ten the raw weight was multiplied by (10^[decimals]).
  int get divisor => switch (decimals) {
        0 => 1,
        1 => 10,
        _ => 100,
      };

  @override
  String toString() =>
      'MessageProperties(0x${raw.toRadixString(16).padLeft(2, '0')}, '
      '$unit, ${decimals}dp)';
}

/// A single reading from the scale.
class ScaleMeasurement {
  const ScaleMeasurement({
    required this.weight,
    required this.unit,
    required this.decimals,
    required this.source,
    this.resistance1Ohm,
    this.resistance2Ohm,
    this.bodyFatPercent,
    this.waterPercent,
    this.muscleMassKg,
    this.boneMassKg,
    this.bmrKcal,
    this.visceralFat,
    this.userId,
    this.timestamp,
    this.macAddress,
    this.raw = const [],
  });

  /// Weight in [unit], already scaled by the decimal-place divisor.
  final double weight;

  /// Unit the scale is currently displaying in.
  final ScaleUnit unit;

  /// Decimal places the weight was reported with.
  final int decimals;

  /// How this reading arrived (broadcast / live / stabilized).
  final MeasurementSource source;

  /// First electrode (bio-impedance) resistance in ohms, if present.
  /// Used by the proprietary body-composition algorithm we don't reimplement.
  final double? resistance1Ohm;

  /// Second electrode resistance in ohms, if the scale has two.
  final double? resistance2Ohm;

  /// Body composition, when the scale reports it (OKOK-app locked/history
  /// frames). Null on plain weight readings.
  final double? bodyFatPercent;
  final double? waterPercent;
  final double? muscleMassKg;
  final double? boneMassKg;
  final double? bmrKcal;
  final double? visceralFat;

  /// The scale-side user profile this reading was matched to, if any.
  final int? userId;

  /// Device-side timestamp of the reading (locked/historical frames only).
  final DateTime? timestamp;

  /// Scale MAC address, when carried in a broadcast frame.
  final String? macAddress;

  /// The raw bytes this was decoded from, for debugging.
  final List<int> raw;

  /// True once the reading has settled (the "locked" value you'd record).
  bool get isStabilized => source == MeasurementSource.stabilized;

  /// Best-effort conversion to kilograms. Returns null for st:lb, whose
  /// composite format we don't unpack here.
  double? get weightKg => switch (unit) {
        ScaleUnit.kg => weight,
        ScaleUnit.lb => weight * 0.45359237,
        ScaleUnit.jin => weight * 0.5,
        ScaleUnit.stLb => null,
      };

  @override
  String toString() {
    final b = StringBuffer()
      ..write(weight.toStringAsFixed(decimals))
      ..write(' ')
      ..write(unit.label)
      ..write('  [${source.name}]');
    if (resistance1Ohm != null && resistance1Ohm! > 0) {
      b.write('  R1=${resistance1Ohm!.toStringAsFixed(1)}Ω');
    }
    if (resistance2Ohm != null && resistance2Ohm! > 0) {
      b.write('  R2=${resistance2Ohm!.toStringAsFixed(1)}Ω');
    }
    if (bodyFatPercent != null) {
      b.write('  fat=${bodyFatPercent!.toStringAsFixed(1)}%');
    }
    if (waterPercent != null) {
      b.write('  water=${waterPercent!.toStringAsFixed(1)}%');
    }
    if (muscleMassKg != null) {
      b.write('  muscle=${muscleMassKg!.toStringAsFixed(1)}kg');
    }
    if (bmrKcal != null) b.write('  bmr=${bmrKcal!.toStringAsFixed(0)}kcal');
    if (visceralFat != null) {
      b.write('  visceral=${visceralFat!.toStringAsFixed(1)}');
    }
    if (boneMassKg != null) {
      b.write('  bone=${boneMassKg!.toStringAsFixed(1)}kg');
    }
    if (userId != null) b.write('  user=$userId');
    if (timestamp != null) b.write('  @${timestamp!.toIso8601String()}');
    return b.toString();
  }
}
