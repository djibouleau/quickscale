/// Pure-Dart decoders for the OKOK / Core Sea (Chipsea) Bluetooth scale
/// protocols. Nothing in here knows about BLE transport: whoever owns the
/// radio hands over the bytes and gets back a [ScaleMeasurement].
///
/// Three decoders, tried in this order by `decodeAdvert` in
/// `lib/src/scale_scanner.dart`:
///  - [OkokAdvert]   - the custom manufacturer advertisement the unit this was
///    developed against actually emits (see docs/PROTOCOL.md).
///  - [OkokProtocol] - the documented Core Sea v0.3 layout.
///  - [OkokAppCodec] - the documented 0xCA-framed "OKOK APP" protocol.
library;

export 'body_metrics.dart';
export 'models.dart';
export 'okok_advert.dart';
export 'okok_app.dart';
export 'protocol.dart';
