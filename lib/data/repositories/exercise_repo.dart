import "package:drift/drift.dart";
import "package:workout_tracker/data/models/built_in_exercises.dart";
import "package:workout_tracker/data/models/exercises.dart";
import "package:workout_tracker/data/models/muscles.dart";
import "package:workout_tracker/database/database.dart";

class ExerciseRepo {
  new(this._db);

  final AppDatabase _db;

  Stream<int?> watchExerciseCount() {
    final query = _db.exercises.count();
    return query.watchSingleOrNull();
  }

  Future<List<ExerciseType>> getSupportedTypes(int exerciseId) async {
    final query = _db.select(_db.exerciseSupportedTypes)
      ..where((row) => row.exerciseId.equals(exerciseId))
      ..orderBy([(row) => OrderingTerm(expression: row.type)]);

    return (await query.get()).map((row) => row.type).toList();
  }

  Stream<List<ExerciseWithTypes>> watchAllExercisesWithTypes() {
    final query =
        _db.select(_db.exercises).join([
          leftOuterJoin(
            _db.exerciseSupportedTypes,
            _db.exerciseSupportedTypes.exerciseId.equalsExp(_db.exercises.id),
          ),
          leftOuterJoin(
            _db.exerciseMuscles,
            _db.exerciseMuscles.exerciseId.equalsExp(_db.exercises.id),
          ),
        ])..orderBy([
          OrderingTerm(expression: _db.exercises.name),
          OrderingTerm(expression: _db.exerciseSupportedTypes.type),
          OrderingTerm(expression: _db.exerciseMuscles.muscle),
        ]);

    return query.watch().map((rows) {
      final exercises = <int, _ExerciseGrouping>{};
      for (final row in rows) {
        final exercise = row.readTable(_db.exercises);
        final grouping = exercises.putIfAbsent(
          exercise.id,
          () => _ExerciseGrouping(exercise),
        );
        // Both child tables are joined, so rows are their cross product:
        // sets drop the repeats.
        final supportedType = row.readTableOrNull(_db.exerciseSupportedTypes);
        if (supportedType != null) {
          grouping.supportedTypes.add(supportedType.type);
        }
        final muscle = row.readTableOrNull(_db.exerciseMuscles);
        if (muscle != null) {
          grouping.muscles[muscle.muscle] = muscle.role;
        }
      }

      return exercises.values.map((grouping) {
        return ExerciseWithTypes(
          exercise: grouping.exercise,
          supportedTypes: grouping.supportedTypes.toList(),
          muscles: {
            for (final muscle in Muscle.values)
              muscle: ?grouping.muscles[muscle],
          },
        );
      }).toList();
    });
  }

  Stream<ExerciseWithTypes?> watchExerciseWithTypes(int id) {
    return watchAllExercisesWithTypes().map((list) {
      for (final exercise in list) {
        if (exercise.exercise.id == id) return exercise;
      }
      return null;
    });
  }

  /// Workouts whose template includes [exerciseId], ordered by program and
  /// workout position.
  Stream<List<ExerciseUsage>> watchExerciseUsages(int exerciseId) {
    // Count earlier workouts in the same program so the day number matches
    // the program detail list even when deletions left position gaps.
    final earlier = _db.alias(_db.workouts, "earlier");
    final precedingCount = subqueryExpression<int>(
      _db.selectOnly(earlier)
        ..addColumns([earlier.id.count()])
        ..where(
          earlier.programId.equalsExp(_db.workouts.programId) &
              earlier.position.isSmallerThan(_db.workouts.position),
        ),
    );
    final query =
        _db.selectOnly(_db.workoutExercises, distinct: true).join([
            innerJoin(
              _db.workouts,
              _db.workouts.id.equalsExp(_db.workoutExercises.workoutId),
            ),
            innerJoin(
              _db.programs,
              _db.programs.id.equalsExp(_db.workouts.programId),
            ),
          ])
          ..addColumns([
            _db.workouts.id,
            _db.workouts.name,
            _db.programs.id,
            _db.programs.name,
            precedingCount,
          ])
          ..where(_db.workoutExercises.exerciseId.equals(exerciseId))
          ..orderBy([
            OrderingTerm(expression: _db.programs.name),
            OrderingTerm(expression: _db.workouts.position),
          ]);

    return query.watch().map((rows) {
      return [
        for (final row in rows)
          ExerciseUsage(
            workoutId: row.read(_db.workouts.id)!,
            workoutName: row.read(_db.workouts.name)!,
            programId: row.read(_db.programs.id)!,
            programName: row.read(_db.programs.name)!,
            dayNumber: row.read(precedingCount)! + 1,
          ),
      ];
    });
  }

