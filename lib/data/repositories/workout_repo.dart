import "package:drift/drift.dart";
import "package:workout_tracker/data/models/exercises.dart";
import "package:workout_tracker/data/models/muscles.dart";
import "package:workout_tracker/data/models/programs.dart";
import "package:workout_tracker/database/database.dart";

class WorkoutRepo {
  new(this._db);

  final AppDatabase _db;

  Stream<List<WorkoutSession>> watchCompletedSessionsForProgram(
    int programId, {
    DateTime? since,
  }) {
    final query = _db.select(_db.workoutSessions)
      ..where((session) {
        final base =
            session.programId.equals(programId) &
            session.completedAt.isNotNull();
        if (since == null) return base;
        return base & session.completedAt.isBiggerOrEqualValue(since);
      })
      ..orderBy([
        (session) => OrderingTerm(
          expression: session.completedAt,
          mode: OrderingMode.desc,
        ),
      ]);

    return query.watch();
  }

  Stream<Set<int>> watchCompletedWorkoutIds(int programId, {DateTime? since}) {
    return watchCompletedSessionsForProgram(
      programId,
      since: since,
    ).map((sessions) => sessions.map((session) => session.workoutId).toSet());
  }

  Stream<List<WorkoutWithExercises>> watchWorkoutsForProgram(int programId) {
    final query =
        _db.select(_db.workouts).join([
            leftOuterJoin(
              _db.workoutExercises,
              _db.workoutExercises.workoutId.equalsExp(_db.workouts.id),
            ),
            leftOuterJoin(
              _db.exercises,
              _db.exercises.id.equalsExp(_db.workoutExercises.exerciseId),
            ),
            leftOuterJoin(
              _db.exerciseSupportedTypes,
              _db.exerciseSupportedTypes.exerciseId.equalsExp(
                _db.workoutExercises.exerciseId,
              ),
            ),
            leftOuterJoin(
              _db.exerciseMuscles,
              _db.exerciseMuscles.exerciseId.equalsExp(
                _db.workoutExercises.exerciseId,
              ),
            ),
          ])
          ..where(_db.workouts.programId.equals(programId))
          ..orderBy([
            OrderingTerm(expression: _db.workouts.position),
            OrderingTerm(expression: _db.workoutExercises.position),
            OrderingTerm(expression: _db.exerciseSupportedTypes.type),
            OrderingTerm(expression: _db.exerciseMuscles.muscle),
          ]);

    return query.watch().map((rows) {
      final grouped = <int, _WorkoutGrouping>{};
      for (final row in rows) {
        final workout = row.readTable(_db.workouts);
        final grouping = grouped.putIfAbsent(
          workout.id,
          () => _WorkoutGrouping(workout: workout, exercises: {}),
        );

        final exercise = row.readTableOrNull(_db.exercises);
        final we = row.readTableOrNull(_db.workoutExercises);
        if (exercise != null && we != null) {
          final exerciseGrouping = grouping.exercises.putIfAbsent(
            we.id,
            () => _WorkoutExerciseGrouping(
              exercise: exercise,
              workoutExercise: we,
            ),
          );
          final supportedType = row.readTableOrNull(_db.exerciseSupportedTypes);
          if (supportedType != null) {
            exerciseGrouping.supportedTypes.add(supportedType.type);
          }
          final muscle = row.readTableOrNull(_db.exerciseMuscles);
          if (muscle != null) {
            exerciseGrouping.muscles[muscle.muscle] = muscle.role;
          }
        }
      }

      return grouped.values
          .map(
            (g) => WorkoutWithExercises(
              workout: g.workout,
              exercises: g.exercises.values.map((e) => e.toDetail()).toList(),
            ),
          )
          .toList();
    });
  }

