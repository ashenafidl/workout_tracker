import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";
import "package:workout_tracker/data/models/built_in_exercises.dart";
import "package:workout_tracker/data/models/exercises.dart";
import "package:workout_tracker/data/models/muscles.dart";
import "package:workout_tracker/data/repositories/exercise_repo.dart";
import "package:workout_tracker/data/repositories/workout_repo.dart";
import "package:workout_tracker/database/database.dart";

void main() {
  late AppDatabase db;
  late ExerciseRepo repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = ExerciseRepo(db);
  });

  tearDown(() => db.close());

  test("normalizes exercise names for collision matching", () {
    expect(normalizeExerciseName("  Bodyweight   SQUAT  "), "bodyweight squat");
    expect(normalizeExerciseName("Body-Weight Squat"), "body-weight squat");
  });

  test("built-in definitions expose their animation asset filename", () {
    final builtIn = builtInExerciseForName("  BODYWEIGHT   squat ");
    expect(builtIn, isNotNull);
    expect(builtIn!.animationFile, "body.glb");
    expect(builtInExerciseForName("Push up"), isNull);
  });

  test("fresh database seeds the demo exercise with full metadata", () async {
    final exercise = await (db.select(
      db.exercises,
    )..where((row) => row.name.equals("Bodyweight Squat"))).getSingle();

    expect(exercise.isBuiltIn, true);
    expect(exercise.animationName, "Armature|Squat");
    expect(exercise.description, contains("lower your hips"));
    expect(exercise.isBilateral, false);

    final withTypes = await repo.watchExerciseWithTypes(exercise.id).first;
    expect(withTypes!.supportedTypes, [
      ExerciseType.reps,
      ExerciseType.duration,
    ]);
    expect(withTypes.muscles, {
      Muscle.quads: MuscleRole.primary,
      Muscle.glutes: MuscleRole.secondary,
    });
  });

  test("built-in exercises cannot be edited or deleted", () async {
    final builtIn = await (db.select(
      db.exercises,
    )..where((row) => row.isBuiltIn.equals(true))).getSingle();

    expect(
      () => repo.updateExercise(
        id: builtIn.id,
        name: "Renamed",
        types: [ExerciseType.reps],
        isBilateral: false,
        muscles: const {},
      ),
      throwsStateError,
    );
    expect(() => repo.deleteExercise(builtIn.id), throwsStateError);
  });

  test("users cannot create exercises with a built-in name", () async {
    expect(
      () => repo.addExercise(
        name: "  bodyweight   squat  ",
        types: [ExerciseType.reps],
      ),
      throwsStateError,
    );
  });

  test("sync reapplies defaults to a converted exercise", () async {
    final builtIn = await (db.select(
      db.exercises,
    )..where((row) => row.isBuiltIn.equals(true))).getSingle();
    await db.syncBuiltInExercises();

    final after = await (db.select(
      db.exercises,
    )..where((row) => row.id.equals(builtIn.id))).getSingle();
    expect(after.name, "Bodyweight Squat");
    expect(after.animationName, "Armature|Squat");
    expect(await db.select(db.exerciseSupportedTypes).get(), hasLength(2));
    expect(await db.select(db.exerciseMuscles).get(), hasLength(2));
  });

  test("workout details carry built-in muscles for the session view", () async {
    final builtIn = await (db.select(
      db.exercises,
    )..where((row) => row.isBuiltIn.equals(true))).getSingle();
    final programId = await db
        .into(db.programs)
        .insert(ProgramsCompanion.insert(name: "Program"));
    final workoutId = await db
        .into(db.workouts)
        .insert(
          WorkoutsCompanion.insert(
            programId: programId,
            name: "Workout",
            sets: 1,
            position: 0,
          ),
        );
    await db
        .into(db.workoutExercises)
        .insert(
          WorkoutExercisesCompanion.insert(
            workoutId: workoutId,
            exerciseId: builtIn.id,
            position: 0,
          ),
        );

    final workouts = await WorkoutRepo(db)
        .watchWorkoutsForProgram(programId)
        .first;
    expect(workouts.single.exercises.single.muscles, {
      Muscle.quads: MuscleRole.primary,
      Muscle.glutes: MuscleRole.secondary,
    });
  });
}
