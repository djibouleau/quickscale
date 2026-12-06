import 'dart:convert';

import 'package:quickscale/src/scale/scale.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'units.dart';

/// The user profile: body data for the fat formulas plus the display unit.
/// Persisted locally.
class UserProfile {
  const UserProfile({
    required this.heightCm,
    required this.age,
    required this.sex,
    required this.unit,
  });

  final double heightCm;
  final int age;
  final BiologicalSex sex;
  final WeightUnit unit;

  /// Starting values, so the first screen is not empty. Set yours on the
  /// Profile screen - height, age and sex only feed the fat estimates.
  static const initial = UserProfile(
    heightCm: 170,
    age: 30,
    sex: BiologicalSex.male,
    unit: WeightUnit.lb,
  );

  UserProfile copyWith({
    double? heightCm,
    int? age,
    BiologicalSex? sex,
    WeightUnit? unit,
  }) =>
      UserProfile(
        heightCm: heightCm ?? this.heightCm,
        age: age ?? this.age,
        sex: sex ?? this.sex,
        unit: unit ?? this.unit,
      );

  Map<String, dynamic> toJson() => {
        'heightCm': heightCm,
        'age': age,
        'sex': sex.name,
        'unit': unit.name,
      };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        heightCm: (j['heightCm'] as num).toDouble(),
        age: j['age'] as int,
        sex: BiologicalSex.values.firstWhere(
          (s) => s.name == j['sex'],
          orElse: () => BiologicalSex.male,
        ),
        unit: WeightUnit.values.firstWhere(
          (u) => u.name == j['unit'],
          orElse: () => WeightUnit.lb,
        ),
      );
}

/// Loads/saves the [UserProfile] in shared preferences.
class ProfileRepository {
  static const _key = 'okok_profile';

  Future<UserProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return UserProfile.initial;
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return UserProfile.initial;
    }
  }

  Future<void> save(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(profile.toJson()));
  }
}
