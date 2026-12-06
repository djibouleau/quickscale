import 'package:flutter/material.dart';
import 'package:quickscale/src/scale/scale.dart';

import '../profile.dart';
import '../units.dart';

/// Edit the profile used by the body-fat formulas. Pops the updated profile.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _height =
      TextEditingController(text: widget.profile.heightCm.toStringAsFixed(0));
  late final TextEditingController _age =
      TextEditingController(text: widget.profile.age.toString());
  late BiologicalSex _sex = widget.profile.sex;
  late WeightUnit _unit = widget.profile.unit;

  @override
  void dispose() {
    _height.dispose();
    _age.dispose();
    super.dispose();
  }

  void _save() {
    final height = double.tryParse(_height.text.trim());
    final age = int.tryParse(_age.text.trim());
    if (height == null || height < 50 || height > 260) {
      _warn('Enter a height in cm (50–260).');
      return;
    }
    if (age == null || age < 1 || age > 120) {
      _warn('Enter an age (1–120).');
      return;
    }
    Navigator.of(context).pop(
      UserProfile(heightCm: height, age: age, sex: _sex, unit: _unit),
    );
  }

  void _warn(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          TextButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Used only to estimate body fat from your weight.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _height,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Height (cm)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _age,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Age (years)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          SegmentedButton<BiologicalSex>(
            segments: const [
              ButtonSegment(value: BiologicalSex.male, label: Text('Male')),
              ButtonSegment(value: BiologicalSex.female, label: Text('Female')),
            ],
            selected: {_sex},
            onSelectionChanged: (s) => setState(() => _sex = s.first),
          ),
          const SizedBox(height: 24),
          Text('Weight unit', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<WeightUnit>(
            segments: const [
              ButtonSegment(value: WeightUnit.kg, label: Text('kg')),
              ButtonSegment(value: WeightUnit.lb, label: Text('lb')),
            ],
            selected: {_unit},
            onSelectionChanged: (s) => setState(() => _unit = s.first),
          ),
        ],
      ),
    );
  }
}
