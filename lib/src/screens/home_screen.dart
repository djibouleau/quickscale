import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:quickscale/src/scale/scale.dart';

import '../history.dart';
import '../profile.dart';
import '../theme.dart';
import '../widgets/fat_estimates.dart';
import 'measure_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _historyRepo = HistoryRepository();
  final _profileRepo = ProfileRepository();

  List<Reading> _history = [];
  UserProfile _profile = UserProfile.initial;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final history = await _historyRepo.load();
    final profile = await _profileRepo.load();
    setState(() {
      _history = history;
      _profile = profile;
      _loading = false;
    });
  }

  Future<void> _measure() async {
    final result = await Navigator.of(context).push<ScaleMeasurement>(
      MaterialPageRoute(
        builder: (_) => MeasureScreen(displayUnit: _profile.unit),
      ),
    );
    if (result == null) return;
    final reading = Reading.fromMeasurement(result, DateTime.now());
    final updated = await _historyRepo.add(reading);
    setState(() => _history = updated);
  }

  Future<void> _editProfile() async {
    final updated = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(builder: (_) => ProfileScreen(profile: _profile)),
    );
    if (updated == null) return;
    await _profileRepo.save(updated);
    setState(() => _profile = updated);
  }

  @override
  Widget build(BuildContext context) {
    final latest = _history.isNotEmpty ? _history.first : null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('OKOK Scale'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile',
            onPressed: _editProfile,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _constrain(
            heightFactor: 1,
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _measure,
                icon: const Icon(Icons.monitor_weight),
                label: const Text('Measure'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  // M3 defaults FilledButton to a fully rounded stadium shape;
                  // a tighter radius reads less pill-like.
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : latest == null
              ? _empty(context)
              : _content(context, latest),
    );
  }

  Widget _empty(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.monitor_weight_outlined, size: 72),
          const SizedBox(height: 16),
          Text('No readings yet',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('Tap Measure and step on the scale.'),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, Reading latest) {
    final theme = Theme.of(context);
    final previous = _history.length > 1 ? _history[1] : null;
    final delta = previous == null ? null : latest.weightKg - previous.weightKg;

    return _constrain(
      ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        children: [
          // The latest reading, large. Value and unit are styled separately so
          // the number carries the weight and "kg"/"lb" stays a quiet suffix.
          Center(
            child: Column(
              children: [
                Text(
                  _dateFormat.format(latest.takenAt.toLocal()),
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      _profile.unit.formatValue(latest.weightKg),
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        letterSpacing: -1.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _profile.unit.label,
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
                if (delta != null) ...[
                  const SizedBox(height: 12),
                  _deltaChip(theme, delta),
                ],
              ],
            ),
          ),
          const SizedBox(height: 32),
          FatEstimates(weightKg: latest.weightKg, profile: _profile),
          const SizedBox(height: 32),
          Text(
            'History',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 10),
          // One grouped surface with hairlines, rather than rows floating on
          // the background.
          Card(
            child: Column(
              children: [
                for (var i = 0; i < _history.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, indent: 16, endIndent: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _historyTile(theme, _history[i],
                        i + 1 < _history.length ? _history[i + 1] : null),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Keeps content in a readable column instead of stretching it across a
  /// 1280px desktop window. Never binds on a phone.
  ///
  /// Pass `heightFactor: 1` anywhere the parent gives loose height constraints
  /// (e.g. `bottomNavigationBar`) — otherwise this expands to fill the whole
  /// screen and starves its siblings.
  Widget _constrain(Widget child, {double? heightFactor}) => Align(
        alignment: Alignment.center,
        heightFactor: heightFactor,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: child,
        ),
      );

  /// Trend indicator as a real tonal pill rather than a bare coloured row.
  Widget _deltaChip(ThemeData theme, double delta) {
    final trend = theme.extension<TrendColors>()!;
    final flat = delta.abs() < 0.05;
    final up = delta > 0;
    final fg = flat
        ? theme.colorScheme.onSurfaceVariant
        : (up ? trend.up : trend.down);
    final bg = flat
        ? theme.colorScheme.surfaceContainerHighest
        : (up ? trend.upContainer : trend.downContainer);
    final icon = flat
        ? Icons.remove
        : (up ? Icons.arrow_upward : Icons.arrow_downward);
    final text = flat
        ? 'No change since last'
        : '${_profile.unit.format(delta.abs())} since last';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(text, style: theme.textTheme.labelLarge?.copyWith(color: fg)),
        ],
      ),
    );
  }

  Widget _historyTile(ThemeData theme, Reading r, Reading? older) {
    final delta = older == null ? null : r.weightKg - older.weightKg;
    final trend = theme.extension<TrendColors>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _profile.unit.format(r.weightKg),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _dateFormat.format(r.takenAt.toLocal()),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (delta != null)
            Text(
              _profile.unit.formatDelta(delta),
              style: theme.textTheme.labelLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
                color: delta.abs() < 0.05
                    ? theme.colorScheme.onSurfaceVariant
                    : (delta > 0 ? trend.up : trend.down),
              ),
            ),
        ],
      ),
    );
  }

  static final _dateFormat = DateFormat('EEE d MMM, HH:mm');
}
