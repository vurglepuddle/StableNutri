import 'package:opennutritracker/features/cycle/data/cycle_repository.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:opennutritracker/core/data/health/health_connect_service.dart';
import 'package:opennutritracker/core/data/health/health_steps_sync.dart';
import 'package:opennutritracker/core/data/repository/daily_steps_repository.dart';
import 'package:get_it/get_it.dart';
import 'package:opennutritracker/core/data/data_source/config_data_source.dart';
import 'package:opennutritracker/core/data/data_source/body_measurement_log_data_source.dart';
import 'package:opennutritracker/core/data/data_source/custom_activity_template_data_source.dart';
import 'package:opennutritracker/core/data/data_source/remote_search_cache_data_source.dart';
import 'package:opennutritracker/core/data/data_source/custom_meal_data_source.dart';
import 'package:opennutritracker/core/data/data_source/recipe_data_source.dart';
import 'package:opennutritracker/core/data/data_source/intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/physical_activity_data_source.dart';
import 'package:opennutritracker/core/data/data_source/profile_data_source.dart';
import 'package:opennutritracker/core/data/data_source/tracked_day_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_data_source.dart';
import 'package:opennutritracker/core/data/data_source/water_intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/weight_log_data_source.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/body_measurement_log_repository.dart';
import 'package:opennutritracker/core/data/repository/custom_activity_template_repository.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/data/repository/physical_activity_repository.dart';
import 'package:opennutritracker/core/data/repository/profile_repository.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/data/repository/tracked_day_repository.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/data/repository/user_repository.dart';
import 'package:opennutritracker/core/data/repository/water_intake_repository.dart';
import 'package:opennutritracker/core/data/repository/weight_log_repository.dart';
import 'package:opennutritracker/core/domain/usecase/add_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_body_measurement_log_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_custom_activity_template_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_user_activity_usercase.dart';
import 'package:opennutritracker/core/domain/usecase/add_user_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_weight_log_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/compute_recipe_nutrition_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/create_profile_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_all_user_data_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_body_measurement_log_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_profile_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_custom_activity_template_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_recipe_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/merge_custom_meals_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_user_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_weight_log_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_all_recipes_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_body_measurement_log_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_custom_activity_templates_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_recent_ingredients_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_physical_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_recipe_by_id_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_weight_log_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/save_recipe_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/send_intake_to_profiles_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/switch_profile_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_profile_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_user_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_library_item_usecase.dart';
import 'package:opennutritracker/core/utils/config_initializer.dart';
import 'package:opennutritracker/core/utils/env.dart';
import 'package:opennutritracker/core/utils/food_backend.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/notification_service.dart';
import 'package:opennutritracker/core/utils/profile_bootstrap.dart';
import 'package:opennutritracker/core/utils/ont_image_cache_manager.dart';
import 'package:opennutritracker/core/utils/secure_app_storage_provider.dart';
import 'package:opennutritracker/features/activity_detail/presentation/bloc/activity_detail_bloc.dart';
import 'package:opennutritracker/features/trends/presentation/bloc/trends_bloc.dart';
import 'package:opennutritracker/features/add_activity/presentation/bloc/activities_bloc.dart';
import 'package:opennutritracker/features/add_activity/presentation/bloc/recent_activities_bloc.dart';
import 'package:opennutritracker/features/add_meal/data/data_sources/fdc_data_source.dart';
import 'package:opennutritracker/features/add_meal/data/data_sources/off_data_source.dart';
import 'package:opennutritracker/features/add_meal/data/data_sources/sp_food_data_source.dart';
import 'package:opennutritracker/features/add_meal/data/repository/products_repository.dart';
import 'package:opennutritracker/features/add_meal/domain/usecase/search_products_usecase.dart';
import 'package:opennutritracker/features/add_meal/presentation/bloc/add_meal_bloc.dart';
import 'package:opennutritracker/features/add_meal/presentation/bloc/food_bloc.dart';
import 'package:opennutritracker/features/add_meal/presentation/bloc/products_bloc.dart';
import 'package:opennutritracker/features/add_meal/presentation/bloc/recent_meal_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/edit_meal/presentation/bloc/edit_meal_bloc.dart';
import 'package:opennutritracker/features/fasting/data/data_source/fasting_data_source.dart';
import 'package:opennutritracker/features/fasting/data/repository/fasting_repository.dart';
import 'package:opennutritracker/features/fasting/domain/usecase/acknowledge_fasting_warning_usecase.dart';
import 'package:opennutritracker/features/fasting/domain/usecase/cancel_fasting_usecase.dart';
import 'package:opennutritracker/features/fasting/domain/usecase/complete_fasting_usecase.dart';
import 'package:opennutritracker/features/fasting/domain/usecase/get_active_fasting_session_usecase.dart';
import 'package:opennutritracker/features/fasting/domain/usecase/start_fasting_usecase.dart';
import 'package:opennutritracker/features/fasting/presentation/bloc/fasting_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/meal_detail/domain/get_meal_day_usecase.dart';
import 'package:opennutritracker/features/meal_detail/presentation/bloc/meal_detail_bloc.dart';
import 'package:opennutritracker/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/features/profile/presentation/utils/profile_switch_coordinator.dart';
import 'package:opennutritracker/features/recipes/presentation/bloc/recipe_builder_bloc.dart';
import 'package:opennutritracker/features/recipes/presentation/bloc/recipe_detail_bloc.dart';
import 'package:opennutritracker/features/recipes/presentation/bloc/recipe_ingredient_recent_bloc.dart';
import 'package:opennutritracker/features/recipes/presentation/bloc/recipes_bloc.dart';
import 'package:opennutritracker/features/scanner/data/barcode_list_data_source.dart';
import 'package:opennutritracker/features/scanner/data/metro_data_source.dart';
import 'package:opennutritracker/features/scanner/domain/usecase/attach_barcode_to_meal_usecase.dart';
import 'package:opennutritracker/features/scanner/domain/usecase/find_metro_matches_usecase.dart';
import 'package:opennutritracker/features/scanner/domain/usecase/look_up_barcode_name_usecase.dart';
import 'package:opennutritracker/features/scanner/domain/usecase/search_product_by_barcode_usecase.dart';
import 'package:opennutritracker/features/scanner/presentation/scanner_bloc.dart';
import 'package:opennutritracker/features/settings/domain/usecase/download_sample_csv_usecase.dart';
import 'package:opennutritracker/features/settings/domain/usecase/download_sample_json_usecase.dart';
import 'package:opennutritracker/features/settings/domain/usecase/import_recipes_json_usecase.dart';
import 'package:opennutritracker/features/settings/domain/usecase/export_data_usecase.dart';
import 'package:opennutritracker/features/settings/domain/usecase/import_data_usecase.dart';
import 'package:opennutritracker/features/settings/domain/usecase/import_meals_csv_usecase.dart';
import 'package:opennutritracker/features/settings/domain/usecase/import_meals_json_usecase.dart';
import 'package:opennutritracker/features/settings/domain/usecase/import_recipes_csv_usecase.dart';
import 'package:opennutritracker/features/settings/data/lifesum_import/lifesum_archive_picker.dart';
import 'package:opennutritracker/features/settings/data/lifesum_import/lifesum_import_journal_data_source.dart';
import 'package:opennutritracker/features/settings/data/lifesum_import/lifesum_import_target_data_source.dart';
import 'package:opennutritracker/features/settings/domain/lifesum_import/lifesum_existing_history_loader.dart';
import 'package:opennutritracker/features/settings/domain/lifesum_import/lifesum_import_coordinator.dart';
import 'package:opennutritracker/features/settings/domain/lifesum_import/lifesum_import_executor.dart';
import 'package:opennutritracker/features/settings/domain/lifesum_import/lifesum_tracked_day_plan.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/custom_meals_bloc.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/export_import_bloc.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/lifesum_import_bloc.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/settings_bloc.dart';

