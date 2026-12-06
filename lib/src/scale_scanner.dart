import 'dart:async';

import 'package:universal_ble/universal_ble.dart';
import 'package:quickscale/src/scale/scale.dart';

/// Turns scale advertisements into [ScaleMeasurement]s. All protocol knowledge
/// lives in `lib/src/scale/` - the scanner only owns the radio.
///
/// The scale is broadcast-only in practice: it is effectively non-connectable,
/// so there is nothing to pair with and no GATT session to keep alive. We just
/// scan and decode what it shouts.
abstract class ScaleScanner {
  /// Decoded readings from any OKOK scale in range.
  Stream<ScaleMeasurement> get readings;

  Future<bool> isBluetoothReady();
  Future<void> enableBluetooth();
  Future<void> start();
  Future<void> stop();
  Future<void> dispose();

  factory ScaleScanner() => UniversalBleScaleScanner();
}

/// Decode one manufacturer-data blob with every known OKOK advert variant.
ScaleMeasurement? decodeAdvert(int companyId, List<int> payload) {
  // Primary: this scale's custom advert (weight + lock bit + MAC).
  final advert = OkokAdvert.tryParse(payload);
  if (advert != null) return advert;

  // Fallbacks for other documented firmware variants.
  final coreSea = OkokProtocol.tryParseManufacturerData({companyId: payload});
  if (coreSea != null) return coreSea;

  final frame = OkokAppFrame.tryParse(payload);
  if (frame != null && frame.checksumOk) {
    final app = OkokAppCodec.decode(frame);
    if (app != null) return app;
  }
  return null;
}

class UniversalBleScaleScanner implements ScaleScanner {
  final _controller = StreamController<ScaleMeasurement>.broadcast();
  bool _scanning = false;

  @override
  Stream<ScaleMeasurement> get readings => _controller.stream;

  @override
  Future<bool> isBluetoothReady() async =>
      await UniversalBle.getBluetoothAvailabilityState() ==
      AvailabilityState.poweredOn;

  @override
  Future<void> enableBluetooth() async {
    try {
      await UniversalBle.enableBluetooth();
    } on Object {
      // Not permitted on some platforms; ignore.
    }
  }

  @override
  Future<void> start() async {
    if (_scanning) return;
    _scanning = true;
    UniversalBle.onScanResult = _onScanResult;
    await UniversalBle.startScan();
  }

  @override
  Future<void> stop() async {
    if (!_scanning) return;
    _scanning = false;
    UniversalBle.onScanResult = null;
    try {
      await UniversalBle.stopScan();
    } on Object {
      // ignore
    }
  }

  void _onScanResult(BleDevice device) {
    for (final md in device.manufacturerDataList) {
      final reading = decodeAdvert(md.companyId, md.payload);
      if (reading != null) {
        _controller.add(reading);
        return;
      }
    }
  }

  @override
  Future<void> dispose() async {
    await stop();
    await _controller.close();
  }
}
