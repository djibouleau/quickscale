import 'package:quickscale/src/scale/scale.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OkokAdvert — decoded from real captured packets', () {
    // P5 in the capture: the lock instant (status 0x25), weight + impedance.
    final locked = <int>[
      0x1d, 0xa6, // weight 7590 -> 75.90 kg
      0x17, 0x70, // aux 6000
      0x0a, // constant
      0x01, // device type
      0x25, // status, lock bit set
      0xa4, 0xc1, 0x38, 0x01, 0x02, 0x03, // MAC
    ];

    // P1: live, no impedance yet (status 0x24).
    final live = <int>[
      0x1d, 0xa6, 0x00, 0x00, 0x0a, 0x01, 0x24,
      0xa4, 0xc1, 0x38, 0x01, 0x02, 0x03,
    ];

    test('weight is raw / 100 kg', () {
      expect(OkokAdvert.tryParse(locked)!.weight, closeTo(75.90, 1e-9));
      expect(OkokAdvert.tryParse(live)!.weight, closeTo(75.90, 1e-9));
    });

    test('lock bit maps to measurement source', () {
      expect(OkokAdvert.tryParse(locked)!.source, MeasurementSource.stabilized);
      expect(OkokAdvert.tryParse(locked)!.isStabilized, isTrue);
      expect(OkokAdvert.tryParse(live)!.source, MeasurementSource.broadcast);
    });

    test('aux/impedance present only when nonzero', () {
      expect(OkokAdvert.tryParse(locked)!.resistance1Ohm, closeTo(600.0, 1e-9));
      expect(OkokAdvert.tryParse(live)!.resistance1Ohm, isNull);
    });

    test('MAC is recovered from the tail', () {
      expect(OkokAdvert.tryParse(locked)!.macAddress, 'A4:C1:38:01:02:03');
    });

    test('rejects payloads that do not match the layout', () {
      expect(OkokAdvert.tryParse([1, 2, 3]), isNull);
      expect(OkokAdvert.looksValid(live), isTrue);
      // wrong constant bytes at [4]/[5]
      final bad = List<int>.of(live)..[4] = 0xff;
      expect(OkokAdvert.tryParse(bad), isNull);
    });
  });
}
