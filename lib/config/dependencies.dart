import "package:get_it/get_it.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:workout_tracker/data/models/exercises.dart";
import "package:workout_tracker/data/models/workout.dart";
import "package:workout_tracker/data/repositories/body_weight_repo.dart";
import "package:workout_tracker/data/repositories/challenge_repo.dart";
import "package:workout_tracker/data/repositories/exercise_repo.dart";
import "package:workout_tracker/data/repositories/program_repo.dart";
import "package:workout_tracker/data/repositories/schedule_repo.dart";
import "package:workout_tracker/data/repositories/session_repo.dart";
import "package:workout_tracker/data/repositories/stats_repo.dart";
import "package:workout_tracker/data/repositories/streak_repo.dart";
import "package:workout_tracker/data/repositories/workout_repo.dart";
import "package:workout_tracker/data/services/backup_service.dart";
import "package:workout_tracker/data/services/shared_preference_service.dart";
import "package:workout_tracker/data/services/sound_service.dart";
import "package:workout_tracker/data/services/streak_service.dart";
import "package:workout_tracker/database/database.dart";
import "package:workout_tracker/ui/exercises/view_models/exercise_detail_view_model.dart";
import "package:workout_tracker/ui/exercises/view_models/exercise_form_view_model.dart";
import "package:workout_tracker/ui/exercises/view_models/exercise_list_view_model.dart";
import "package:workout_tracker/ui/history/view_models/history_view_model.dart";
import "package:workout_tracker/ui/home/view_models/body_weight_view_model.dart";
import "package:workout_tracker/ui/home/view_models/home_view_model.dart";
import "package:workout_tracker/ui/home/view_models/muscle_heatmap_view_model.dart";
import "package:workout_tracker/ui/home/view_models/stats_view_model.dart";
import "package:workout_tracker/ui/more/view_models/more_view_model.dart";
import "package:workout_tracker/ui/more/view_models/schedule_view_model.dart";
import "package:workout_tracker/ui/programs/view_models/challenge_view_model.dart";
import "package:workout_tracker/ui/programs/view_models/program_detail_view_model.dart";
import "package:workout_tracker/ui/programs/view_models/programs_view_model.dart";
import "package:workout_tracker/ui/programs/view_models/workout_view_model.dart";
import "package:workout_tracker/ui/session/view_models/workout_session_view_model.dart";

final getIt = GetIt.instance;

Future<void> setupDependencies() async {
  // DB
  getIt.registerLazySingleton<AppDatabase>(AppDatabase.new);
  // Opening the database runs beforeOpen, which keeps built-in exercises in
  // sync on every app start.
  await getIt<AppDatabase>().customSelect("SELECT 1").get();

  // Shared Preference
  final prefs = await SharedPreferences.getInstance();

  // Services
  getIt.registerSingleton<SharedPreferenceService>(
    SharedPreferenceService(prefs),
  );
  getIt.registerLazySingleton<BackupService>(
    () => BackupService(getIt<AppDatabase>(), getIt<SharedPreferenceService>()),
  );
  getIt.registerSingleton<SoundService>(SoundService());
  getIt.registerLazySingleton<ScheduleRepo>(
    () => ScheduleRepo(getIt<AppDatabase>()),
  );
  getIt.registerSingleton<StreakService>(
    StreakService(getIt<AppDatabase>(), getIt<ScheduleRepo>()),
  );

  // Repositories
  getIt.registerLazySingleton<ExerciseRepo>(
    () => ExerciseRepo(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<ProgramRepo>(
    () => ProgramRepo(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<WorkoutRepo>(
    () => WorkoutRepo(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<SessionRepo>(
    () => SessionRepo(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<StreakRepo>(
    () => StreakRepo(getIt<AppDatabase>(), getIt<SessionRepo>()),
  );
  getIt.registerLazySingleton<StatsRepo>(StatsRepo.new);
  getIt.registerLazySingleton<BodyWeightRepo>(
    () => BodyWeightRepo(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<ChallengeRepo>(
    () => ChallengeRepo(getIt<AppDatabase>()),
  );

  // ViewModels
  getIt.registerFactory<MoreViewModel>(
    () => MoreViewModel(
      getIt<ExerciseRepo>(),
      getIt<SharedPreferenceService>(),
      getIt<BackupService>(),
    ),
  );
  getIt.registerLazySingleton<ScheduleViewModel>(
    () => ScheduleViewModel(getIt<ScheduleRepo>()),
  );
  getIt.registerFactory<ExerciseListViewModel>(
    () => ExerciseListViewModel(getIt<ExerciseRepo>()),
  );
  getIt.registerFactoryParam<ExerciseDetailViewModel, int, void>(
    (exerciseId, _) => ExerciseDetailViewModel(
      getIt<ExerciseRepo>(),
      getIt<SessionRepo>(),
      getIt<WorkoutRepo>(),
      exerciseId,
    ),
  );
  getIt.registerFactory<ExerciseFormViewModel>(
    () => ExerciseFormViewModel(getIt<ExerciseRepo>()),
  );
  getIt.registerFactory<ProgramsViewModel>(
    () => ProgramsViewModel(getIt<ProgramRepo>()),
  );
  getIt.registerLazySingleton<ProgramDetailViewModel>(
    () => ProgramDetailViewModel(
      getIt<ProgramRepo>(),
      getIt<WorkoutRepo>(),
      getIt<SharedPreferenceService>(),
    ),
  );
  getIt.registerFactory<WorkoutViewModel>(
    () => WorkoutViewModel(
      getIt<WorkoutRepo>(),
      getIt<ExerciseRepo>(),
      getIt<SharedPreferenceService>(),
    ),
  );
  getIt.registerFactoryParam<ChallengeViewModel, WorkoutWithExercises, int>(
    (workout, programId) => ChallengeViewModel(
      getIt<ChallengeRepo>(),
      getIt<StreakService>(),
      getIt<SharedPreferenceService>(),
    )..init(workout, programId),
  );
  getIt.registerLazySingleton<HomeViewModel>(
    () => HomeViewModel(
      getIt<ProgramRepo>(),
      getIt<WorkoutRepo>(),
      getIt<StreakRepo>(),
      getIt<ScheduleRepo>(),
      getIt<SharedPreferenceService>(),
    ),
  );
  getIt.registerLazySingleton<HistoryViewModel>(
    () => HistoryViewModel(getIt<SessionRepo>()),
  );
  getIt.registerFactory<StatsViewModel>(
    () => StatsViewModel(getIt<StatsRepo>(), getIt<SessionRepo>()),
  );
  getIt.registerFactory<MuscleHeatmapViewModel>(
    () => MuscleHeatmapViewModel(getIt<ExerciseRepo>()),
  );
  getIt.registerLazySingleton<BodyWeightViewModel>(
    () => BodyWeightViewModel(getIt<BodyWeightRepo>()),
  );
  getIt.registerFactoryParam<
    WorkoutSessionViewModel,
    WorkoutSessionArgs,
    AppDatabase?
  >(
    (args, db) => WorkoutSessionViewModel(
      args: args,
      sharedPreferenceService: getIt<SharedPreferenceService>(),
      soundService: getIt<SoundService>(),
      database: db ?? getIt<AppDatabase>(),
      streakService: getIt<StreakService>(),
    ),
  );
}
