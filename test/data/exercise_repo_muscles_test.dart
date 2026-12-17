import "package:drift/drift.dart" hide isNull;
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";
import "package:workout_tracker/data/models/exercises.dart";
import "package:workout_tracker/data/models/muscles.dart";
import "package:workout_tracker/data/repositories/exercise_repo.dart";
import "package:workout_tracker/database/database.dart";

void main() {
  late AppDatabase db;
  late ExerciseRepo repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = ExerciseRepo(db);
  });

  tearDown(() => db.close());

  test("groups muscles and types without duplicates", () async {
    final id = await repo.addExercise(
      name: "Push up",
      types: [ExerciseType.duration, ExerciseType.reps],
      muscles: {
        Muscle.triceps: MuscleRole.secondary,
        Muscle.chest: MuscleRole.primary,
        Muscle.shoulders: MuscleRole.secondary,
      },
    );

    final exercise = await repo.watchExerciseWithTypes(id).first;
    expect(exercise!.supportedTypes, [
      ExerciseType.reps,
      ExerciseType.duration,
    ]);
    expect(exercise.muscles.entries.map((e) => (e.key, e.value)), [
      (Muscle.chest, MuscleRole.primary),
      (Muscle.shoulders, MuscleRole.secondary),
      (Muscle.triceps, MuscleRole.secondary),
    ]);
  });

  test("updateExercise replaces muscles", () async {
    final id = await repo.addExercise(
      name: "Squat",
      types: [ExerciseType.reps],
      muscles: {Muscle.quads: MuscleRole.primary},
    );
    await repo.updateExercise(
      id: id,
      name: "Squat",
      types: [ExerciseType.reps],
      isBilateral: false,
      muscles: {Muscle.glutes: MuscleRole.primary},
    );

    final exercise = await repo.watchExerciseWithTypes(id).first;
    expect(exercise!.muscles, {Muscle.glutes: MuscleRole.primary});
  });

  test("watchMuscleSets weights primary 1 and secondary 0.5", () async {
    final pushUp = await repo.addExercise(
      name: "Push up",
      types: [ExerciseType.reps],
      muscles: {
        Muscle.chest: MuscleRole.primary,
        Muscle.triceps: MuscleRole.secondary,
      },
    );
    final dip = await repo.addExercise(
      name: "Dip",
      types: [ExerciseType.reps],
      muscles: {Muscle.triceps: MuscleRole.primary},
    );
    final now = DateTime(2026, 12, 14, 12);
    final sessionId = await _session(db, now);
    final circuitId = await db
        .into(db.sessionCircuits)
        .insert(
          SessionCircuitsCompanion.insert(
            sessionId: sessionId,
            circuitNumber: 1,
            startedAt: now,
          ),
        );
    Future<void> log(int exerciseId, DateTime? completedAt) => db
        .into(db.sessionExerciseLogs)
        .insert(
          SessionExerciseLogsCompanion.insert(
            circuitId: circuitId,
            exerciseId: exerciseId,
            position: 0,
            startedAt: now,
            completedAt: Value(completedAt),
          ),
        );
    await log(pushUp, now);
    await log(pushUp, now);
    await log(pushUp, null); // not completed: ignored
    await log(pushUp, now.subtract(const Duration(days: 10))); // too old
    await db
        .into(db.challengeLogs)
        .insert(
          ChallengeLogsCompanion.insert(
            sessionId: sessionId,
            exerciseId: dip,
            reps: const Value(10),
            loggedAt: Value(now),
          ),
        );

    final sets = await repo
        .watchMuscleSets(since: now.subtract(const Duration(days: 7)))
        .first;
    expect(sets, {Muscle.chest: 2.0, Muscle.triceps: 2.0});
  });
}

Future<int> _session(AppDatabase db, DateTime at) async {
  final programId = await db
      .into(db.programs)
      .insert(ProgramsCompanion.insert(name: "P"));
  final workoutId = await db
      .into(db.workouts)
      .insert(
        WorkoutsCompanion.insert(
          programId: programId,
          name: "W",
          sets: 1,
          position: 0,
        ),
      );
  return db
      .into(db.workoutSessions)
      .insert(
        WorkoutSessionsCompanion.insert(
          workoutId: workoutId,
          programId: programId,
          startedAt: at,
        ),
      );
}
