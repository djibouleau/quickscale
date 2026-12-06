import 'package:flutter/material.dart';
import 'package:quickscale/src/scale/scale.dart';

import '../profile.dart';

/// Shows BMI, fat/lean split, and each body-fat formula side by side.
/// Extending the list is a one-liner in okok_scale — this renders whatever it
/// returns.
class FatEstimates extends StatelessWidget {
  const FatEstimates({
    super.key,
    required this.weightKg,
    required this.profile,
  });

  final double weightKg;
  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final comp = BodyMetrics.estimate(
      weightKg: weightKg,
      heightCm: profile.heightCm,
      age: profile.age,
      sex: profile.sex,
    );
    final estimates = BodyMetrics.bodyFatEstimates(
      weightKg: weightKg,
      heightCm: profile.heightCm,
      age: profile.age,
      sex: profile.sex,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // BMI as the card's headline stat: label small and quiet above a
            // large figure, rather than two equal-weight strings on one row.
            Text(
              'BMI',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              comp.bmi.toStringAsFixed(1),
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Body fat estimates',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 10),
            for (final e in estimates)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      e.method,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '${e.percent.toStringAsFixed(1)}%',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
