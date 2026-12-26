import 'package:collection/collection.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/data/repository/user_repository.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/utils/calc/calorie_goal_calc.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';

class GetKcalGoalUsecase {
  final UserRepository _userRepository;
  final ConfigRepository _configRepository;
  final UserActivityRepository _userActivityRepository;

  GetKcalGoalUsecase(
    this._userRepository,
    this._configRepository,
    this._userActivityRepository,
  );

  /// Goal for the day an entry belongs to, including only that day's
  /// activity. The food preview uses the same upper bound as Today.
  Future<double> getKcalGoalForEntry(
    DateTime entry, {
    bool useRangeUpper = false,
  }) async {
    final config = await _configRepository.getConfig();
    final day = DayBoundaryCalc.logicalDayOfEntry(
      entry,
      config.dayStartOffsetTotalMinutes,
    );
    final activities = await _userActivityRepository.getAllUserActivityByDate(
      day,
      dayStartOffsetHours: config.dayStartOffsetHours,
      dayStartOffsetMinutes: config.dayStartOffsetMinutes,
    );
    final burned = activities.map((activity) => activity.burnedKcal).sum;
    final upper = config.dailyIntakeUpperKcal;
    if (useRangeUpper && upper != null) return upper + burned;
    return getKcalGoal(totalKcalActivitiesParam: burned);
  }

  Future<double> getKcalGoal({
    UserEntity? userEntity,
    double? totalKcalActivitiesParam,
    double? kcalUserAdjustment,
  }) async {
    final user = userEntity ?? await _userRepository.getUserData();
    final config = await _configRepository.getConfig();
    final totalKcalActivities =
        totalKcalActivitiesParam ??
        (await _userActivityRepository.getAllUserActivityByDate(
          // getAllUserActivityByDate takes a day label and filters through
          // the boundary, so both halves have to be supplied: a raw
          // DateTime.now() with no offset asked for the wall-clock day and
          // ignored the user's configured boundary entirely, which made the
          // kcal goal disagree with the activity list it is derived from.
          DayBoundaryCalc.currentLogicalDayLabel(
            config.dayStartOffsetHours,
            config.dayStartOffsetMinutes,
          ),
          dayStartOffsetHours: config.dayStartOffsetHours,
          dayStartOffsetMinutes: config.dayStartOffsetMinutes,
        )).map((activity) => activity.burnedKcal).toList().sum;
    return CalorieGoalCalc.getTotalKcalGoal(
      user,
      totalKcalActivities,
      kcalUserAdjustment: config.userKcalAdjustment,
      caloriesTaperEnabled: user.caloriesTaperEnabled,
    );
  }
}
