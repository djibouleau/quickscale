import 'models.dart';

/// 16-bit UUIDs from the "Core Sea Cloud Edition" protocol spec (v0.3).
///
/// Stored as bare 4-hex-digit strings; compare against a full 128-bit BlueZ
/// UUID with [matches].
class OkokUuids {
  OkokUuids._();

  /// Live / "unlocked" data service (streamed while measuring).
  static const liveService = 'fff0';

  /// Live data — subscribe (notify) for in-progress readings.
  static const liveNotify = 'fff1';

  /// Live data / unit sync — write here (e.g. unit switching, 1.7).
  static const liveWrite = 'fff2';

  /// Standard Body Composition service, carries the locked & historical data.
  static const bodyCompositionService = '181b';

  /// Locked (stabilized) measurement — subscribe (indicate).
  static const lockedMeasurement = '2a9c';

  /// Historical data dump — subscribe (indicate); triggers backlog replay.
  static const historicalData = 'fa9c';

  /// Battery service / level (standard GATT, 0-100).
  static const batteryService = '180f';
  static const batteryLevel = '2a19';

  /// Current-time service / characteristic — write the phone time each connect.
  static const currentTimeService = '1805';
  static const currentTime = '2a08';

  /// BLE "company identifier" the scale advertises manufacturer data under.
  static const manufacturerId = 0xfff0;

  /// True if [fullUuid] (a 128-bit "0000fff1-0000-1000-8000-00805f9b34fb"
  /// style string) is the given 16-bit [short] UUID.
  static bool matches(String fullUuid, String short) {
    final u = fullUuid.toLowerCase();
    if (u.length >= 8) {
      // Standard Bluetooth base UUID: the 16-bit value lives at offset 4..8.
      return u.substring(4, 8) == short.toLowerCase();
    }
    return u == short.toLowerCase();
  }
}

/// Stateless decoders. Every method takes raw bytes and returns a model.
class OkokProtocol {
  OkokProtocol._();

  static int _u16le(List<int> b, int o) => b[o] | (b[o + 1] << 8);

  /// Decode a 20-byte measurement frame — the format shared by the live
  /// (FFF1, section 1.1) and locked (0x2A9C, section 1.2) channels.
  ///
  /// Layout (little-endian):
  ///   0-1   flags            9-10  electrode resistance 1 (x0.1 Ω)
  ///   2-3   year             11-12 body weight (raw)
  ///   4     month            13-14 electrode resistance 2 (x0.1 Ω)
  ///   5     day              15    message properties (unit + decimals)
  ///   6     hour             16-19 reserved
  ///   7     minute
  ///   8     second
  static ScaleMeasurement parseMeasurementFrame(
    List<int> f, {
    MeasurementSource source = MeasurementSource.stabilized,
  }) {
    if (f.length < 16) {
      throw FormatException('measurement frame too short: ${f.length} bytes');
    }
    final props = MessageProperties(f[15]);
    final res1 = _u16le(f, 9) * 0.1;
    final weightRaw = _u16le(f, 11);
    final res2 = _u16le(f, 13) * 0.1;

    DateTime? ts;
    final year = _u16le(f, 2);
    if (year > 1900) {
      try {
        ts = DateTime(year, f[4], f[5], f[6], f[7], f[8]);
      } on Object {
        ts = null; // tolerate garbage date fields
      }
    }

    return ScaleMeasurement(
      weight: weightRaw / props.divisor,
      unit: props.unit,
      decimals: props.decimals,
      source: source,
      resistance1Ohm: res1,
      resistance2Ohm: res2,
      timestamp: ts,
      raw: List.unmodifiable(f),
    );
  }

  /// Decode the manufacturer-specific advertising payload (section 2), i.e. the
  /// bytes BlueZ hands back keyed by company id [OkokUuids.manufacturerId].
  ///
  /// NOTE: the spec numbers bytes starting at the two "FFF0" company-id bytes,
  /// which BLE strips into the map key. So spec byte N is [payload] index N-2:
  ///   spec 2  -> [0] broadcast version
  ///   spec 3  -> [1] message properties
  ///   spec 4-5-> [2-3] body weight (raw)
  ///   spec 6-9-> [4-7] product id
  ///   spec 14-19 -> [12-17] MAC address
  static ScaleMeasurement parseBroadcastPayload(List<int> payload) {
    if (payload.length < 4) {
      throw FormatException('broadcast payload too short: ${payload.length}');
    }
    final props = MessageProperties(payload[1]);
    final weightRaw = _u16le(payload, 2);

    String? mac;
    if (payload.length >= 18) {
      final m = payload.sublist(12, 18).reversed
          .map((x) => x.toRadixString(16).padLeft(2, '0'))
          .join(':');
      mac = m.toUpperCase();
    }

    return ScaleMeasurement(
      weight: weightRaw / props.divisor,
      unit: props.unit,
      decimals: props.decimals,
      source: MeasurementSource.broadcast,
      macAddress: mac,
      raw: List.unmodifiable(payload),
    );
  }

  /// Convenience: pick the OKOK entry out of a BlueZ-style manufacturer-data
  /// map and decode it, or return null if this device isn't an OKOK scale.
  static ScaleMeasurement? tryParseManufacturerData(
    Map<int, List<int>> manufacturerData,
  ) {
    final payload = manufacturerData[OkokUuids.manufacturerId];
    if (payload == null) return null;
    try {
      return parseBroadcastPayload(payload);
    } on FormatException {
      return null;
    }
  }

  /// Build the 7-byte Current Time payload (section 1.5) to write on connect.
  /// The device wants absolute time, not its own relative clock.
  static List<int> currentTimePayload(DateTime now) => [
        now.year & 0xff,
        (now.year >> 8) & 0xff,
        now.month,
        now.day,
        now.hour,
        now.minute,
        now.second,
      ];

  /// Build the unit-switch command (section 1.7) to write on FFF2.
  static List<int> unitSwitchCommand(ScaleUnit unit) {
    final code = switch (unit) {
      ScaleUnit.kg => 0x00,
      ScaleUnit.lb => 0x01,
      ScaleUnit.jin => 0x02,
      ScaleUnit.stLb => 0x03,
    };
    return [0x01, code];
  }
}
