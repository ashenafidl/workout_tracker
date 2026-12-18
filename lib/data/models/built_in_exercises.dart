import "package:workout_tracker/data/models/exercises.dart";
import "package:workout_tracker/data/models/muscles.dart";

const defaultExerciseAnimationFile = "body.glb";

/// A built-in exercise seeded into the database and kept in sync on open.
class BuiltInExercise {
  const new({
    required this.name,
    required this.description,
    required this.types,
    required this.muscles,
    this.animationName,
    this.animationFile = defaultExerciseAnimationFile,
    this.isBilateral = false,
  });

  final String name;
  final String description;
  final List<ExerciseType> types;
  final Map<Muscle, MuscleRole> muscles;
  final String? animationName;

  /// Asset filename under `assets/models/`, without the directory prefix.
  final String animationFile;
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
    name: "Bodyweight Squat",
    description:
        "Stand with feet shoulder-width apart, then lower your hips and bend "
        "your knees before pressing back up.",
    types: [ExerciseType.reps, ExerciseType.duration],
    muscles: {.quads: .primary, .glutes: .secondary},
    animationName: "Armature|Squat",
    animationFile: "body.glb",
  ),
];
