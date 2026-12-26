import 'dart:async';

import 'package:intl/intl.dart' show DateFormat;
import 'package:opennutritracker/core/presentation/main_navigation.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/features/trends/presentation/weekly_nutrients_card.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opennutritracker/core/domain/entity/body_measurement_log_entity.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/core/domain/entity/tracked_day_entity.dart';
import 'package:opennutritracker/core/domain/entity/weight_log_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/stable_range_calc.dart';
import 'package:opennutritracker/core/utils/calc/calendar_day_calc.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/water_format.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/features/measurements/presentation/measurements_history_screen.dart';
import 'package:opennutritracker/features/measurements/presentation/utils/body_measurement_format.dart';
import 'package:opennutritracker/features/measurements/presentation/widgets/body_measurement_trend_chart.dart';
import 'package:opennutritracker/features/measurements/presentation/widgets/measurement_log_sheet.dart';
import 'package:opennutritracker/features/profile/presentation/utils/profile_display_format.dart';
import 'package:opennutritracker/features/profile/presentation/widgets/weight_trend_chart.dart';
import 'package:opennutritracker/features/trends/presentation/bloc/trends_bloc.dart';
import 'package:opennutritracker/features/trends/presentation/trends_calc.dart';
import 'package:opennutritracker/generated/l10n.dart';

class TrendsPage extends StatefulWidget {
  const TrendsPage({super.key});

  @override
  State<TrendsPage> createState() => _TrendsPageState();
}

class _TrendsPageState extends State<TrendsPage> with WidgetsBindingObserver {
  // The main tabs stay mounted between visits. Read newly logged, edited or
  // deleted meals when Trends comes back into view, keeping the chart range.
  final TrendsBloc _trendsBloc = locator<TrendsBloc>();
  Timer? _rollover;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tab = MainNavigationScope.maybeOf(context)?.selectedDestination;
    final visible =
        (tab == null || tab == MainDestination.trends) &&
        (ModalRoute.isCurrentOf(context) ?? true);
    if (visible == _visible) return;
    _visible = visible;
    _rollover?.cancel();
    if (visible) _trendsBloc.refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_visible && state == AppLifecycleState.resumed) _trendsBloc.refresh();
  }

  @override
  void dispose() {
    _rollover?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TrendsBloc>.value(
      value: _trendsBloc,
      child: BlocListener<TrendsBloc, TrendsState>(
        listener: (context, state) {
          _rollover?.cancel();
          if (_visible && state is TrendsLoaded) {
            _rollover = Timer(
              DayBoundaryCalc.untilNextDay(state.dayStartOffsetMinutes),
              _trendsBloc.refresh,
            );
          }
        },
        child: TickerMode(enabled: _visible, child: const _TrendsView()),
      ),
    );
  }
}

class _TrendsView extends StatelessWidget {
  const _TrendsView();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    return BlocBuilder<TrendsBloc, TrendsState>(
      builder: (context, state) {
        if (state is TrendsFailed) {
          return Center(
            child: FilledButton.icon(
              onPressed: context.read<TrendsBloc>().refresh,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(S.of(context).retryLabel),
            ),
          );
        }
        if (state is! TrendsLoaded) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          key: const PageStorageKey('trends'),
          padding: const EdgeInsets.fromLTRB(
            Dimens.spacing16,
            Dimens.spacing8,
            Dimens.spacing16,
            Dimens.spacing32,
          ),
          children: [
            _StreakCard(stats: state.foodStreak, palette: palette),
            const SizedBox(height: Dimens.spacing16),
            if (state.weeklyNutrients != null) ...[
              WeeklyNutrientsCard(
                summary: state.weeklyNutrients!,
                visibility: state.nutrientVisibility,
              ),
              const SizedBox(height: Dimens.spacing16),
            ],
            _RangeSelector(rangeDays: state.rangeDays),
            const SizedBox(height: Dimens.spacing16),
            _CaloriesTrendCard(
              today: state.logicalToday,
              foodByDay: state.foodByDay,
              goalDays: state.goalDays,
              rangeDays: state.windowDays,
              palette: palette,
            ),
            const SizedBox(height: Dimens.spacing16),
            _MacrosTrendCard(
              foodByDay: state.foodByDay,
              goalDays: state.goalDays,
              palette: palette,
            ),
            const SizedBox(height: Dimens.spacing16),
            if (state.showWaterTracking) ...[
              _WaterTrendCard(
                today: state.logicalToday,
                waterByDay: state.waterByDay,
                imperial: state.usesImperialFoodUnits,
                goalMl: state.waterGoalMl,
                rangeDays: state.windowDays,
                palette: palette,
              ),
              const SizedBox(height: Dimens.spacing16),
            ],
            _WeightCard(
              entries: state.weight,
              bodyWeightUnit: state.bodyWeightUnit,
              weightCorridorLowerKg: state.weightCorridorLowerKg,
              weightCorridorUpperKg: state.weightCorridorUpperKg,
              rangeDays: state.windowDays,
              palette: palette,
              usesImperialLengthUnits: state.usesImperialLengthUnits,
            ),
            const SizedBox(height: Dimens.spacing16),
            _MeasurementsCard(
              entries: state.measurements,
              bodyWeightUnit: state.bodyWeightUnit,
              usesImperialLengthUnits: state.usesImperialLengthUnits,
              rangeDays: state.windowDays,
              palette: palette,
            ),
          ],
        );
      },
    );
  }
}

