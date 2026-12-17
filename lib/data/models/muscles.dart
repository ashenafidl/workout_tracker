/// Which body-map view a muscle is drawn on.
enum BodyView { front, back }

/// Muscle groups an exercise can target.
///
/// Persisted with `intEnum`: never reorder or remove values, only append.
/// [front] and [back] are the body-map overlay ids drawn on each view (wger
/// ids below 100, hand-traced ones from 101).
enum Muscle {
  chest(label: "Chest", front: [4]),
  shoulders(label: "Shoulders", front: [2]),
  biceps(label: "Biceps", front: [1, 13]),
  triceps(label: "Triceps", back: [5]),
  forearms(label: "Forearms", front: [101], back: [102]),
  abs(label: "Abs", front: [6]),
  obliques(label: "Obliques", front: [14]),
  serratus(label: "Serratus", front: [3]),
  traps(label: "Traps", back: [9]),
  lats(label: "Lats", back: [12]),
  lowerBack(label: "Lower back", back: [103]),
  glutes(label: "Glutes", back: [8]),
  quads(label: "Quads", front: [10]),
  hamstrings(label: "Hamstrings", back: [11]),
  calves(label: "Calves", back: [7, 15]),
  adductors(label: "Adductors", front: [104]);

  new({required this.label, this.front = const [], this.back = const []});

  final String label;
  final List<int> front;
  final List<int> back;

  List<int> overlaysFor(BodyView view) => switch (view) {
    BodyView.front => front,
    BodyView.back => back,
  };
}

/// How much an exercise works a muscle. Persisted with `intEnum`: append only.
enum MuscleRole {
  primary(label: "Primary"),
  secondary(label: "Secondary");

  new({required this.label});

  final String label;
}
