import "dart:async";

import "package:flutter/foundation.dart";
import "package:workout_tracker/data/models/exercise_activity.dart";
import "package:workout_tracker/data/models/exercises.dart";
import "package:workout_tracker/data/repositories/exercise_repo.dart";
import "package:workout_tracker/data/repositories/session_repo.dart";
import "package:workout_tracker/data/repositories/workout_repo.dart";

class ExerciseDetailViewModel extends ChangeNotifier {
  new(
    this._exerciseRepository,
    this._sessionRepository,
    this._workoutRepository,
    this.exerciseId,
  ) {
    _exerciseSub = _exerciseRepository
        .watchExerciseWithTypes(exerciseId)
        .listen((exercise) {
          _exercise = exercise;
          _exerciseLoaded = true;
          notifyListeners();
        });
    _usagesSub = _exerciseRepository.watchExerciseUsages(exerciseId).listen((
      usages,
    ) {
      _usages = usages;
      notifyListeners();
    });
    _activitySub = _sessionRepository.watchExerciseActivity(exerciseId).listen((
      activity,
    ) {
      _activity = activity;
      _summary = ExerciseActivitySummary(activity);
      _activityLoaded = true;
      notifyListeners();
    });
  }

  final ExerciseRepo _exerciseRepository;
  final SessionRepo _sessionRepository;
  final WorkoutRepo _workoutRepository;
  final int exerciseId;

  StreamSubscription<ExerciseWithTypes?>? _exerciseSub;
  StreamSubscription<List<ExerciseUsage>>? _usagesSub;
  StreamSubscription<List<ExerciseActivityEntry>>? _activitySub;

  bool _exerciseLoaded = false;
  bool _activityLoaded = false;
  bool get isLoading => !_exerciseLoaded || !_activityLoaded;

  ExerciseWithTypes? _exercise;

  /// Null once loaded means the exercise no longer exists.
  ExerciseWithTypes? get exercise => _exercise;

  List<ExerciseUsage> _usages = [];
  List<ExerciseUsage> get usages => _usages;

  List<ExerciseActivityEntry> _activity = [];
  List<ExerciseActivityEntry> get activity => _activity;

  ExerciseActivitySummary _summary = ExerciseActivitySummary(const []);
  ExerciseActivitySummary get summary => _summary;

  /// The workout behind [usage] with its exercises, or null if it is gone.
  Future<WorkoutWithExercises?> loadWorkout(ExerciseUsage usage) async {
    final workouts = await _workoutRepository
        .watchWorkoutsForProgram(usage.programId)
        .first;
    for (final workout in workouts) {
      if (workout.workout.id == usage.workoutId) return workout;
    }
    return null;
  }

  Future<bool> deleteExercise() async {
    try {
      await _exerciseRepository.deleteExercise(exerciseId);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _exerciseSub?.cancel();
    _usagesSub?.cancel();
    _activitySub?.cancel();
    super.dispose();
  }
}
