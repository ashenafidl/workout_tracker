import "package:go_router/go_router.dart";
import "package:intl/intl.dart";
import "package:material_ui/material_ui.dart";
import "package:phosphor_icons/phosphor_icons.dart";
import "package:workout_tracker/config/dependencies.dart";
import "package:workout_tracker/core/widgets/body_map/muscle_summary.dart";
import "package:workout_tracker/core/widgets/custom_badge.dart";
import "package:workout_tracker/core/widgets/exercise_animation.dart";
import "package:workout_tracker/core/widgets/slide_pages.dart";
import "package:workout_tracker/core/widgets/workout_preview_sheet.dart";
import "package:workout_tracker/data/models/built_in_exercises.dart";
import "package:workout_tracker/data/models/exercise_activity.dart";
import "package:workout_tracker/data/models/exercise_camera_angle.dart";
import "package:workout_tracker/data/models/exercises.dart";
import "package:workout_tracker/data/models/muscles.dart";
import "package:workout_tracker/data/models/workout.dart";
import "package:workout_tracker/ui/exercises/view_models/exercise_detail_view_model.dart";
import "package:workout_tracker/ui/exercises/widgets/exercise_form_sheet.dart";
import "package:workout_tracker/utils/format_time.dart";

class ExerciseDetailScreen extends StatefulWidget {
  const new({super.key, required this.exerciseId});

  final int exerciseId;

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  late final ExerciseDetailViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = getIt<ExerciseDetailViewModel>(param1: widget.exerciseId);
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _edit(ExerciseWithTypes exercise) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => ExerciseFormSheet(exercise: exercise),
    );
  }

  Future<void> _previewWorkout(ExerciseUsage usage) async {
    final workout = await _vm.loadWorkout(usage);
    if (!mounted) return;
    if (workout == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Workout not found")));
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => WorkoutPreviewSheet(
        workout: workout,
        programName: usage.programName,
        dayNumber: usage.dayNumber,
        // Navigate with the screen's context; the sheet's is gone after pop.
        onEdit: () => _editWorkout(workout),
        onOpenProgram: () => context.push("/programs/${usage.programId}"),
      ),
    );
  }

  void _editWorkout(WorkoutWithExercises workoutWithExercises) {
    final details = workoutWithExercises.workout;
    context.push(
      "/programs/workout",
      extra: WorkoutScreenArgs(
        programId: details.programId,
        workoutId: details.id,
        initialName: details.name,
        initialSets: details.sets,
        initialKind: details.kind,
        initialRestDurationSeconds: details.restDurationSeconds,
        initialExercises: workoutWithExercises.exercises,
      ),
    );
  }

  Future<void> _delete(ExerciseWithTypes exercise) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Delete exercise?"),
        content: Text("\"${exercise.exercise.name}\" will be removed."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final deleted = await _vm.deleteExercise();
    if (!mounted) return;
    if (deleted) {
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Unable to delete: exercise is used in workouts or history",
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        if (_vm.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final exercise = _vm.exercise;
        if (exercise == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text("Exercise not found")),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(exercise.exercise.name),
            actions: [
              if (!exercise.exercise.isBuiltIn) ...[
                IconButton(
                  tooltip: "Edit exercise",
                  icon: const PhosphorIcon(PhosphorIconsDuotone.pencilSimple),
                  onPressed: () => _edit(exercise),
                ),
                IconButton(
                  tooltip: "Delete exercise",
                  icon: const PhosphorIcon(PhosphorIconsDuotone.trash),
                  onPressed: () => _delete(exercise),
                ),
              ],
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            children: [
              _ExerciseMediaCard(
                exercise: exercise,
                onEdit: () => _edit(exercise),
              ),
              _DetailsCard(exercise: exercise),
              _SummaryCard(summary: _vm.summary),
              if (_vm.usages.isNotEmpty)
                _UsagesCard(usages: _vm.usages, onTap: _previewWorkout),
              const _SectionLabel("Activity"),
              if (_vm.activity.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    "No completed sessions with this exercise yet.",
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                for (final entry in _vm.activity) _ActivityCard(entry: entry),
            ],
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const new(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}

class _ExerciseMediaCard extends StatelessWidget {
  const new({required this.exercise, required this.onEdit});

  final ExerciseWithTypes exercise;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final builtIn = builtInExerciseForName(exercise.exercise.name);
    final animationName = exercise.exercise.animationName;
    final animationFile = builtIn?.animationFile;

    final pages = <Widget>[
      if (animationName != null && animationFile != null)
        _AnimationPage(
          animationName: animationName,
          animationFile: animationFile,
          initialCamera: builtIn?.initialCamera,
        ),
      _MusclesPage(muscles: exercise.muscles, onEdit: onEdit),
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: .antiAlias,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: SlidePages(height: 320, pages: pages),
      ),
    );
  }
}

class _AnimationPage extends StatelessWidget {
  const new({
    required this.animationName,
    required this.animationFile,
    this.initialCamera,
  });

  final String animationName;
  final String animationFile;
  final ExerciseCameraAngle? initialCamera;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            "Animation",
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        Expanded(
          child: ExerciseAnimation(
            animationName: animationName,
            animationFile: animationFile,
            initialCamera: initialCamera,
          ),
        ),
      ],
    );
  }
}

