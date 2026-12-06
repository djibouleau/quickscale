import 'package:quickscale/src/scale/scale.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MessageProperties (Table 1)', () {
    test('default: kg, 2 decimal places', () {
      const p = MessageProperties(0x00);
      expect(p.unit, ScaleUnit.kg);
      expect(p.decimals, 2);
      expect(p.divisor, 100);
    });

    test('lb unit (bits 4-3 = 10)', () {
      const p = MessageProperties(0x10);
      expect(p.unit, ScaleUnit.lb);
    });

    test('st:lb unit (bits 4-3 = 11)', () {
      const p = MessageProperties(0x18);
      expect(p.unit, ScaleUnit.stLb);
    });

    test('1 decimal place (bits 2-1 = 10)', () {
      const p = MessageProperties(0x04);
      expect(p.decimals, 1);
      expect(p.divisor, 10);
    });

    test('0 decimal places (bits 2-1 = 01)', () {
      const p = MessageProperties(0x02);
      expect(p.decimals, 0);
      expect(p.divisor, 1);
    });
  });

  group('measurement frame (sections 1.1 / 1.2)', () {
    // 70.50 kg, 2 decimals, R1=50.0Ω, R2=48.0Ω, 2026-08-23 14:30:15
    final frame = <int>[
      0x06, 0x03, // flags 0x0306
      0xEA, 0x07, // year 2026
      8, // month
      23, // day
      14, // hour
      30, // minute
      15, // second
      0xF4, 0x01, // resistance1 = 500 -> 50.0
      0x8A, 0x1B, // weight raw 7050
      0xE0, 0x01, // resistance2 = 480 -> 48.0
      0x00, // properties: kg, 2dp
      0, 0, 0, 0, // reserved
    ];

    test('decodes weight, unit and resistances', () {
      final m = OkokProtocol.parseMeasurementFrame(frame);
      expect(m.weight, closeTo(70.50, 1e-9));
      expect(m.unit, ScaleUnit.kg);
      expect(m.decimals, 2);
      expect(m.resistance1Ohm, closeTo(50.0, 1e-9));
      expect(m.resistance2Ohm, closeTo(48.0, 1e-9));
      expect(m.isStabilized, isTrue);
    });

    test('decodes device timestamp', () {
      final m = OkokProtocol.parseMeasurementFrame(frame);
      expect(m.timestamp, DateTime(2026, 8, 23, 14, 30, 15));
    });

    test('source tags live vs stabilized', () {
      final live = OkokProtocol.parseMeasurementFrame(
        frame,
        source: MeasurementSource.live,
      );
      expect(live.source, MeasurementSource.live);
      expect(live.isStabilized, isFalse);
    });

    test('1-decimal-place scaling', () {
      final f = List<int>.of(frame)
        ..[11] = 0xC1
        ..[12] = 0x02 // raw 705
        ..[15] = 0x04; // 1 decimal place
      final m = OkokProtocol.parseMeasurementFrame(f);
      expect(m.weight, closeTo(70.5, 1e-9));
      expect(m.decimals, 1);
    });
  });

  group('broadcast payload (section 2)', () {
    // version 02, props kg/2dp, weight 7050, ... , MAC 30:03:C8:37:86:94
    final payload = <int>[
      0x02, // broadcast version
      0x00, // properties: kg, 2dp
      0x8A, 0x1B, // weight raw 7050
      0x00, 0x00, 0x00, 0x01, // product id
      0x00, 0x02, // bt version
      0x00, 0x03, // algo version
      0x94, 0x86, 0x37, 0xC8, 0x03, 0x30, // MAC (reversed on the wire)
    ];

    test('decodes broadcast weight and MAC', () {
      final m = OkokProtocol.parseBroadcastPayload(payload);
      expect(m.weight, closeTo(70.50, 1e-9));
      expect(m.unit, ScaleUnit.kg);
      expect(m.source, MeasurementSource.broadcast);
      expect(m.macAddress, '30:03:C8:37:86:94');
    });

    test('tryParseManufacturerData picks the FFF0 entry', () {
      final m = OkokProtocol.tryParseManufacturerData({
        0x0075: [1, 2, 3], // decoy (Samsung)
        OkokUuids.manufacturerId: payload,
      });
      expect(m, isNotNull);
      expect(m!.weight, closeTo(70.50, 1e-9));
    });

    test('returns null when no OKOK manufacturer data present', () {
      expect(OkokProtocol.tryParseManufacturerData({0x0075: [1, 2, 3]}), isNull);
    });
  });

  group('command builders', () {
    test('current-time payload is 7 little-endian bytes', () {
      final bytes = OkokProtocol.currentTimePayload(
        DateTime(2026, 8, 23, 14, 30, 15),
      );
      expect(bytes, [0xEA, 0x07, 8, 23, 14, 30, 15]);
    });

    test('unit-switch command', () {
      expect(OkokProtocol.unitSwitchCommand(ScaleUnit.lb), [0x01, 0x01]);
    });
  });

  group('UUID matching', () {
    test('matches 16-bit value inside 128-bit form', () {
      expect(
        OkokUuids.matches('0000fff1-0000-1000-8000-00805f9b34fb',
            OkokUuids.liveNotify),
        isTrue,
      );
      expect(
        OkokUuids.matches('00002a9c-0000-1000-8000-00805f9b34fb',
            OkokUuids.lockedMeasurement),
        isTrue,
      );
    });
  });
}