  Future<void> addWorkout({
    required int programId,
    required String name,
    required int sets,
    required List<WorkoutExerciseInput> exercises,
    WorkoutKind kind = WorkoutKind.standard,
    int? restDurationSeconds,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw Exception("Workout name is required");
    }

    final now = DateTime.now();

    await _db.transaction(() async {
      final workoutCompanion = WorkoutsCompanion.insert(
        programId: programId,
        name: trimmedName,
        kind: Value(kind),
        sets: sets,
        restDurationSeconds: Value(restDurationSeconds),
        position: await _nextWorkoutPosition(programId),
        createdAt: Value(now),
        updatedAt: Value(now),
      );
      final workoutId = await _db.into(_db.workouts).insert(workoutCompanion);

      for (final input in exercises) {
        final weCompanion = WorkoutExercisesCompanion.insert(
          workoutId: workoutId,
          exerciseId: input.exerciseId,
          type: Value(input.type),
          side: Value(input.isBilateral ? input.side : null),
          targetReps: Value(input.targetReps),
          targetDurationSeconds: Value(input.targetDurationSeconds),
          position: input.position,
        );
        await _db.into(_db.workoutExercises).insert(weCompanion);
      }
    });
  }

  Future<void> updateWorkout({
    required int workoutId,
    required String name,
    required int sets,
    required List<WorkoutExerciseInput> exercises,
    required WorkoutKind kind,
    int? restDurationSeconds,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw Exception("Workout name is required");
    }

    await _db.transaction(() async {
      await (_db.update(
        _db.workouts,
      )..where((w) => w.id.equals(workoutId))).write(
        WorkoutsCompanion(
          name: Value(trimmedName),
          kind: Value(kind),
          sets: Value(sets),
          restDurationSeconds: Value(restDurationSeconds),
          updatedAt: Value(DateTime.now()),
        ),
      );

      await (_db.delete(
        _db.workoutExercises,
      )..where((we) => we.workoutId.equals(workoutId))).go();

      for (final input in exercises) {
        final weCompanion = WorkoutExercisesCompanion.insert(
          workoutId: workoutId,
          exerciseId: input.exerciseId,
          type: Value(input.type),
          side: Value(input.isBilateral ? input.side : null),
          targetReps: Value(input.targetReps),
          targetDurationSeconds: Value(input.targetDurationSeconds),
          position: input.position,
        );
        await _db.into(_db.workoutExercises).insert(weCompanion);
      }
    });
  }

  Future<void> deleteWorkout(int workoutId) async {
    await (_db.delete(_db.workouts)..where((w) => w.id.equals(workoutId))).go();
  }

  Future<void> reorderWorkouts(String programId, List<int> orderedIds) async {
    await _db.transaction(() async {
      for (int i = 0; i < orderedIds.length; i++) {
        await (_db.update(
          _db.workouts,
        )..where((w) => w.id.equals(orderedIds[i]))).write(
          WorkoutsCompanion(
            position: Value(i),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
    });
  }

  Future<int> _nextWorkoutPosition(int programId) async {
    final query = _db.select(_db.workouts)
      ..where((w) => w.programId.equals(programId))
      ..orderBy([
        (w) => OrderingTerm(expression: w.position, mode: OrderingMode.desc),
      ])
      ..limit(1);

    final rows = await query.get();
    if (rows.isEmpty) {
      return 0;
    }
    return rows.first.position + 1;
  }
}

class _WorkoutGrouping {
  new({required this.workout, required this.exercises});

  final Workout workout;
  final Map<int, _WorkoutExerciseGrouping> exercises;
}

class _WorkoutExerciseGrouping {
  new({required this.exercise, required this.workoutExercise});

  final Exercise exercise;
  final WorkoutExercise workoutExercise;
  final Set<ExerciseType> supportedTypes = {};
  final Map<Muscle, MuscleRole> muscles = {};

  WorkoutExerciseDetail toDetail() {
    final isReps = workoutExercise.type == ExerciseType.reps;
    return WorkoutExerciseDetail(
      exercise: exercise,
      type: workoutExercise.type,
      supportedTypes: supportedTypes.toList(),
      muscles: {for (final muscle in Muscle.values) muscle: ?muscles[muscle]},
      isBilateral: exercise.isBilateral,
      side: workoutExercise.side,
      targetReps: isReps ? workoutExercise.targetReps : null,
      targetDurationSeconds: isReps
          ? null
          : workoutExercise.targetDurationSeconds,
      position: workoutExercise.position,
    );
  }
}