class _MusclesPage extends StatelessWidget {
  const new({required this.muscles, required this.onEdit});

  final Map<Muscle, MuscleRole> muscles;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text("Target muscles", style: theme.textTheme.titleSmall),
          const SizedBox(height: 12),
          if (muscles.isEmpty)
            Row(
              children: [
                Expanded(
                  child: Text(
                    "No muscles set.",
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                TextButton(onPressed: onEdit, child: const Text("Add")),
              ],
            )
          else
            MuscleSummary(muscles: muscles),
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const new({required this.exercise});

  final ExerciseWithTypes exercise;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description = exercise.exercise.description;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              description ?? "No description",
              style: description == null
                  ? theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    )
                  : theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (exercise.exercise.isBuiltIn)
                  const CustomBadge(label: "Built-in", tone: .tertiary),
                for (final type in exercise.supportedTypes)
                  CustomBadge(label: type.name, icon: type.icon),
                if (exercise.exercise.isBilateral)
                  const CustomBadge(
                    label: "Bilateral",
                    icon: PhosphorIconsDuotone.arrowsLeftRight,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              "Added ${DateFormat("d MMM yyyy").format(exercise.exercise.createdAt)}",
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const new({required this.summary});

  final ExerciseActivitySummary summary;

  @override
  Widget build(BuildContext context) {
    final lastPerformedAt = summary.lastPerformedAt;
    final bestReps = summary.bestReps;
    final bestDuration = summary.bestDurationSeconds;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 24,
          runSpacing: 16,
          children: [
            _SummaryStat(label: "Sessions", value: "${summary.sessionCount}"),
            _SummaryStat(label: "Sets", value: "${summary.setCount}"),
            if (summary.totalReps > 0)
              _SummaryStat(label: "Total reps", value: "${summary.totalReps}"),
            if (summary.totalDurationSeconds > 0)
              _SummaryStat(
                label: "Total time",
                value: formatDuration(
                  Duration(seconds: summary.totalDurationSeconds),
                ),
              ),
            if (bestReps != null)
              _SummaryStat(label: "Best set", value: "$bestReps reps"),
            if (bestDuration != null)
              _SummaryStat(
                label: "Longest set",
                value: formatDuration(Duration(seconds: bestDuration)),
              ),
            _SummaryStat(
              label: "Last done",
              value: lastPerformedAt == null
                  ? "Never"
                  : DateFormat("d MMM").format(lastPerformedAt),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const new({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: .min,
      children: [
        Text(value, style: theme.textTheme.titleMedium),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _UsagesCard extends StatelessWidget {
  const new({required this.usages, required this.onTap});

  final List<ExerciseUsage> usages;
  final ValueChanged<ExerciseUsage> onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel("Used in"),
        Card(
          margin: const EdgeInsets.only(bottom: 8),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final usage in usages)
                ListTile(
                  dense: true,
                  leading: const PhosphorIcon(PhosphorIconsDuotone.barbell),
                  title: Text(usage.workoutName),
                  subtitle: Text(
                    "Day ${usage.dayNumber} · ${usage.programName}",
                  ),
                  onTap: () => onTap(usage),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const new({required this.entry});

  final ExerciseActivityEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final completedAt = entry.session.completedAt!;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.workoutName,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.programName,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  DateFormat("EEE d MMM, HH:mm").format(completedAt),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final set in entry.sets) _SetChip(set: set)],
            ),
          ],
        ),
      ),
    );
  }
}

class _SetChip extends StatelessWidget {
  const new({required this.set});

  final ExerciseActivitySet set;

  String get _value => switch (set.type) {
    ExerciseType.reps => "${set.reps ?? 0} reps",
    ExerciseType.duration => formatDuration(
      Duration(seconds: set.durationSeconds ?? 0),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final circuitNumber = set.circuitNumber;
    final side = set.side;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: .circular(8),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          if (circuitNumber != null) ...[
            Text(
              "C$circuitNumber",
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(_value, style: theme.textTheme.labelMedium),
          if (side != null) CustomBadge(label: side.shortLabel),
        ],
      ),
    );
  }
}