  /// Weighted set count per muscle since [since]: every completed circuit set
  /// and challenge entry counts 1 for its exercise's primary muscles and 0.5
  /// for secondary ones. Muscles with no sets are absent.
  Stream<Map<Muscle, double>> watchMuscleSets({
    required DateTime since,
  }) async* {
    yield await _loadMuscleSets(since);
    final updates = _db.tableUpdates(
      TableUpdateQuery.onAllTables([
        _db.sessionExerciseLogs,
        _db.challengeLogs,
        _db.exerciseMuscles,
      ]),
    );
    await for (final _ in updates) {
      yield await _loadMuscleSets(since);
    }
  }

  Future<Map<Muscle, double>> _loadMuscleSets(DateTime since) async {
    final muscles = _db.exerciseMuscles;
    final logs = _db.sessionExerciseLogs;
    final challenges = _db.challengeLogs;
    final logCount = logs.id.count();
    final challengeCount = challenges.id.count();

    final logRows =
        await (_db.selectOnly(logs).join([
                innerJoin(
                  muscles,
                  muscles.exerciseId.equalsExp(logs.exerciseId),
                ),
              ])
              ..addColumns([muscles.muscle, muscles.role, logCount])
              ..where(logs.completedAt.isBiggerOrEqualValue(since))
              ..groupBy([muscles.muscle, muscles.role]))
            .get();
    final challengeRows =
        await (_db.selectOnly(challenges).join([
                innerJoin(
                  muscles,
                  muscles.exerciseId.equalsExp(challenges.exerciseId),
                ),
              ])
              ..addColumns([muscles.muscle, muscles.role, challengeCount])
              ..where(challenges.loggedAt.isBiggerOrEqualValue(since))
              ..groupBy([muscles.muscle, muscles.role]))
            .get();

    final sets = <Muscle, double>{};
    void add(TypedResult row, Expression<int> count) {
      final muscle = row.readWithConverter(muscles.muscle)!;
      final role = row.readWithConverter(muscles.role)!;
      final weight = switch (role) {
        MuscleRole.primary => 1.0,
        MuscleRole.secondary => 0.5,
      };
      sets[muscle] = (sets[muscle] ?? 0) + row.read(count)! * weight;
    }

    for (final row in logRows) {
      add(row, logCount);
    }
    for (final row in challengeRows) {
      add(row, challengeCount);
    }
    return sets;
  }

  Future<int> addExercise({
    required String name,
    String? description,
    required List<ExerciseType> types,
    bool isBilateral = false,
    Map<Muscle, MuscleRole> muscles = const {},
  }) async {
    if (types.isEmpty) {
      throw ArgumentError.value(types, "types", "Select at least one type");
    }
    final trimmedName = name.trim();
    if (_isBuiltInName(trimmedName)) {
      throw StateError("That name belongs to a built-in exercise");
    }
    final trimmedDescription = description?.trim();
    final companion = ExercisesCompanion.insert(
      name: trimmedName,
      description: Value(
        trimmedDescription?.isNotEmpty == true ? trimmedDescription : null,
      ),
      isBilateral: Value(isBilateral),
    );

    return _db.transaction(() async {
      final exerciseId = await _db.into(_db.exercises).insert(companion);
      for (final type in types.toSet()) {
        await _db
            .into(_db.exerciseSupportedTypes)
            .insert(
              ExerciseSupportedTypesCompanion.insert(
                exerciseId: exerciseId,
                type: type,
              ),
            );
      }
      await _insertMuscles(exerciseId, muscles);
      return exerciseId;
    });
  }