final locator = GetIt.instance;

Future<void> initLocator() async {
  // Init secure storage and Hive database;
  final secureAppStorageProvider = SecureAppStorageProvider();
  final hiveDBProvider = HiveDBProvider();
  await hiveDBProvider.initHiveDB(
    await secureAppStorageProvider.getHiveEncryptionKey(),
  );
  // Resolve the active profile and open its box-set (creating the default
  // profile on first run) before anything reads per-profile data.
  await bootstrapActiveProfile(hiveDBProvider, secureAppStorageProvider);
  locator.registerLazySingleton<SecureAppStorageProvider>(
    () => secureAppStorageProvider,
  );
  locator.registerLazySingleton<HiveDBProvider>(() => hiveDBProvider);
  locator.registerLazySingleton<DeleteAllUserDataUsecase>(
    () => DeleteAllUserDataUsecase(locator(), locator(), locator()),
  );

  // Optional food lookup; construct the client only on the first search.
  registerFoodBackend(
    locator,
    url: Env.supabaseProjectUrl,
    anonKey: Env.supabaseProjectAnonKey,
  );

  // Notification service (#312)
  locator.registerLazySingleton<NotificationService>(
    () => NotificationService(),
  );

  locator.registerLazySingleton(() => CycleRepository(locator(), locator()));

  // Cache manager
  locator.registerLazySingleton<CacheManager>(
    () => OntImageCacheManager.instance,
  );

  locator.registerLazySingleton(() => DailyStepsRepository(locator()));
  locator.registerLazySingleton(HealthConnectService.new);
  locator.registerLazySingleton(
    () => HealthStepsSync(
      db: locator(),
      repository: locator(),
      service: locator(),
      getConfig: locator<ConfigRepository>().getConfig,
    ),
  );

  // BLoCs
  locator.registerLazySingleton<OnboardingBloc>(
    () => OnboardingBloc(locator(), locator(), locator()),
  );
  locator.registerLazySingleton<HomeBloc>(
    () => HomeBloc(
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      dailyStepsRepository: locator(),
      healthStepsSync: locator(),
    ),
  );
  locator.registerLazySingleton(() => DiaryBloc(locator(), locator()));
  locator.registerLazySingleton(
    () => CalendarDayBloc(
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      dailyStepsRepository: locator(),
    ),
  );
  locator.registerLazySingleton<ProfileBloc>(
    () => ProfileBloc(locator(), locator(), locator(), locator(), locator()),
  );
  locator.registerLazySingleton<RecipesBloc>(
    () => RecipesBloc(locator(), locator()),
  );
  // Singleton so a unit change in Settings can refresh the live Trends page
  // (it lives in the main IndexedStack and isn't recreated on tab switch).
  locator.registerLazySingleton<TrendsBloc>(
    () => TrendsBloc(
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      intakeRepository: locator<IntakeRepository>(),
    ),
  );
  locator.registerFactory<RecipeBuilderBloc>(
    () => RecipeBuilderBloc(locator(), locator()),
  );
  locator.registerFactory<RecipeDetailBloc>(
    () => RecipeDetailBloc(locator(), locator()),
  );
  locator.registerLazySingleton(
    () => SettingsBloc(
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(), // #173: GetTrackedDayUsecase for nutrient-goal pre-fill
    ),
  );
  locator.registerFactory(
    () => ExportImportBloc(
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
    ),
  );
  locator.registerFactory<LifesumImportBloc>(
    () => LifesumImportBloc(locator()),
  );
  // Lazy singleton: shared between RecipesPage's Custom Meals tab and the
  // create-from-popup flow on the same tab — both must mutate / observe the
  // same instance so the list refreshes after a new entry is created.
  locator.registerLazySingleton<CustomMealsBloc>(
    () =>
        CustomMealsBloc(locator(), locator(), locator(), locator(), locator()),
  );

  locator.registerFactory<ActivitiesBloc>(() => ActivitiesBloc(locator()));
  locator.registerFactory<RecentActivitiesBloc>(
    () => RecentActivitiesBloc(locator()),
  );
  locator.registerFactory<ActivityDetailBloc>(
    () => ActivityDetailBloc(
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
    ),
  );
  locator.registerLazySingleton(() => GetMealDayUsecase(locator(), locator()));
  locator.registerFactory<MealDetailBloc>(
    () => MealDetailBloc(
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      customMealDataSource: locator(),
    ),
  );
  locator.registerFactory<ScannerBloc>(
    () => ScannerBloc(
      locator(),
      locator(),
      lookUpBarcodeNameUseCase: locator(),
      findMetroMatchesUseCase: locator(),
    ),
  );
  locator.registerFactory<EditMealBloc>(
    () => EditMealBloc(locator(), locator()),
  );
  locator.registerFactory<AddMealBloc>(() => AddMealBloc(locator()));
  locator.registerFactory<ProductsBloc>(
    () => ProductsBloc(locator(), locator()),
  );
  locator.registerFactory<FoodBloc>(() => FoodBloc(locator(), locator()));
  locator.registerLazySingleton(
    () => GetRecentIngredientsUsecase(locator(), locator()),
  );
  locator.registerFactory(
    () => RecipeIngredientRecentBloc(locator(), locator()),
  );
  locator.registerFactory(() => RecentMealBloc(locator(), locator()));
  // #84: fasting timer. Factory so the screen-scoped timer and dialog
  // state reset cleanly each time the user opens the screen.
  locator.registerFactory<FastingBloc>(
    () => FastingBloc(
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
    ),
  );

  // UseCases
  locator.registerLazySingleton<GetConfigUsecase>(
    () => GetConfigUsecase(locator()),
  );
  locator.registerLazySingleton<AddConfigUsecase>(
    () => AddConfigUsecase(locator()),
  );
  locator.registerLazySingleton<GetUserUsecase>(
    () => GetUserUsecase(locator()),
  );
  locator.registerLazySingleton<AddUserUsecase>(
    () => AddUserUsecase(locator()),
  );

  // Profiles (#471)
  locator.registerLazySingleton<GetProfilesUsecase>(
    () => GetProfilesUsecase(locator(), locator()),
  );
  locator.registerLazySingleton<CreateProfileUsecase>(
    () => CreateProfileUsecase(locator()),
  );
  locator.registerLazySingleton<SwitchProfileUsecase>(
    () => SwitchProfileUsecase(locator(), locator(), locator()),
  );
  locator.registerLazySingleton<UpdateProfileUsecase>(
    () => UpdateProfileUsecase(locator()),
  );
  locator.registerLazySingleton<DeleteProfileUsecase>(
    () => DeleteProfileUsecase(locator(), locator(), locator()),
  );
  locator.registerLazySingleton<SendIntakeToProfilesUsecase>(
    () => SendIntakeToProfilesUsecase(locator()),
  );
  locator.registerLazySingleton<ProfileSwitchCoordinator>(
    () => ProfileSwitchCoordinator(locator(), locator()),
  );
  locator.registerLazySingleton<SearchProductsUseCase>(
    () => SearchProductsUseCase(
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
    ),
  );
  locator.registerLazySingleton<SearchProductByBarcodeUseCase>(
    () => SearchProductByBarcodeUseCase(
      locator(),
      locator(),
      locator(),
      metroDataSource: locator(),
      getConfigUsecase: locator(),
    ),
  );
  locator.registerLazySingleton<FindMetroMatchesUseCase>(
    () => FindMetroMatchesUseCase(locator(), locator()),
  );
  locator.registerLazySingleton<LookUpBarcodeNameUseCase>(
    () => LookUpBarcodeNameUseCase(locator(), locator()),
  );
  locator.registerLazySingleton<AttachBarcodeToMealUseCase>(
    () => AttachBarcodeToMealUseCase(locator()),
  );
  locator.registerLazySingleton<GetIntakeUsecase>(
    () => GetIntakeUsecase(locator(), locator<RecipeRepository>()),
  );
  locator.registerLazySingleton<AddIntakeUsecase>(
    () => AddIntakeUsecase(locator()),
  );
  locator.registerLazySingleton<DeleteIntakeUsecase>(
    () => DeleteIntakeUsecase(locator()),
  );
  locator.registerLazySingleton<UpdateIntakeUsecase>(
    () => UpdateIntakeUsecase(locator()),
  );
  locator.registerLazySingleton<GetUserActivityUsecase>(
    () => GetUserActivityUsecase(locator()),
  );
  locator.registerLazySingleton<AddUserActivityUsecase>(
    () => AddUserActivityUsecase(locator()),
  );
  locator.registerLazySingleton<DeleteUserActivityUsecase>(
    () => DeleteUserActivityUsecase(locator()),
  );
  locator.registerLazySingleton<UpdateUserActivityUsecase>(
    () => UpdateUserActivityUsecase(locator(), locator()),
  );
  // #70 follow-up: saved Custom activity templates.
  locator.registerLazySingleton<AddCustomActivityTemplateUsecase>(
    () => AddCustomActivityTemplateUsecase(locator()),
  );
  locator.registerLazySingleton<GetCustomActivityTemplatesUsecase>(
    () => GetCustomActivityTemplatesUsecase(locator()),
  );
  locator.registerLazySingleton<DeleteCustomActivityTemplateUsecase>(
    () => DeleteCustomActivityTemplateUsecase(locator()),
  );
  locator.registerLazySingleton<GetPhysicalActivityUsecase>(
    () => GetPhysicalActivityUsecase(locator()),
  );
  locator.registerLazySingleton<GetTrackedDayUsecase>(
    () => GetTrackedDayUsecase(locator()),
  );
  locator.registerLazySingleton<AddTrackedDayUsecase>(
    () => AddTrackedDayUsecase(locator()),
  );
  locator.registerLazySingleton<GetWeightLogUsecase>(
    () => GetWeightLogUsecase(locator()),
  );
  locator.registerLazySingleton<AddWeightLogUsecase>(
    () => AddWeightLogUsecase(locator(), locator()),
  );
  locator.registerLazySingleton<DeleteWeightLogUsecase>(
    () => DeleteWeightLogUsecase(locator()),
  );
  locator.registerLazySingleton<GetBodyMeasurementLogUsecase>(
    () => GetBodyMeasurementLogUsecase(locator()),
  );
  locator.registerLazySingleton<AddBodyMeasurementLogUsecase>(
    () => AddBodyMeasurementLogUsecase(locator()),
  );
  locator.registerLazySingleton<DeleteBodyMeasurementLogUsecase>(
    () => DeleteBodyMeasurementLogUsecase(locator()),
  );
  locator.registerLazySingleton<AddWaterIntakeUsecase>(
    () => AddWaterIntakeUsecase(locator()),
  );
  locator.registerLazySingleton<GetWaterIntakeUsecase>(
    () => GetWaterIntakeUsecase(locator()),
  );
  locator.registerLazySingleton<DeleteWaterIntakeUsecase>(
    () => DeleteWaterIntakeUsecase(locator()),
  );
  locator.registerLazySingleton(
    () => GetKcalGoalUsecase(locator(), locator(), locator()),
  );
  locator.registerLazySingleton(() => GetMacroGoalUsecase(locator()));
  locator.registerLazySingleton(
    () => ExportDataUsecase(
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      dailyStepsRepository: locator(),
    ),
  );
  locator.registerLazySingleton(
    () => ImportDataUsecase(
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      dailyStepsRepository: locator(),
    ),
  );
  locator.registerLazySingleton(() => ImportMealsCsvUsecase(locator()));
  locator.registerLazySingleton(() => ImportRecipesCsvUsecase(locator()));
  locator.registerLazySingleton(() => DownloadSampleCsvUsecase());
  locator.registerLazySingleton(() => DownloadSampleJsonUsecase());
  locator.registerLazySingleton(
    () => ImportMealsJsonUsecase(
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
    ),
  );
  locator.registerLazySingleton(() => ImportRecipesJsonUsecase(locator()));

  // Fasting use cases (#84)
  locator.registerFactory(() => StartFastingUseCase(locator()));
  locator.registerFactory(() => CancelFastingUseCase(locator()));
  locator.registerFactory(() => CompleteFastingUseCase(locator()));
  locator.registerFactory(() => GetActiveFastingSessionUseCase(locator()));
  locator.registerFactory(() => AcknowledgeFastingWarningUseCase(locator()));

  // Recipe use cases
  locator.registerLazySingleton(() => ComputeRecipeNutritionUseCase());
  locator.registerLazySingleton(() => SaveRecipeUseCase(locator(), locator()));
  locator.registerLazySingleton(() => GetAllRecipesUseCase(locator()));
  locator.registerLazySingleton(() => GetRecipeByIdUseCase(locator()));
  locator.registerLazySingleton(() => DeleteRecipeUseCase(locator()));
  locator.registerLazySingleton(
    () => UpdateLibraryItemUsecase(locator(), locator()),
  );
  locator.registerLazySingleton(
    () => MergeCustomMealsUseCase(locator(), locator(), locator()),
  );

  // Repositories
  locator.registerLazySingleton(() => ConfigRepository(locator()));
  locator.registerLazySingleton<UserRepository>(
    () => UserRepository(locator()),
  );
  locator.registerLazySingleton<IntakeRepository>(
    () => IntakeRepository(locator()),
  );
  locator.registerLazySingleton<ProductsRepository>(
    () => ProductsRepository(locator(), locator(), locator()),
  );
  locator.registerLazySingleton<UserActivityRepository>(
    () => UserActivityRepository(locator()),
  );
  locator.registerLazySingleton<PhysicalActivityRepository>(
    () => PhysicalActivityRepository(locator()),
  );
  locator.registerLazySingleton<TrackedDayRepository>(
    () => TrackedDayRepository(locator()),
  );
  locator.registerLazySingleton<WeightLogRepository>(
    () => WeightLogRepository(locator()),
  );
  locator.registerLazySingleton<BodyMeasurementLogRepository>(
    () => BodyMeasurementLogRepository(locator()),
  );
  locator.registerLazySingleton<WaterIntakeRepository>(
    () => WaterIntakeRepository(locator()),
  );
  locator.registerLazySingleton<RecipeRepository>(
    () => RecipeRepository(locator()),
  );
  locator.registerLazySingleton<CustomActivityTemplateRepository>(
    () => CustomActivityTemplateRepository(locator()),
  );
  locator.registerLazySingleton<FastingRepository>(
    () => FastingRepository(locator()),
  );
  locator.registerLazySingleton<ProfileRepository>(
    () => ProfileRepository(locator()),
  );

  // DataSources
  // Per-profile data sources take the provider and resolve the *active*
  // profile's box on each call (see HiveDBProvider). Only the OFF search
  // cache is wired to the fixed global boxes.
  locator.registerLazySingleton(() => ConfigDataSource(hiveDBProvider));
  locator.registerLazySingleton<UserDataSource>(
    () => UserDataSource(hiveDBProvider),
  );
  locator.registerLazySingleton<IntakeDataSource>(
    () => IntakeDataSource(hiveDBProvider),
  );
  locator.registerLazySingleton<UserActivityDataSource>(
    () => UserActivityDataSource(hiveDBProvider),
  );
  locator.registerLazySingleton<PhysicalActivityDataSource>(
    () => PhysicalActivityDataSource(),
  );
  locator.registerLazySingleton<OFFDataSource>(() => OFFDataSource());
  locator.registerLazySingleton<BarcodeListDataSource>(
    () => BarcodeListDataSource(),
  );
  locator.registerLazySingleton<MetroDataSource>(() => MetroDataSource());
  locator.registerLazySingleton<FDCDataSource>(() => FDCDataSource());
  locator.registerLazySingleton<SpFoodDataSource>(() => SpFoodDataSource());
  locator.registerLazySingleton(() => TrackedDayDataSource(hiveDBProvider));
  locator.registerLazySingleton<WeightLogDataSource>(
    () => WeightLogDataSource(hiveDBProvider),
  );
  locator.registerLazySingleton<BodyMeasurementLogDataSource>(
    () => BodyMeasurementLogDataSource(hiveDBProvider),
  );
  locator.registerLazySingleton<WaterIntakeDataSource>(
    () => WaterIntakeDataSource(hiveDBProvider),
  );
  locator.registerLazySingleton(() => CustomMealDataSource(hiveDBProvider));
  locator.registerLazySingleton(() => RecipeDataSource(hiveDBProvider));
  locator.registerLazySingleton(
    () => RemoteSearchCacheDataSource(
      hiveDBProvider.cachedOffMealBox,
      hiveDBProvider.cachedOffMealTimestampsBox,
    ),
  );
  locator.registerLazySingleton<CustomActivityTemplateDataSource>(
    () => CustomActivityTemplateDataSource(hiveDBProvider),
  );
  locator.registerLazySingleton<FastingDataSource>(
    () => FastingDataSource(hiveDBProvider),
  );
  locator.registerLazySingleton<ProfileDataSource>(
    () => ProfileDataSource(hiveDBProvider),
  );

  // Lifesum import coordination is a factory because each preparation owns a
  // single profile-generation token and one explicit confirmation boundary.
  locator.registerFactory<LifesumArchivePicker>(
    FilePickerLifesumArchivePicker.new,
  );
  locator.registerFactory<LifesumImportCoordinator>(() {
    final database = locator<HiveDBProvider>();
    final kcalGoals = locator<GetKcalGoalUsecase>();
    final macroGoals = locator<GetMacroGoalUsecase>();
    return LifesumImportCoordinator(
      database: database,
      picker: locator(),
      historyLoader: LifesumExistingHistoryLoader.fromRepositories(
        database: database,
        intakeRepository: locator(),
        activityRepository: locator(),
        weightRepository: locator(),
        bodyMeasurementRepository: locator(),
        trackedDayRepository: locator(),
        waterRepository: locator(),
        recipeRepository: locator(),
      ),
      loadSettings: () async {
        final config = await locator<ConfigRepository>().getConfig();
        final calorieGoal = await kcalGoals.getKcalGoal(
          totalKcalActivitiesParam: 0,
        );
        final macroValues = await Future.wait<double>(<Future<double>>[
          macroGoals.getCarbsGoal(calorieGoal),
          macroGoals.getFatsGoal(calorieGoal),
          macroGoals.getProteinsGoal(calorieGoal),
        ]);
        return LifesumImportSettingsSnapshot(
          dayStartOffsetMinutes:
              config.dayStartOffsetHours * 60 + config.dayStartOffsetMinutes,
          historicalGoals: LifesumHistoricalGoalSnapshot(
            calorieGoal: calorieGoal,
            carbsGoal: macroValues[0],
            fatGoal: macroValues[1],
            proteinGoal: macroValues[2],
          ),
        );
      },
      createExecutor: () => LifesumImportExecutor(
        journals: LifesumImportJournalDataSource(database),
        targets: LifesumImportTargetDataSource(database),
      ),
    );
  });

  await ensureConfigInitialized(locator());
}
