import 'dart:async';

import 'package:flutter/material.dart';
import 'package:quickscale/src/scale/scale.dart';

import '../scale_scanner.dart';
import '../units.dart';

/// Runs a measurement: prompts you to step on, shows the live weight as it
/// settles, and pops with the first *stabilized* reading. You can also accept
/// the current live reading manually.
class MeasureScreen extends StatefulWidget {
  const MeasureScreen({super.key, required this.displayUnit});

  final WeightUnit displayUnit;

  @override
  State<MeasureScreen> createState() => _MeasureScreenState();
}

class _MeasureScreenState extends State<MeasureScreen> {
  final _scanner = ScaleScanner();
  StreamSubscription<ScaleMeasurement>? _sub;
  Timer? _timeout;

  ScaleMeasurement? _live;
  String? _error;
  bool _bluetoothOff = false;

  @override
  void initState() {
    super.initState();
    _begin();
  }

  Future<void> _begin() async {
    if (!await _scanner.isBluetoothReady()) {
      await _scanner.enableBluetooth();
      if (!await _scanner.isBluetoothReady()) {
        setState(() => _bluetoothOff = true);
        return;
      }
    }

    _sub = _scanner.readings.listen(_onReading);
    try {
      await _scanner.start();
    } on Object catch (e) {
      setState(() => _error = '$e');
      return;
    }

    // Safety net so we never scan forever.
    _timeout = Timer(const Duration(seconds: 90), () {
      if (mounted && _live == null) {
        setState(() => _error = 'No scale found. Is it awake? Try again.');
      }
    });
  }

  void _onReading(ScaleMeasurement m) {
    setState(() => _live = m);
    if (m.isStabilized) {
      _finish(m);
    }
  }

  Future<void> _finish(ScaleMeasurement m) async {
    _timeout?.cancel();
    await _sub?.cancel();
    await _scanner.stop();
    if (mounted) Navigator.of(context).pop(m);
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _sub?.cancel();
    _scanner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Measuring')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _bluetoothOff
              ? _message(theme, Icons.bluetooth_disabled,
                  'Bluetooth is off. Turn it on and try again.')
              : _error != null
                  ? _message(theme, Icons.error_outline, _error!)
                  : _scanning(theme),
        ),
      ),
    );
  }

  Widget _scanning(ThemeData theme) {
    final live = _live;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.monitor_weight_outlined, size: 72),
        const SizedBox(height: 16),
        Text(
          live == null ? 'Step on the scale…' : 'Hold still — settling…',
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        if (live != null)
          Text(
            widget.displayUnit.format(live.weightKg ?? live.weight),
            style: theme.textTheme.displayMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          )
        else
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: CircularProgressIndicator(),
          ),
        const SizedBox(height: 24),
        if (live != null)
          FilledButton.tonal(
            onPressed: () => _finish(live),
            child: const Text('Use this reading'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Widget _message(ThemeData theme, IconData icon, String text) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 64, color: theme.colorScheme.error),
        const SizedBox(height: 16),
        Text(text, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Back'),
        ),
      ],
    );
  }
}