  Future<void> updateExercise({
    required int id,
    required String name,
    String? description,
    required List<ExerciseType> types,
    required bool isBilateral,
    required Map<Muscle, MuscleRole> muscles,
  }) async {
    if (types.isEmpty) {
      throw ArgumentError.value(types, "types", "Select at least one type");
    }
    final trimmedName = name.trim();
    if (_isBuiltInName(trimmedName)) {
      throw StateError("That name belongs to a built-in exercise");
    }
    final existing = await (_db.select(
      _db.exercises,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    if (existing?.isBuiltIn == true) {
      throw StateError("Built-in exercises cannot be edited");
    }
    final trimmedDescription = description?.trim();
    final companion = ExercisesCompanion(
      name: Value(trimmedName),
      description: Value(
        trimmedDescription?.isNotEmpty == true ? trimmedDescription : null,
      ),
      isBilateral: Value(isBilateral),
      updatedAt: Value(DateTime.now()),
    );

    await _db.transaction(() async {
      await (_db.update(
        _db.exercises,
      )..where((tbl) => tbl.id.equals(id))).write(companion);
      await (_db.delete(
        _db.exerciseSupportedTypes,
      )..where((row) => row.exerciseId.equals(id))).go();
      for (final type in types.toSet()) {
        await _db
            .into(_db.exerciseSupportedTypes)
            .insert(
              ExerciseSupportedTypesCompanion.insert(
                exerciseId: id,
                type: type,
              ),
            );
      }
      await (_db.delete(
        _db.exerciseMuscles,
      )..where((row) => row.exerciseId.equals(id))).go();
      await _insertMuscles(id, muscles);
    });
  }

  Future<void> _insertMuscles(
    int exerciseId,
    Map<Muscle, MuscleRole> muscles,
  ) async {
    for (final MapEntry(key: muscle, value: role) in muscles.entries) {
      await _db
          .into(_db.exerciseMuscles)
          .insert(
            ExerciseMusclesCompanion.insert(
              exerciseId: exerciseId,
              muscle: muscle,
              role: role,
            ),
          );
    }
  }

  Future<void> addSupportedType(int exerciseId, ExerciseType type) async {
    await _db
        .into(_db.exerciseSupportedTypes)
        .insertOnConflictUpdate(
          ExerciseSupportedTypesCompanion.insert(
            exerciseId: exerciseId,
            type: type,
          ),
        );
  }

  Future<void> removeSupportedType(int exerciseId, ExerciseType type) async {
    await _db.transaction(() async {
      final supportedTypes = await getSupportedTypes(exerciseId);
      if (!supportedTypes.contains(type)) {
        return;
      }
      if (supportedTypes.length == 1) {
        throw StateError("An exercise must support at least one type");
      }
      await (_db.delete(_db.exerciseSupportedTypes)..where(
            (row) =>
                row.exerciseId.equals(exerciseId) & row.type.equals(type.index),
          ))
          .go();
    });
  }

  Future<void> deleteExercise(int id) async {
    final existing = await (_db.select(
      _db.exercises,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    if (existing?.isBuiltIn == true) {
      throw StateError("Built-in exercises cannot be deleted");
    }
    await (_db.delete(_db.exercises)..where((tbl) => tbl.id.equals(id))).go();
  }

  bool _isBuiltInName(String name) {
    final normalized = normalizeExerciseName(name);
    return builtInExercises.any(
      (exercise) => exercise.normalizedName == normalized,
    );
  }
}

class _ExerciseGrouping {
  new(this.exercise);

  final Exercise exercise;
  final Set<ExerciseType> supportedTypes = {};
  final Map<Muscle, MuscleRole> muscles = {};
}
