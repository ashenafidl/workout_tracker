import "package:material_ui/material_ui.dart";
import "package:phosphor_icons/phosphor_icons.dart";
import "package:workout_tracker/data/models/muscles.dart";
import "package:workout_tracker/database/database.dart";
import "package:workout_tracker/utils/exercise_label.dart";

class ExerciseWithTypes {
  const new({
    required this.exercise,
    required this.supportedTypes,
    this.muscles = const {},
  });

  final Exercise exercise;
  final List<ExerciseType> supportedTypes;

  /// Targeted muscles in [Muscle] order.
  final Map<Muscle, MuscleRole> muscles;

  bool get isMultiType => supportedTypes.length > 1;
  ExerciseType get defaultType => supportedTypes.first;
}

class ExerciseUsage {
  const new({
    required this.workoutId,
    required this.workoutName,
    required this.programId,
    required this.programName,
    required this.dayNumber,
  });

  final int workoutId;
  final String workoutName;
  final int programId;
  final String programName;
  final int dayNumber;
}

class WorkoutExerciseInput {
  const new({
    required this.exerciseId,
    required this.exerciseName,
    required this.type,
    required this.supportedTypes,
    required this.position,
    required this.isBilateral,
    this.side,
    int? targetReps,
    int? targetDurationSeconds,
  }) : targetReps = type == ExerciseType.reps ? targetReps : null,
       targetDurationSeconds = type == ExerciseType.reps
           ? null
           : targetDurationSeconds;

  final int exerciseId;
  final String exerciseName;
  final ExerciseType type;
  final List<ExerciseType> supportedTypes;
  final int position;
  final bool isBilateral;
  final ExerciseSide? side;
  final int? targetReps;
  final int? targetDurationSeconds;

  WorkoutExerciseInput copyWith({
    ExerciseType? type,
    int? position,
    ExerciseSide? side,
    int? targetReps,
    int? targetDurationSeconds,
  }) {
    return WorkoutExerciseInput(
      exerciseId: exerciseId,
      exerciseName: exerciseName,
      type: type ?? this.type,
      supportedTypes: supportedTypes,
      position: position ?? this.position,
      isBilateral: isBilateral,
      side: side ?? this.side,
      targetReps: targetReps ?? this.targetReps,
      targetDurationSeconds:
          targetDurationSeconds ?? this.targetDurationSeconds,
    );
  }

  String get targetLabel => exerciseTargetLabel(
    type: type,
    targetReps: targetReps,
    targetDurationSeconds: targetDurationSeconds,
  );
}

class WorkoutExerciseDetail {
  const new({
    required this.exercise,
    required this.type,
    required this.supportedTypes,
    required this.position,
    this.muscles = const {},
    this.isBilateral = false,
    this.side,
    this.targetReps,
    this.targetDurationSeconds,
  });

  final Exercise exercise;
  final ExerciseType type;
  final List<ExerciseType> supportedTypes;
  final int position;

  /// Targeted muscles in [Muscle] order.
  final Map<Muscle, MuscleRole> muscles;
  final bool isBilateral;
  final ExerciseSide? side;
  final int? targetReps;
  final int? targetDurationSeconds;

  String get targetLabel => exerciseTargetLabel(
    type: type,
    targetReps: targetReps,
    targetDurationSeconds: targetDurationSeconds,
  );
}

class WorkoutWithExercises {
  const new({required this.workout, required this.exercises});

  final Workout workout;
  final List<WorkoutExerciseDetail> exercises;
}

enum ExerciseType {
  reps(
    name: "Reps",
    description: "Track repetitions without weight.",
    icon: PhosphorIconsDuotone.repeat,
  ),
  duration(
    name: "Duration",
    description: "Track how long you hold or perform the exercise.",
    icon: PhosphorIconsDuotone.timer,
  );

  new({required this.name, required this.description, required this.icon});

  final String name;
  final String description;
  final IconData icon;
}

enum ExerciseSide {
  left(
    name: "Left",
    shortLabel: "L",
    description: "Only the left side.",
    icon: PhosphorIconsDuotone.arrowLeft,
  ),
  right(
    name: "Right",
    shortLabel: "R",
    description: "Only the right side.",
    icon: PhosphorIconsDuotone.arrowRight,
  ),
  both(
    name: "Both",
    shortLabel: "L/R",
    description: "Left then right, once each per circuit.",
    icon: PhosphorIconsDuotone.arrowsLeftRight,
  );

  new({
    required this.name,
    required this.shortLabel,
    required this.description,
    required this.icon,
  });

  final String name;
  final String shortLabel;
  final String description;
  final IconData icon;

  /// The sides actually performed for this side choice, in order. Always at
  /// least one entry, so a unilateral exercise ([none]) still contributes a
  /// single step to a session; only [both] expands into two.
  List<ExerciseSide> get performedSides => switch (this) {
    ExerciseSide.both => const [ExerciseSide.left, ExerciseSide.right],
    _ => [this],
  };
}

/// Splits a workout target [total] across [parts] performed sides. The total
/// is the whole amount for the exercise, so [ExerciseSide.both] halves it; any
/// remainder goes to the earlier sides (left first).
List<int> splitSideTarget(int total, int parts) {
  if (parts <= 1) return [total];
  final base = total ~/ parts;
  final remainder = total % parts;
  return [for (var i = 0; i < parts; i++) base + (i < remainder ? 1 : 0)];
}
