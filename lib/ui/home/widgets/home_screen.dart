import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:workout_tracker/config/dependencies.dart";
import "package:workout_tracker/data/repositories/schedule_repo.dart";
import "package:workout_tracker/data/repositories/streak_repo.dart";
import "package:workout_tracker/ui/home/view_models/home_view_model.dart";
import "package:workout_tracker/ui/home/widgets/stats_section.dart";
import "package:workout_tracker/ui/home/widgets/streak_calendar_sheet.dart";
import "package:workout_tracker/ui/home/widgets/streak_counter.dart";
import "package:workout_tracker/ui/home/widgets/todays_workout_card.dart";

class HomeScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final HomeViewModel vm = getIt<HomeViewModel>();

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text("Home"),
          actions: [
            StreakCounter(
              currentStreak: vm.displayStreak,
              isStreakCountedToday: vm.isStreakCountedToday,
              onTap: () => _showStreakSheet(context, vm),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: _buildBody(context, vm),
      ),
    );
  }

  void _showStreakSheet(BuildContext context, HomeViewModel vm) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (context) => StreakCalendarSheet(
        currentStreak: vm.displayStreak,
        longestStreak: vm.streakStats?.longestStreak ?? 0,
        isStreakCountedToday: vm.isStreakCountedToday,
        dailyActivityStream: getIt<StreakRepo>().watchDailyActivity(),
        scheduleStream: getIt<ScheduleRepo>().watchSchedule(),
      ),
    );
  }
}

Widget _buildBody(BuildContext context, HomeViewModel vm) {
  if (vm.isLoading) {
    return const Center(child: CircularProgressIndicator());
  }

  return ListView(
    children: [
      _buildTodaySection(context, vm),
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: StatsSection(),
      ),
    ],
  );
}

Widget _buildTodaySection(BuildContext context, HomeViewModel vm) {
  if (vm.activeProgram == null) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          const Text("No active program"),
          TextButton(
            onPressed: () => StatefulNavigationShell.of(context).goBranch(1),
            child: const Text("Browse programs"),
          ),
        ],
      ),
    );
  }

  final workout = vm.todaysWorkout;
  if (workout == null) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(child: Text("No workouts in this program")),
    );
  }

  return TodaysWorkoutCard(
    workout: workout,
    programName: vm.activeProgram!.name,
    totalWorkouts: vm.totalWorkouts,
    isDoneToday: vm.isDoneToday,
  );
}
