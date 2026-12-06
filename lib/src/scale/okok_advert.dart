import 'models.dart';

/// Decoder for the custom manufacturer **advertisement** this OKOK scale emits
/// while you stand on it — distinct from the CoreSea FFF0 broadcast and the
/// OKOK-app 0xCA transparent frames. This is what our unit actually transmits;
/// it never needed a connection.
///
/// 13-byte manufacturer payload as delivered by the BLE stack (i.e. AFTER the
/// 2-byte company-id field, which this scale abuses as `C0` + a rolling advert
/// counter). All fields big-endian. Calibrated against a known 75.90 kg step-on
/// (`0x1DA6` = 7590 = weight ÷ 100):
///
///   [0-1]  weight, ÷100 → kg
///   [2-3]  bio-impedance (raw; ÷10 ≈ ohms, still tentative)
///   [4]    0x0A  constant
///   [5]    0x01  device type (body-fat scale)
///   [6]    status; bit0 = locked/stabilized
///   [7-12] device MAC (big-endian)
class OkokAdvert {
  OkokAdvert._();

  static int _u16be(List<int> b, int o) => (b[o] << 8) | b[o + 1];

  /// Whether [payload] structurally matches this scale's advert.
  static bool looksValid(List<int> payload) =>
      payload.length >= 13 && payload[4] == 0x0a && payload[5] == 0x01;

  /// Decode the advert payload, or null if it doesn't match the layout.
  static ScaleMeasurement? tryParse(List<int> payload) {
    if (!looksValid(payload)) return null;
    final weightRaw = _u16be(payload, 0);
    final aux = _u16be(payload, 2);
    final status = payload[6];
    final mac = payload
        .sublist(7, 13)
        .map((x) => x.toRadixString(16).padLeft(2, '0'))
        .join(':')
        .toUpperCase();
    return ScaleMeasurement(
      weight: weightRaw / 100.0,
      unit: ScaleUnit.kg,
      decimals: 2,
      // bit0 of the status byte flips (0x24 -> 0x25) at the lock instant.
      source: (status & 0x01) != 0
          ? MeasurementSource.stabilized
          : MeasurementSource.broadcast,
      resistance1Ohm: aux == 0 ? null : aux / 10.0,
      macAddress: mac,
      raw: List.unmodifiable(payload),
    );
  }
}
