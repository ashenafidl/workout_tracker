import "package:drift/drift.dart";
import "package:drift_dev/api/migrations_native.dart";
import "package:flutter_test/flutter_test.dart";
import "package:workout_tracker/data/models/exercises.dart";
import "package:workout_tracker/database/database.dart";

import "generated/schema.dart";
import "generated/schema_v1.dart" as v1;
import "generated/schema_v2.dart" as v2;
import "generated/schema_v3.dart" as v3;
import "generated/schema_v4.dart" as v4;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group("simple database migrations", () {
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group("from $fromVersion", () {
        for (final toVersion in versions.skip(i + 1)) {
          test("to $toVersion", () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  test("v1 to v2 keeps challenge history and adds empty visits", () async {
    const timestamp = 1764000000;

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.exercises, [
          const v1.ExercisesData(
            id: 1,
            name: "Push up",
            isBilateral: 0,
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
        ]);
        batch.insertAll(oldDb.programs, [
          const v1.ProgramsData(
            id: 1,
            name: "Program",
            isActive: 1,
            createdAt: timestamp,
          ),
        ]);
        batch.insertAll(oldDb.workouts, [
          const v1.WorkoutsData(
            id: 1,
            programId: 1,
            name: "Challenge",
            kind: 1,
            sets: 1,
            position: 0,
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
        ]);
        batch.insertAll(oldDb.workoutSessions, [
          const v1.WorkoutSessionsData(
            id: 1,
            workoutId: 1,
            programId: 1,
            startedAt: timestamp,
            completedAt: timestamp + 600,
          ),
        ]);
        batch.insertAll(oldDb.challengeLogs, [
          const v1.ChallengeLogsData(
            id: 1,
            sessionId: 1,
            exerciseId: 1,
            exerciseType: 0,
            reps: 10,
            loggedAt: timestamp + 60,
          ),
        ]);
        batch.insertAll(oldDb.streakStats, [
          const v1.StreakStatsData(id: 1, currentStreak: 1, longestStreak: 1),
        ]);
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.challengeLogs).get(), [
          const v2.ChallengeLogsData(
            id: 1,
            sessionId: 1,
            exerciseId: 1,
            exerciseType: 0,
            reps: 10,
            loggedAt: timestamp + 60,
          ),
        ]);
        expect(await newDb.select(newDb.workoutSessions).get(), hasLength(1));
        expect(await newDb.select(newDb.streakStats).get(), hasLength(1));
        expect(await newDb.select(newDb.challengeScreenVisits).get(), isEmpty);
      },
    );
  });

  test("v2 to v3 keeps exercises and adds empty exercise muscles", () async {
    const timestamp = 1764000000;

    await verifier.testWithDataIntegrity(
      oldVersion: 2,
      newVersion: 3,
      createOld: v2.DatabaseAtV2.new,
      createNew: v3.DatabaseAtV3.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.exercises, [
          const v2.ExercisesData(
            id: 1,
            name: "Push up",
            description: "Chest to floor",
            isBilateral: 0,
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
        ]);
        batch.insertAll(oldDb.exerciseSupportedTypes, [
          const v2.ExerciseSupportedTypesData(exerciseId: 1, type: 0),
        ]);
        batch.insertAll(oldDb.streakStats, [
          const v2.StreakStatsData(id: 1, currentStreak: 0, longestStreak: 0),
        ]);
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.exercises).get(), [
          const v3.ExercisesData(
            id: 1,
            name: "Push up",
            description: "Chest to floor",
            isBilateral: 0,
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
        ]);
        expect(
          await newDb.select(newDb.exerciseSupportedTypes).get(),
          hasLength(1),
        );
        expect(await newDb.select(newDb.exerciseMuscles).get(), isEmpty);
        expect(await newDb.select(newDb.streakStats).get(), hasLength(1));
      },
    );
  });

  test("v3 to v4 adds built-in columns and seeds the demo exercise", () async {
    const timestamp = 1764000000;

    await verifier.testWithDataIntegrity(
      oldVersion: 3,
      newVersion: 4,
      createOld: v3.DatabaseAtV3.new,
      createNew: v4.DatabaseAtV4.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.exercises, [
          const v3.ExercisesData(
            id: 1,
            name: "Push up",
            description: "Chest to floor",
            isBilateral: 0,
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
        ]);
        batch.insertAll(oldDb.exerciseSupportedTypes, [
          const v3.ExerciseSupportedTypesData(exerciseId: 1, type: 0),
        ]);
        batch.insertAll(oldDb.exerciseMuscles, [
          const v3.ExerciseMusclesData(exerciseId: 1, muscle: 0, role: 0),
        ]);
        batch.insertAll(oldDb.streakStats, [
          const v3.StreakStatsData(id: 1, currentStreak: 0, longestStreak: 0),
        ]);
      },
      validateItems: (newDb) async {
        final exercises = await (newDb.select(
          newDb.exercises,
        )..orderBy([(row) => OrderingTerm(expression: row.id)])).get();
        expect(exercises.map((row) => row.name), [
          "Push up",
          "Bodyweight Squat",
        ]);
        final pushUp = exercises.first;
        expect(pushUp.description, "Chest to floor");
        expect(pushUp.isBuiltIn, 0);
        final builtIn = exercises.last;
        expect(builtIn.isBuiltIn, 1);
        expect(builtIn.animationName, "Armature|Squat");
        expect(
          await newDb.select(newDb.exerciseSupportedTypes).get(),
          hasLength(3),
        );
        expect(await newDb.select(newDb.exerciseMuscles).get(), hasLength(3));
      },
    );
  });

  test("v3 to v4 converts a matching user exercise in place", () async {
    const timestamp = 1764000000;
    final schema = await verifier.schemaAt(3);
    final oldDb = v3.DatabaseAtV3(schema.newConnection());
    await oldDb.batch((batch) {
      batch.insert(
        oldDb.exercises,
        const v3.ExercisesData(
          id: 42,
          name: "  bodyweight   SQUAT  ",
          description: "Old description",
          isBilateral: 0,
          createdAt: timestamp,
          updatedAt: timestamp,
        ),
      );
      batch.insert(
        oldDb.exerciseSupportedTypes,
        const v3.ExerciseSupportedTypesData(exerciseId: 42, type: 1),
      );
    });
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    final exercises = await db.select(db.exercises).get();

    expect(exercises, hasLength(1));
    final converted = exercises.single;
    expect(converted.id, 42);
    expect(converted.name, "Bodyweight Squat");
    expect(converted.description, isNot("Old description"));
    expect(converted.isBuiltIn, true);
    expect(converted.animationName, "Armature|Squat");
    final types = await (db.select(
      db.exerciseSupportedTypes,
    )..orderBy([(row) => OrderingTerm(expression: row.type)])).get();
    expect(types.map((row) => row.type), [
      ExerciseType.reps,
      ExerciseType.duration,
    ]);
  });
}
