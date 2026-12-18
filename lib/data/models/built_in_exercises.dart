import "package:workout_tracker/data/models/exercise_camera_angle.dart";
import "package:workout_tracker/data/models/exercises.dart";
import "package:workout_tracker/data/models/muscles.dart";

/// A built-in exercise seeded into the database and kept in sync on open.
class BuiltInExercise {
  const new({
    required this.name,
    required this.description,
    required this.types,
    required this.muscles,
    this.animationName,
    this.animationFile,
    this.initialCamera,
    this.isBilateral = false,
  });

  final String name;
  final String description;
  final List<ExerciseType> types;
  final Map<Muscle, MuscleRole> muscles;
  final String? animationName;

  /// Asset filename under `assets/models/`, without the directory prefix.
  final String? animationFile;

  /// Camera orbit applied before the animation starts.
  final ExerciseCameraAngle? initialCamera;
  final bool isBilateral;

  String get normalizedName => normalizeExerciseName(name);
}

final _whitespace = RegExp(r"\s+");

/// Names are compared after trimming, lowercasing, and collapsing whitespace.
String normalizeExerciseName(String name) =>
    name.trim().toLowerCase().replaceAll(_whitespace, " ");

/// Finds a built-in definition by the same normalized name used for syncing.
BuiltInExercise? builtInExerciseForName(String name) {
  final normalized = normalizeExerciseName(name);
  for (final exercise in builtInExercises) {
    if (exercise.normalizedName == normalized) return exercise;
  }
  return null;
}

const builtInExercises = <BuiltInExercise>[
  BuiltInExercise(
    name: "Arm Circles",
    description:
        "Stand upright with your feet shoulder-width apart and arms extended "
        "straight out to your sides at shoulder height. Keeping your arms straight, "
        "move them in small controlled circles forward, gradually increasing the circle size. "
        "Continue for several repetitions, then reverse the direction and circle "
        "backward. Maintain an upright posture and avoid shrugging your shoulders.",
    types: [ExerciseType.reps],
    muscles: {.shoulders: .primary, .traps: .secondary},
    animationName: "Avery_|_anatomical_bodyrig|ArmCircles",
    animationFile: "arm-circles.glb",
    initialCamera: ExerciseCameraAngle(theta: 40, phi: 72, radius: 100),
  ),
];
