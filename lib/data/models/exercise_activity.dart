import "package:workout_tracker/data/models/exercises.dart";
import "package:workout_tracker/data/models/programs.dart";
import "package:workout_tracker/database/database.dart";

/// One logged set of a single exercise: a completed circuit log entry or a
/// challenge log.
class ExerciseActivitySet {
  const new({
    required this.type,
    required this.loggedAt,
    this.side,
    this.circuitNumber,
    this.reps,
    this.durationSeconds,
  });

  final ExerciseType type;
  final DateTime loggedAt;
  final ExerciseSide? side;

  /// 1-indexed circuit for circuit sessions; null for challenge logs.
  final int? circuitNumber;
  final int? reps;
  final int? durationSeconds;
}

/// Everything one completed session logged for a single exercise.
class ExerciseActivityEntry {
  const new({
    required this.session,
    required this.workoutName,
    required this.programName,
    required this.workoutKind,
    required this.sets,
  });

  final WorkoutSession session;
  final String workoutName;
  final String programName;
  final WorkoutKind workoutKind;
  final List<ExerciseActivitySet> sets;

  bool get isChallenge => workoutKind == WorkoutKind.challenge;

  int get totalReps => sets.fold(0, (sum, set) => sum + (set.reps ?? 0));

  int get totalDurationSeconds =>
      sets.fold(0, (sum, set) => sum + (set.durationSeconds ?? 0));
}

/// Lifetime totals and bests across an exercise's activity.
class ExerciseActivitySummary {
  new(List<ExerciseActivityEntry> entries)
    : sessionCount = entries.length,
      setCount = entries.fold(0, (sum, e) => sum + e.sets.length),
      totalReps = entries.fold(0, (sum, e) => sum + e.totalReps),
      totalDurationSeconds = entries.fold(
        0,
        (sum, e) => sum + e.totalDurationSeconds,
      ),
      bestReps = _max(entries, (set) => set.reps),
      bestDurationSeconds = _max(entries, (set) => set.durationSeconds),
      lastPerformedAt = entries.isEmpty
          ? null
          : entries.first.session.completedAt;

  final int sessionCount;
  final int setCount;
  final int totalReps;
  final int totalDurationSeconds;

  /// Most reps in a single set, or null if no rep sets were logged.
  final int? bestReps;

  /// Longest single timed set in seconds, or null if none were logged.
  final int? bestDurationSeconds;
  final DateTime? lastPerformedAt;

  static int? _max(
    List<ExerciseActivityEntry> entries,
    int? Function(ExerciseActivitySet) value,
  ) {
    int? best;
    for (final entry in entries) {
      for (final set in entry.sets) {
        final v = value(set);
        if (v != null && (best == null || v > best)) best = v;
      }
    }
    return best;
  }
}
