import 'models.dart';

/// The OKOK APP transparent-transmission protocol: framed messages of the form
///
///   0xCA | version | len | data-domain(len bytes) | checksum
///
/// where the checksum is the XOR of every byte before it. This is what the
/// stock OKOK phone app speaks, and it differs from the CoreSea GATT-native
/// decoders (in protocol.dart): weight here is BIG-endian and Table 1 encodes
/// decimals/units differently. Which one a given scale uses is decided by the
/// bytes on the wire — decode both and see which parses.
class OkokApp {
  OkokApp._();

  static const frameHead = 0xCA;
  static const defaultVersion = 0x11;

  /// XOR of all supplied bytes (the frame minus its trailing checksum byte).
  static int checksum(List<int> bytesWithoutCs) {
    var cs = 0;
    for (final b in bytesWithoutCs) {
      cs ^= b;
    }
    return cs & 0xff;
  }

  /// Build a `0xCA` frame around a [command] byte and its [payload].
  static List<int> buildFrame(int command, List<int> payload,
      {int version = defaultVersion}) {
    final data = <int>[command, ...payload];
    final body = <int>[frameHead, version, data.length, ...data];
    return <int>[...body, checksum(body)];
  }

  /// Request the scale to replay its stored history (command 0x11, §2.2.1).
  static List<int> requestHistory() => buildFrame(0x11, const [0x01]);

  /// Tell the scale to enter deep sleep (fixed frame, §Sleep command).
  static List<int> sleep() => const [0x10, 0x00, 0x00, 0xC5, 0x01, 0x80, 0x44];
}

/// Decoded "message body properties" byte for the OKOK-app protocol (Table 1
/// of the OKOK-app doc — note this is NOT the same mapping as CoreSea v0.3).
class OkokAppProperties {
  const OkokAppProperties(this.raw);

  final int raw;

  /// Unit, bits 4-3: 00=kg (default), 01=Jin, 10=lb, 11=st:lb.
  ScaleUnit get unit => switch ((raw >> 3) & 0x03) {
        1 => ScaleUnit.jin,
        2 => ScaleUnit.lb,
        3 => ScaleUnit.stLb,
        _ => ScaleUnit.kg,
      };

  /// Decimal places, bits 2-1: 00=1 (default), 01=0, 10=2.
  int get decimals => switch ((raw >> 1) & 0x03) {
        1 => 0,
        2 => 2,
        _ => 1,
      };

  /// Power of ten the raw weight was multiplied by (10^[decimals]).
  int get divisor => switch (decimals) {
        0 => 1,
        2 => 100,
        _ => 10,
      };

  /// Bit 0: whether this is a locked (stabilized) reading.
  bool get isLocked => (raw & 0x01) != 0;

  @override
  String toString() =>
      'OkokAppProperties(0x${raw.toRadixString(16).padLeft(2, '0')}, '
      '$unit, ${decimals}dp, ${isLocked ? "locked" : "live"})';
}

/// A parsed `0xCA` frame. [command] is the first byte of the data domain.
class OkokAppFrame {
  OkokAppFrame({
    required this.version,
    required this.command,
    required this.data,
    required this.checksumOk,
    required this.raw,
  });

  final int version;
  final int command;

  /// Data domain, beginning with the command byte.
  final List<int> data;
  final bool checksumOk;
  final List<int> raw;

  /// Parse the first complete frame at the start of [bytes], or null if the
  /// bytes are not a `0xCA` frame (wrong head, or truncated).
  static OkokAppFrame? tryParse(List<int> bytes) {
    if (bytes.length < 5) return null;
    if (bytes[0] != OkokApp.frameHead) return null;
    final version = bytes[1];
    final len = bytes[2];
    final total = len + 4; // head + version + len + data(len) + checksum
    if (bytes.length < total) return null;
    final data = bytes.sublist(3, 3 + len);
    final cs = bytes[total - 1];
    return OkokAppFrame(
      version: version,
      command: data.isNotEmpty ? data[0] : -1,
      data: data,
      checksumOk: cs == OkokApp.checksum(bytes.sublist(0, total - 1)),
      raw: bytes.sublist(0, total),
    );
  }
}

/// Turns parsed OKOK-app frames into [ScaleMeasurement]s.
class OkokAppCodec {
  OkokAppCodec._();

  static int _u16be(List<int> b, int o) => (b[o] << 8) | b[o + 1];

  /// Decode a frame's weight/body data, or null if it isn't a measurement.
  static ScaleMeasurement? decode(OkokAppFrame f) => switch (f.command) {
        0x00 || 0x01 => _realtime(f),
        0x12 => _lockedWeightFat(f),
        0x13 => _history(f),
        _ => null,
      };

  /// Convenience: parse raw bytes and decode in one call.
  static ScaleMeasurement? decodeBytes(List<int> bytes) {
    final f = OkokAppFrame.tryParse(bytes);
    return f == null ? null : decode(f);
  }

  /// §2.2.2(1) 0x00/0x01 broadcast/real-time weight.
  /// data: [cmd(00/01), devType, wHi, wLo, pid0..3, props, hold...]
  static ScaleMeasurement? _realtime(OkokAppFrame f) {
    final d = f.data;
    if (d.length < 9) return null;
    final props = OkokAppProperties(d[8]);
    final weightRaw = _u16be(d, 2);
    final locked = f.command == 0x01;
    return ScaleMeasurement(
      weight: weightRaw / props.divisor,
      unit: props.unit,
      decimals: props.decimals,
      source:
          locked ? MeasurementSource.stabilized : MeasurementSource.broadcast,
      raw: f.raw,
    );
  }

  /// §2.2.2(2) 0x12 locked weight + body-fat (first package).
  /// data: [0x12, subpkg, t0..3, props, hold, uid0..3, wHi, wLo, fatHi, fatLo]
  static ScaleMeasurement? _lockedWeightFat(OkokAppFrame f) {
    final d = f.data;
    if (d.length < 16) return null;
    final props = OkokAppProperties(d[6]);
    final weightRaw = _u16be(d, 12);
    final fatRaw = _u16be(d, 14);
    return ScaleMeasurement(
      weight: weightRaw / props.divisor,
      unit: props.unit,
      decimals: props.decimals,
      source: MeasurementSource.stabilized,
      bodyFatPercent: fatRaw == 0 ? null : fatRaw / 10.0,
      userId: _u16be(d, 10), // low 2 bytes of the 4-byte user id
      timestamp: _timeFrom(d, 2),
      raw: f.raw,
    );
  }

  /// §2.2.2(3) 0x13 history weight (first package). Same layout as 0x12.
  static ScaleMeasurement? _history(OkokAppFrame f) {
    final m = _lockedWeightFat(f);
    return m; // same fields; source stays stabilized (a stored reading)
  }

  /// Big-endian 4-byte Unix seconds at [o], or null if zero/invalid.
  static DateTime? _timeFrom(List<int> d, int o) {
    if (d.length < o + 4) return null;
    final secs = (d[o] << 24) | (d[o + 1] << 16) | (d[o + 2] << 8) | d[o + 3];
    if (secs <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(secs * 1000, isUtc: true)
        .toLocal();
  }
}
