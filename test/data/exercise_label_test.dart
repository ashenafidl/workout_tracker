import "package:flutter_test/flutter_test.dart";
import "package:workout_tracker/data/models/exercises.dart";
import "package:workout_tracker/utils/exercise_label.dart";

void main() {
  group("splitSideTarget", () {
    test("keeps the whole target for one side", () {
      expect(splitSideTarget(10, 1), [10]);
    });

    test("halves the target, giving the remainder to the left", () {
      expect(splitSideTarget(100, 2), [50, 50]);
      expect(splitSideTarget(101, 2), [51, 50]);
    });
  });

  group("perSideTargetLabel", () {
    test("is null for a single side", () {
      expect(
        perSideTargetLabel(type: ExerciseType.reps, sides: 1, targetReps: 10),
        isNull,
      );
    });

    test("shows an even split per side", () {
      expect(
        perSideTargetLabel(type: ExerciseType.reps, sides: 2, targetReps: 20),
        "10 reps per side",
      );
    });

    test("shows an uneven split left and right", () {
      expect(
        perSideTargetLabel(type: ExerciseType.reps, sides: 2, targetReps: 21),
        "11 reps left · 10 reps right",
      );
    });

    test("splits durations", () {
      expect(
        perSideTargetLabel(
          type: ExerciseType.duration,
          sides: 2,
          targetDurationSeconds: 60,
        ),
        "30s per side",
      );
    });
  });
}
