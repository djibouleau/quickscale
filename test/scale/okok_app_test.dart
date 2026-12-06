import 'package:quickscale/src/scale/scale.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OkokAppProperties (OKOK-app Table 1)', () {
    test('0x00 => kg, 1 decimal (default), live', () {
      const p = OkokAppProperties(0x00);
      expect(p.unit, ScaleUnit.kg);
      expect(p.decimals, 1);
      expect(p.divisor, 10);
      expect(p.isLocked, isFalse);
    });

    test('0x10 => lb', () {
      expect(const OkokAppProperties(0x10).unit, ScaleUnit.lb);
    });

    test('0x08 => Jin', () {
      expect(const OkokAppProperties(0x08).unit, ScaleUnit.jin);
    });

    test('0x02 => 0 decimals, 0x04 => 2 decimals', () {
      expect(const OkokAppProperties(0x02).decimals, 0);
      expect(const OkokAppProperties(0x04).decimals, 2);
      expect(const OkokAppProperties(0x04).divisor, 100);
    });

    test('bit0 marks locked data', () {
      expect(const OkokAppProperties(0x01).isLocked, isTrue);
    });
  });

  group('frame + checksum', () {
    test('checksum is XOR of all preceding bytes', () {
      // buildFrame must produce a frame whose last byte re-verifies.
      final frame = OkokApp.buildFrame(0x11, const [0x01]);
      expect(frame.first, 0xCA);
      final f = OkokAppFrame.tryParse(frame);
      expect(f, isNotNull);
      expect(f!.checksumOk, isTrue);
      expect(f.command, 0x11);
    });

    test('requestHistory frame round-trips', () {
      final f = OkokAppFrame.tryParse(OkokApp.requestHistory());
      expect(f!.checksumOk, isTrue);
      expect(f.data, [0x11, 0x01]);
    });

    test('rejects non-0xCA and truncated input', () {
      expect(OkokAppFrame.tryParse([0x02, 0x00, 0x00]), isNull);
      expect(OkokAppFrame.tryParse([0xCA, 0x11, 0x0F, 0x00]), isNull);
    });
  });

  group('real-time weight (§2.2.2.1) — doc examples', () {
    // Build a 0x00 (not-locked) frame with props + big-endian weight.
    List<int> realtime(int props, int wHi, int wLo) {
      final payload = <int>[
        0x01, // device type
        wHi, wLo, // weight (big-endian)
        0, 0, 0, 0, // product id
        props, // message body properties
        0, 0, 0, 0, 0, 0, // hold back
      ];
      return OkokApp.buildFrame(0x00, payload);
    }

    test('50.0 kg: props 0x00, 0x01 0xF4 (=500, x10)', () {
      final m = OkokAppCodec.decodeBytes(realtime(0x00, 0x01, 0xF4))!;
      expect(m.weight, closeTo(50.0, 1e-9));
      expect(m.unit, ScaleUnit.kg);
      expect(m.decimals, 1);
      expect(m.source, MeasurementSource.broadcast);
    });

    test('50.0 lb: props 0x10, 0x01 0xF4', () {
      final m = OkokAppCodec.decodeBytes(realtime(0x10, 0x01, 0xF4))!;
      expect(m.weight, closeTo(50.0, 1e-9));
      expect(m.unit, ScaleUnit.lb);
    });

    test('0x01 command flags a locked reading', () {
      final payload = <int>[0x01, 0x01, 0xF4, 0, 0, 0, 0, 0x00, 0, 0, 0, 0, 0, 0];
      final m = OkokAppCodec.decodeBytes(OkokApp.buildFrame(0x01, payload))!;
      expect(m.source, MeasurementSource.stabilized);
      expect(m.isStabilized, isTrue);
    });
  });

  group('locked weight + body fat (§2.2.2.2, cmd 0x12)', () {
    test('decodes weight and fat', () {
      // data: [0x12, subpkg, t0..3, props, hold, uid0..3, wHi,wLo, fatHi,fatLo]
      final payload = <int>[
        0x00, // subpackage
        0x00, 0x00, 0x00, 0x00, // time (0 -> null)
        0x00, // props: kg, 1dp
        0x00, // hold
        0x00, 0x00, 0x00, 0x2A, // user id (=42)
        0x02, 0x8F, // weight 655 -> 65.5
        0x00, 0xDC, // fat 220 -> 22.0%
      ];
      final m = OkokAppCodec.decodeBytes(OkokApp.buildFrame(0x12, payload))!;
      expect(m.weight, closeTo(65.5, 1e-9));
      expect(m.bodyFatPercent, closeTo(22.0, 1e-9));
      expect(m.userId, 42);
      expect(m.source, MeasurementSource.stabilized);
    });
  });
}
