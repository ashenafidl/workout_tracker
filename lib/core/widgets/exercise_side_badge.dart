import "package:material_ui/material_ui.dart";
import "package:workout_tracker/core/widgets/custom_badge.dart";
import "package:workout_tracker/data/models/exercises.dart";

class ExerciseTitleWithSide extends StatelessWidget {
  const new({super.key, required this.name, this.side, this.style});

  final String name;
  final ExerciseSide? side;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        Flexible(
          child: Text(name, style: style, overflow: TextOverflow.ellipsis),
        ),
        if (side != null) CustomBadge(label: side!.name),
      ],
    );
  }
}
