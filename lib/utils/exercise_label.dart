import "package:workout_tracker/data/models/exercises.dart";
import "package:workout_tracker/utils/format_time.dart";

String exerciseTargetLabel({
  required ExerciseType type,
  int? targetReps,
  int? targetDurationSeconds,
  double? targetWeightKg,
  double? targetDistanceMeters,
}) {
  return switch (type) {
    ExerciseType.reps => "${targetReps ?? 0} reps",
    ExerciseType.duration => formatDuration(
      Duration(seconds: targetDurationSeconds ?? 0),
    ),
  };
}

/// How a bilateral target splits across [sides] performed sides, such as
/// "25 reps per side" or "13 reps left · 12 reps right". Null for one side.
String? perSideTargetLabel({
  required ExerciseType type,
  required int sides,
  int? targetReps,
  int? targetDurationSeconds,
}) {
  if (sides <= 1) return null;
  final total = switch (type) {
    ExerciseType.reps => targetReps ?? 0,
    ExerciseType.duration => targetDurationSeconds ?? 0,
  };
  final parts = splitSideTarget(total, sides);
  String label(int value) => exerciseTargetLabel(
    type: type,
    targetReps: value,
    targetDurationSeconds: value,
  );

  if (parts.every((part) => part == parts.first)) {
    return "${label(parts.first)} per side";
  }
  return "${label(parts.first)} left · ${label(parts.last)} right";
}
