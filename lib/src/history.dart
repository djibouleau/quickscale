import 'dart:convert';

import 'package:quickscale/src/scale/scale.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A saved weigh-in: the weight (kg) plus whatever else we captured, stamped
/// with when the app recorded it.
class Reading {
  const Reading({
    required this.weightKg,
    required this.takenAt,
    this.impedanceOhm,
  });

  final double weightKg;
  final DateTime takenAt;
  final double? impedanceOhm;

  factory Reading.fromMeasurement(ScaleMeasurement m, DateTime now) => Reading(
        weightKg: m.weightKg ?? m.weight,
        takenAt: m.timestamp ?? now,
        impedanceOhm: m.resistance1Ohm,
      );

  Map<String, dynamic> toJson() => {
        'weightKg': weightKg,
        'takenAt': takenAt.toIso8601String(),
        if (impedanceOhm != null) 'impedanceOhm': impedanceOhm,
      };

  factory Reading.fromJson(Map<String, dynamic> j) => Reading(
        weightKg: (j['weightKg'] as num).toDouble(),
        takenAt: DateTime.parse(j['takenAt'] as String),
        impedanceOhm: (j['impedanceOhm'] as num?)?.toDouble(),
      );
}

/// Persists the list of readings (newest first) in shared preferences.
class HistoryRepository {
  static const _key = 'okok_history';

  Future<List<Reading>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => Reading.fromJson(e as Map<String, dynamic>))
          .toList();
    } on Object {
      return [];
    }
  }

  Future<void> save(List<Reading> readings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(readings.map((r) => r.toJson()).toList()),
    );
  }

  /// Prepend [reading] and persist. Returns the updated list.
  Future<List<Reading>> add(Reading reading) async {
    final list = await load();
    final updated = [reading, ...list];
    await save(updated);
    return updated;
  }
}
