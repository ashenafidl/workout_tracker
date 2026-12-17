import "package:material_ui/material_ui.dart";
import "package:workout_tracker/core/widgets/body_map/muscle_body_map.dart";
import "package:workout_tracker/data/models/muscles.dart";

/// Highlight colour for a muscle worked in [role].
Color muscleRoleColor(ColorScheme colorScheme, MuscleRole role) =>
    switch (role) {
      MuscleRole.primary => colorScheme.primary,
      MuscleRole.secondary => colorScheme.primary.withValues(alpha: 0.4),
    };

/// Body map plus a primary/secondary legend for an exercise's [muscles].
class MuscleSummary extends StatelessWidget {
  const new({super.key, required this.muscles, this.height = 220});

  final Map<Muscle, MuscleRole> muscles;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MuscleBodyMap(
          height: height,
          colors: {
            for (final MapEntry(key: muscle, value: role) in muscles.entries)
              muscle: muscleRoleColor(colorScheme, role),
          },
        ),
        const SizedBox(height: 12),
        for (final role in MuscleRole.values)
          if (muscles.entries.where((entry) => entry.value == role).toList()
              case final entries when entries.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 5, right: 8),
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: muscleRoleColor(colorScheme, role),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 84,
                    child: Text(
                      role.label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      entries.map((entry) => entry.key.label).join(", "),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
