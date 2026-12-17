import "package:material_ui/material_ui.dart";
import "package:workout_tracker/core/widgets/body_map/muscle_body_map.dart";
import "package:workout_tracker/core/widgets/body_map/muscle_summary.dart";
import "package:workout_tracker/data/models/muscles.dart";

/// Chips for every [Muscle]; tapping one cycles it through primary, secondary
/// and off. A body map above previews the selection.
class MusclePicker extends StatelessWidget {
  const new({
    super.key,
    required this.muscles,
    required this.onCycle,
    this.enabled = true,
  });

  final Map<Muscle, MuscleRole> muscles;
  final ValueChanged<Muscle> onCycle;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text("Target muscles", style: theme.textTheme.titleSmall),
        const SizedBox(height: 2),
        Text(
          "Tap once for primary, twice for secondary, again to clear.",
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        MuscleBodyMap(
          height: 160,
          colors: {
            for (final MapEntry(key: muscle, value: role) in muscles.entries)
              muscle: muscleRoleColor(colorScheme, role),
          },
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final muscle in Muscle.values)
              _MuscleChip(
                muscle: muscle,
                role: muscles[muscle],
                onTap: enabled ? () => onCycle(muscle) : null,
              ),
          ],
        ),
      ],
    );
  }
}

class _MuscleChip extends StatelessWidget {
  const new({required this.muscle, required this.role, required this.onTap});

  final Muscle muscle;
  final MuscleRole? role;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final role = this.role;

    return FilterChip(
      visualDensity: .compact,
      label: Text(
        role == null ? muscle.label : "${muscle.label} · ${role.label}",
      ),
      selected: role != null,
      showCheckmark: false,
      avatar: role == null
          ? null
          : Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: muscleRoleColor(colorScheme, role),
                shape: BoxShape.circle,
              ),
            ),
      onSelected: onTap == null ? null : (_) => onTap!(),
    );
  }
}
