import "package:material_ui/material_ui.dart";
import "package:phosphor_icons/phosphor_icons.dart";
import "package:workout_tracker/core/widgets/custom_badge.dart";
import "package:workout_tracker/data/models/exercises.dart";

class ExerciseTile extends StatelessWidget {
  const new({super.key, required this.exerciseWithTypes, required this.onTap});

  final ExerciseWithTypes exerciseWithTypes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muscleLabels = exerciseWithTypes.muscles.keys
        .map((muscle) => muscle.label)
        .toList();

    final visibleMuscles = muscleLabels.take(3).join(", ");
    final remainingCount = muscleLabels.length - 3;

    final subtitle = remainingCount > 0
        ? "$visibleMuscles +$remainingCount"
        : visibleMuscles;

    return ListTile(
      title: Text(exerciseWithTypes.exercise.name),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: Theme.of(context).disabledColor),
      ),
      trailing: Wrap(
        spacing: 4,
        children: [
          if (exerciseWithTypes.exercise.isBuiltIn)
            const CustomBadge(label: "Built-in", tone: .tertiary),
          for (final type in exerciseWithTypes.supportedTypes)
            CustomBadge(icon: type.icon),
          if (exerciseWithTypes.exercise.isBilateral)
            const CustomBadge(icon: PhosphorIconsDuotone.arrowsLeftRight),
        ],
      ),
      onTap: onTap,
    );
  }
}
