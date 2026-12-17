import "dart:async";

import "package:flutter/foundation.dart";
import "package:workout_tracker/data/models/muscles.dart";
import "package:workout_tracker/data/repositories/exercise_repo.dart";

enum HeatmapPeriod {
  week(label: "7 days", days: 7),
  month(label: "30 days", days: 30);

  new({required this.label, required this.days});

  final String label;
  final int days;
}

/// Weighted sets per muscle over a selectable trailing period.
class MuscleHeatmapViewModel extends ChangeNotifier {
  new(this._exerciseRepository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    _subscribe();
  }

  final ExerciseRepo _exerciseRepository;
  final DateTime Function() _clock;
  StreamSubscription<Map<Muscle, double>>? _subscription;

  HeatmapPeriod _period = HeatmapPeriod.week;
  HeatmapPeriod get period => _period;
  set period(HeatmapPeriod value) {
    if (value == _period) return;
    _period = value;
    notifyListeners();
    _subscribe();
  }

  Map<Muscle, double> _sets = const {};
  Map<Muscle, double> get sets => _sets;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  double get maxSets => _sets.values.fold(0, (a, b) => a > b ? a : b);

  /// Muscles with sets, most worked first.
  List<MapEntry<Muscle, double>> get ranked =>
      _sets.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

  void _subscribe() {
    _subscription?.cancel();
    final now = _clock();
    // Whole days: today plus the previous days - 1.
    final since = DateTime(now.year, now.month, now.day - (_period.days - 1));
    _subscription = _exerciseRepository.watchMuscleSets(since: since).listen((
      sets,
    ) {
      _sets = sets;
      _isLoading = false;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