class _RangeSelector extends StatelessWidget {
  final int rangeDays;
  const _RangeSelector({required this.rangeDays});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        identifier: 'trends-range-selector',
        child: SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            const ButtonSegment(value: 7, label: Text('7d')),
            const ButtonSegment(value: 30, label: Text('30d')),
            const ButtonSegment(value: 90, label: Text('90d')),
            // 0 is the "All" sentinel; the bloc resolves it to the full span.
            ButtonSegment(value: 0, label: Text(S.of(context).allItemsLabel)),
          ],
          selected: {rangeDays},
          onSelectionChanged: (s) => context.read<TrendsBloc>().add(
            LoadTrendsEvent(rangeDays: s.first),
          ),
        ),
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  final FoodStreak stats;
  final AppPalette palette;
  const _StreakCard({required this.stats, required this.palette});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final text = Theme.of(context).textTheme;
    final delta = stats.weekDelta;

    return AppCard(
      padding: const EdgeInsets.all(Dimens.spacing20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(Dimens.spacing12),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.local_fire_department_rounded,
              color: accent,
              size: 28,
            ),
          ),
          const SizedBox(width: Dimens.spacing16),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${stats.current}',
                  key: const Key('food-streak-current'),
                  style: text.headlineSmall,
                ),
                Text(
                  S.of(context).trendsDayStreakLabel,
                  style: text.bodyMedium?.copyWith(color: palette.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (delta != 0) ...[
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _WeekDeltaChip(delta: delta, palette: palette),
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  '${S.of(context).trendsBestStreakLabel} ${stats.longest}',
                  key: const Key('food-streak-best'),
                  textAlign: TextAlign.end,
                  style: text.bodySmall?.copyWith(color: palette.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Week-over-week change in days with food logged, shown as a coloured arrow + number
/// (locale-neutral — no wording needed).
class _WeekDeltaChip extends StatelessWidget {
  final int delta;
  final AppPalette palette;
  const _WeekDeltaChip({required this.delta, required this.palette});

  @override
  Widget build(BuildContext context) {
    final up = delta > 0;
    final color = up ? palette.proteinColor : palette.fatColor;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimens.spacing12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: Dimens.borderRadiusS,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
            color: color,
            size: 16,
          ),
          const SizedBox(width: 2),
          Text(
            '${delta.abs()}',
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _CaloriesTrendCard extends StatelessWidget {
  final DateTime today;
  final Map<DateTime, DailyFoodTotals> foodByDay;
  final List<TrackedDayEntity> goalDays;
  final int rangeDays;
  final AppPalette palette;
  const _CaloriesTrendCard({
    required this.today,
    required this.foodByDay,
    required this.goalDays,
    required this.rangeDays,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final accent = Theme.of(context).colorScheme.primary;
    final energyUnit = EnergyDisplay.unitLabel(context);
    final factor = EnergyDisplay.convert(context, 1);
    final goalsByDay = {
      for (final d in goalDays) DateTime(d.day.year, d.day.month, d.day.day): d,
    };
    final start = CalendarDayCalc.addDays(today, 1 - rangeDays);
    final dates = DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final spots = <FlSpot>[];
    final goals = <double>[];
    for (int i = 0; i < rangeDays; i++) {
      final day = CalendarDayCalc.addDays(start, i);
      spots.add(FlSpot(i.toDouble(), (foodByDay[day]?.kcal ?? 0) * factor));
      final goal = goalsByDay[day]?.calorieGoal;
      if (goal != null && goal > 0) goals.add(goal * factor);
    }
    final avgGoal = goals.isEmpty
        ? 0.0
        : goals.reduce((a, b) => a + b) / goals.length;
    final maxTracked = spots.fold<double>(0, (m, s) => s.y > m ? s.y : m);
    final maxY =
        [maxTracked, avgGoal].reduce((a, b) => a > b ? a : b) * 1.15 + 1;

    return AppCard(
      padding: const EdgeInsets.all(Dimens.spacing20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${S.of(context).mealEnergyLabel} ($energyUnit)',
            style: text.titleMedium,
          ),
          const SizedBox(height: Dimens.spacing20),
          Semantics(
            label: '${S.of(context).mealEnergyLabel} ($energyUnit)',
            child: SizedBox(
              height: 140,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: (rangeDays - 1).toDouble(),
                  minY: 0,
                  maxY: maxY,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItems: (spots) => [
                        for (final s in spots)
                          LineTooltipItem(
                            '${dates.format(CalendarDayCalc.addDays(start, s.x.round()))}\n'
                            '${s.y.round()} $energyUnit',
                            text.labelMedium ?? const TextStyle(),
                          ),
                      ],
                    ),
                  ),
                  // Dashed average-goal reference: the line above/below it reads
                  // as days over / under goal at a glance.
                  extraLinesData: avgGoal <= 0
                      ? const ExtraLinesData()
                      : ExtraLinesData(
                          horizontalLines: [
                            HorizontalLine(
                              y: avgGoal,
                              color: palette.textMuted,
                              strokeWidth: 1.2,
                              dashArray: const [6, 4],
                            ),
                          ],
                        ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: accent,
                      barWidth: 3,
                      dotData: FlDotData(show: rangeDays <= 7),
                      belowBarData: BarAreaData(
                        show: true,
                        color: accent.withValues(alpha: 0.12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WaterTrendCard extends StatelessWidget {
  final DateTime today;
  final Map<DateTime, int> waterByDay;
  final int goalMl;
  final bool imperial;
  final int rangeDays;
  final AppPalette palette;
  const _WaterTrendCard({
    required this.today,
    required this.waterByDay,
    required this.goalMl,
    required this.imperial,
    required this.rangeDays,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final strings = S.of(context);
    final text = Theme.of(context).textTheme;
    final color = palette.proteinColor;
    final unit = imperial ? strings.flOzUnit : strings.mlLabel;
    double display(int ml) =>
        imperial ? UnitCalc.mlToFlOz(ml.toDouble()) : ml.toDouble();
    final goal = display(goalMl);
    final spots = <FlSpot>[];
    var sum = 0;
    var loggedDays = 0;
    for (int i = 0; i < rangeDays; i++) {
      final day = CalendarDayCalc.addDays(today, i + 1 - rangeDays);
      final ml = waterByDay[DateTime(day.year, day.month, day.day)] ?? 0;
      spots.add(FlSpot(i.toDouble(), display(ml)));
      if (ml > 0) {
        sum += ml;
        loggedDays++;
      }
    }
    final avg = loggedDays == 0 ? 0 : (sum / loggedDays).round();
    final averageLabel = imperial
        ? '${display(avg).round()} / ${goal.round()} $unit'
        : strings.waterTotalLabel(
            WaterFormat.litresText(avg),
            WaterFormat.litresText(goalMl),
          );
    final maxWater = spots.fold<double>(0, (m, s) => s.y > m ? s.y : m);
    final maxY = [maxWater, goal].reduce((a, b) => a > b ? a : b) * 1.15 + 1;

    return AppCard(
      padding: const EdgeInsets.all(Dimens.spacing20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(strings.trendsWaterLabel, style: text.titleMedium),
              ),
              Flexible(
                child: Text(
                  averageLabel,
                  style: text.bodySmall?.copyWith(
                    color: palette.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Dimens.spacing20),
          Semantics(
            label: strings.trendsWaterLabel,
            child: SizedBox(
              height: 140,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: (rangeDays - 1).toDouble(),
                  minY: 0,
                  maxY: maxY,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (spots) => [
                        for (final s in spots)
                          LineTooltipItem(
                            '${s.y.round()} $unit',
                            text.labelMedium ?? const TextStyle(),
                          ),
                      ],
                    ),
                  ),
                  extraLinesData: goalMl <= 0
                      ? const ExtraLinesData()
                      : ExtraLinesData(
                          horizontalLines: [
                            HorizontalLine(
                              y: goal,
                              color: palette.textMuted,
                              strokeWidth: 1.2,
                              dashArray: const [6, 4],
                            ),
                          ],
                        ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: color,
                      barWidth: 3,
                      dotData: FlDotData(show: rangeDays <= 7),
                      belowBarData: BarAreaData(
                        show: true,
                        color: color.withValues(alpha: 0.12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MacrosTrendCard extends StatelessWidget {
  final Map<DateTime, DailyFoodTotals> foodByDay;
  final List<TrackedDayEntity> goalDays;
  final AppPalette palette;
  const _MacrosTrendCard({
    required this.foodByDay,
    required this.goalDays,
    required this.palette,
  });

  double _avg(Iterable<double?> values) {
    final present = values.whereType<double>().toList();
    if (present.isEmpty) return 0;
    return present.reduce((a, b) => a + b) / present.length;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final rows = [
      (
        S.of(context).carbsLabel,
        _avg(foodByDay.values.map((d) => d.carbs)),
        _avg(
          goalDays
              .map((d) => d.carbsGoal)
              .where((goal) => goal != null && goal > 0),
        ),
        palette.carbs,
      ),
      (
        S.of(context).fatLabel,
        _avg(foodByDay.values.map((d) => d.fat)),
        _avg(
          goalDays
              .map((d) => d.fatGoal)
              .where((goal) => goal != null && goal > 0),
        ),
        palette.fat,
      ),
      (
        S.of(context).proteinLabel,
        _avg(foodByDay.values.map((d) => d.protein)),
        _avg(
          goalDays
              .map((d) => d.proteinGoal)
              .where((goal) => goal != null && goal > 0),
        ),
        palette.protein,
      ),
    ];
    return AppCard(
      padding: const EdgeInsets.all(Dimens.spacing20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Average intake vs goal over the window — daily-average macros.
          Text(S.of(context).trendsDailyAverageLabel, style: text.titleMedium),
          const SizedBox(height: Dimens.spacing16),
          for (final (label, intake, goal, color) in rows) ...[
            Row(
              children: [
                // Expanded rather than a bare Text plus Spacer — see
                // activity_vertial_list.dart. A long macro label ("Kohlen-
                // hydrate") at a large text scale would otherwise push the
                // row past its width instead of ellipsizing.
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelMedium,
                  ),
                ),
                const SizedBox(width: Dimens.spacing8),
                Text(
                  '${intake.toInt()} / ${goal.toInt()} g',
                  style: text.bodySmall?.copyWith(
                    color: palette.textStrong,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: goal <= 0 ? 0 : (intake / goal).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: palette.surfaceMuted,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
            const SizedBox(height: Dimens.spacing16),
          ],
        ],
      ),
    );
  }
}

class _WeightCard extends StatelessWidget {
  final List<WeightLogEntity> entries;
  final BodyWeightUnit bodyWeightUnit;
  final double weightCorridorLowerKg;
  final double weightCorridorUpperKg;
  final int rangeDays;
  final AppPalette palette;
  final bool usesImperialLengthUnits;
  const _WeightCard({
    required this.entries,
    required this.bodyWeightUnit,
    required this.weightCorridorLowerKg,
    required this.weightCorridorUpperKg,
    required this.rangeDays,
    required this.palette,
    required this.usesImperialLengthUnits,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ratePerWeek = weightTrendRate([
      for (final e in entries) (date: e.date, kg: e.weightKg),
    ]);
    final hasCorridor = weightCorridorLowerKg < weightCorridorUpperKg;
    final corridorRange = hasCorridor
        ? formatBodyWeightRange(
            weightCorridorLowerKg,
            weightCorridorUpperKg,
            bodyWeightUnit,
            kgLabel: S.of(context).kgLabel,
            lbLabel: S.of(context).lbsLabel,
            stLabel: S.of(context).stLabel,
          )
        : null;
    final corridorStatus = hasCorridor && entries.isNotEmpty
        ? StableRangeCalc.classify(
            value: entries.last.weightKg,
            lower: weightCorridorLowerKg,
            upper: weightCorridorUpperKg,
          ).status
        : null;
    return AppCard(
      padding: const EdgeInsets.all(Dimens.spacing20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  S.of(context).weightHistoryWeightLabel,
                  style: text.titleMedium,
                ),
              ),
              Semantics(
                identifier: 'trends-log-weight',
                // Tight bounds: without this the node inherits the whole
                // card's box (the container gotcha) and coordinate taps miss.
                container: true,
                child: IconButton(
                  tooltip: S.of(context).weightHistoryAddEntry,
                  icon: const Icon(Icons.add_rounded),
                  onPressed: () => _logMeasurements(context),
                ),
              ),
            ],
          ),
          if (corridorRange != null)
            Text(
              '${S.of(context).weightCorridorLabel}: $corridorRange'
              '${corridorStatus == null ? '' : ' · ${_corridorStatusLabel(context, corridorStatus)}'}',
              key: const Key('trendsWeightCorridorSummary'),
              style: text.bodySmall?.copyWith(color: palette.textMuted),
            ),
          if (ratePerWeek != null)
            Text(
              _weeklyRateLabel(context, ratePerWeek),
              style: text.bodySmall?.copyWith(color: palette.textMuted),
            ),
          const SizedBox(height: Dimens.spacing12),
          WeightTrendChart(
            entries: entries,
            bodyWeightUnit: bodyWeightUnit,
            weightCorridorLowerKg: weightCorridorLowerKg,
            weightCorridorUpperKg: weightCorridorUpperKg,
            windowDays: rangeDays < 30 ? 30 : rangeDays,
          ),
        ],
      ),
    );
  }

  /// Neutral weekly rate of change in the user's selected weight unit.
  String _weeklyRateLabel(BuildContext context, double ratePerWeek) {
    final String rateStr;
    switch (bodyWeightUnit) {
      case BodyWeightUnit.kg:
        final rate = ratePerWeek;
        final sign = rate >= 0 ? '+' : '';
        rateStr = '$sign${rate.toStringAsFixed(1)} ${S.of(context).kgLabel}';
      case BodyWeightUnit.lb:
        final rate = ratePerWeek * 2.20462;
        final sign = rate >= 0 ? '+' : '';
        rateStr = '$sign${rate.toStringAsFixed(1)} ${S.of(context).lbsLabel}';
      case BodyWeightUnit.st:
        // Decimal stones for rate display.
        final rate = ratePerWeek * 2.20462 / 14;
        final sign = rate >= 0 ? '+' : '';
        rateStr = '$sign${rate.toStringAsFixed(2)} ${S.of(context).stLabel}';
    }
    return '$rateStr${S.of(context).trendsPerWeekSuffix}';
  }

  String _corridorStatusLabel(BuildContext context, StableRangeStatus status) {
    switch (status) {
      case StableRangeStatus.below:
        return S.of(context).weightCorridorBelowLabel;
      case StableRangeStatus.within:
        return S.of(context).weightCorridorWithinLabel;
      case StableRangeStatus.above:
        return S.of(context).weightCorridorAboveLabel;
    }
  }

  /// Logs a weight entry from the trends view, reusing the same dialog and
  /// persistence path as the home weight chip, then reloads the trend so the
  /// chart reflects the new point. Keeping weight editable here means it no
  /// longer lives only behind the home widget.
  Future<void> _logMeasurements(BuildContext context) async {
    final trendsBloc = context.read<TrendsBloc>();
    final rangeDays = trendsBloc.state is TrendsLoaded
        ? (trendsBloc.state as TrendsLoaded).rangeDays
        : 7;
    final user = await locator<GetUserUsecase>().getUserData();
    if (!context.mounted) return;
    final saved = await showMeasurementLogSheet(
      context,
      currentWeightKg: user.weightKG,
      bodyWeightUnit: bodyWeightUnit,
      usesImperialLengthUnits: usesImperialLengthUnits,
    );
    if (!saved) return;
    final updated = await locator<GetUserUsecase>().getUserData();
    await locator<ProfileBloc>().updateUser(updated);
    if (context.mounted) {
      trendsBloc.add(LoadTrendsEvent(rangeDays: rangeDays));
    }
  }
}

class _MeasurementsCard extends StatefulWidget {
  final List<BodyMeasurementLogEntity> entries;
  final BodyWeightUnit bodyWeightUnit;
  final bool usesImperialLengthUnits;
  final int rangeDays;
  final AppPalette palette;

  const _MeasurementsCard({
    required this.entries,
    required this.bodyWeightUnit,
    required this.usesImperialLengthUnits,
    required this.rangeDays,
    required this.palette,
  });

  @override
  State<_MeasurementsCard> createState() => _MeasurementsCardState();
}

class _MeasurementsCardState extends State<_MeasurementsCard> {
  BodyMeasurementType _selected = BodyMeasurementType.waist;

  String _label(BuildContext context, BodyMeasurementType type) {
    return switch (type) {
      BodyMeasurementType.waist => S.of(context).measurementsWaist,
      BodyMeasurementType.hips => S.of(context).measurementsHips,
      BodyMeasurementType.chest => S.of(context).measurementsChest,
      BodyMeasurementType.arm => S.of(context).measurementsArm,
      BodyMeasurementType.thigh => S.of(context).measurementsThigh,
      BodyMeasurementType.bodyFat => S.of(context).measurementsBodyFat,
    };
  }

  List<({DateTime date, double value})> _points(BodyMeasurementType type) {
    final points = [
      for (final entry in widget.entries)
        if (entry.valueFor(type) != null)
          (date: entry.date, value: entry.valueFor(type)!),
    ];
    points.sort((a, b) => a.date.compareTo(b.date));
    return points;
  }

  String? _latest(BodyMeasurementType type) {
    final points = _points(type);
    if (points.isEmpty) return null;
    return formatBodyMeasurementValue(
      points.last.value,
      type,
      imperial: widget.usesImperialLengthUnits,
      cmLabel: S.of(context).cmLabel,
      inLabel: S.of(context).inLabel,
    );
  }

  Future<void> _log() async {
    final trendsBloc = context.read<TrendsBloc>();
    final selectedRange = trendsBloc.state is TrendsLoaded
        ? (trendsBloc.state as TrendsLoaded).rangeDays
        : 7;
    final user = await locator<GetUserUsecase>().getUserData();
    if (!mounted) return;
    final saved = await showMeasurementLogSheet(
      context,
      currentWeightKg: user.weightKG,
      bodyWeightUnit: widget.bodyWeightUnit,
      usesImperialLengthUnits: widget.usesImperialLengthUnits,
    );
    if (!saved || !mounted) return;
    final updated = await locator<GetUserUsecase>().getUserData();
    await locator<ProfileBloc>().updateUser(updated);
    trendsBloc.add(LoadTrendsEvent(rangeDays: selectedRange));
  }

  Future<void> _viewHistory() async {
    final trendsBloc = context.read<TrendsBloc>();
    final selectedRange = trendsBloc.state is TrendsLoaded
        ? (trendsBloc.state as TrendsLoaded).rangeDays
        : 7;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const MeasurementsHistoryScreen()),
    );
    if (mounted) {
      trendsBloc.add(LoadTrendsEvent(rangeDays: selectedRange));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(Dimens.spacing20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  S.of(context).measurementsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: _viewHistory,
                child: Text(S.of(context).measurementsViewHistory),
              ),
              IconButton(
                tooltip: S.of(context).measurementsLogTitle,
                onPressed: _log,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          if (widget.entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Dimens.spacing24),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.straighten_rounded,
                      size: 36,
                      color: widget.palette.textMuted,
                    ),
                    const SizedBox(height: Dimens.spacing8),
                    Text(
                      S.of(context).measurementsEmpty,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: Dimens.spacing12),
                    FilledButton.icon(
                      onPressed: _log,
                      icon: const Icon(Icons.add_rounded),
                      label: Text(S.of(context).measurementsLogTitle),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Wrap(
              spacing: Dimens.spacing8,
              runSpacing: Dimens.spacing8,
              children: [
                for (final type in BodyMeasurementType.values)
                  ChoiceChip(
                    label: Text(
                      _latest(type) == null
                          ? _label(context, type)
                          : '${_label(context, type)} ${_latest(type)}',
                    ),
                    selected: _selected == type,
                    onSelected: (_) => setState(() => _selected = type),
                  ),
              ],
            ),
            const SizedBox(height: Dimens.spacing12),
            Text(
              _label(context, _selected),
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: widget.palette.textMuted),
            ),
            BodyMeasurementTrendChart(
              entries: widget.entries,
              type: _selected,
              usesImperialLengthUnits: widget.usesImperialLengthUnits,
              windowDays: widget.rangeDays,
            ),
          ],
        ],
      ),
    );
  }
}
