import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/custom_meal_data_source.dart';
import 'package:opennutritracker/core/data/data_source/remote_search_cache_data_source.dart';
import 'package:opennutritracker/core/data/dbo/meal_dbo.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/add_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/features/meal_detail/domain/get_meal_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_library_item_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/thumbnail_image.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/add_meal/data/repository/products_repository.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/edit_meal/presentation/bloc/edit_meal_bloc.dart';
import 'package:opennutritracker/features/edit_meal/presentation/edit_meal_screen.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/meal_detail/meal_detail_screen.dart';
import 'package:opennutritracker/features/meal_detail/presentation/bloc/meal_detail_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:provider/provider.dart';

import '../helpers/test_l10n.dart';

class _AddIntake extends Fake implements AddIntakeUsecase {
  final saved = <IntakeEntity>[];
  @override
  Future<void> addIntake(IntakeEntity intake) async => saved.add(intake);
}

class _AddDay extends Fake implements AddTrackedDayUsecase {
  final written = Completer<void>();
  @override
  Future<bool> hasTrackedDay(DateTime day) async => true;
  @override
  Future<void> addDayCaloriesTracked(DateTime day, double kcal) async {}
  @override
  Future<void> addDayMacrosTracked(
    DateTime day, {
    double? carbsTracked,
    double? fatTracked,
    double? proteinTracked,
  }) => written.future;
}

class _Home extends Fake implements HomeBloc {
  int refreshes = 0;
  @override
  void add(HomeEvent event) {
    refreshes++;
  }
}

class _Diary extends Fake implements DiaryBloc {
  @override
  void add(DiaryEvent event) {}
}

class _Calendar extends Fake implements CalendarDayBloc {
  @override
  void add(CalendarDayEvent event) {}
}

class _Macros extends Fake implements GetMacroGoalUsecase {}

class _Images extends Fake implements CacheManager {}

class _Goal extends Fake implements GetKcalGoalUsecase {
  @override
  Future<double> getKcalGoalForEntry(
    DateTime entry, {
    bool useRangeUpper = false,
  }) async => 2000;
}

class _Day extends Fake implements GetMealDayUsecase {
  bool duplicate = false;
  final checks = <DateTime>[];
  Completer<double>? pending;
  @override
  Future<double> consumed(DateTime entry, {String? excludingId}) async {
    final held = pending;
    if (held != null) return held.future;
    return DayBoundaryCalc.logicalDayOfEntry(entry, 270).day == 23 ? 100 : 0;
  }

  @override
  Future<bool> contains(
    DateTime entry,
    IntakeTypeEntity type,
    MealEntity meal,
  ) async {
    checks.add(entry);
    return duplicate;
  }
}

class _Config extends Fake implements ConfigEntity {
  @override
  bool get usesImperialFoodUnits => false;
  @override
  bool get showMicronutrients => false;
  @override
  int get dayStartOffsetTotalMinutes => 270;
}

class _GetConfig extends Fake implements GetConfigUsecase {
  @override
  Future<ConfigEntity> getConfig() async => _Config();
}

class _Library extends Fake implements UpdateLibraryItemUsecase {
  _Library(this.saved);
  final MealEntity? saved;
  @override
  MealEntity? getSavedMeal(MealEntity meal) => saved;
}

class _SavedMeals extends Fake implements CustomMealDataSource {
  _SavedMeals(this.existing);
  final MealEntity existing;
  final writes = <String?>[];

  @override
  int get profileGeneration => 1;
  @override
  MealDBO? findMatchingMeal(MealEntity meal) =>
      MealDBO.fromMealEntity(existing);
  @override
  Future<void> saveRemoteMealForOffline(MealEntity meal) async =>
      writes.add(meal.name);
  @override
  Future<void> saveCustomMeal(MealDBO meal) async => writes.add(meal.name);
}

/// Hydration returns the same product, so the screen settles.
class _Products extends Fake implements ProductsRepository {
  _Products(this.meal);

  final MealEntity meal;

  @override
  Future<MealEntity> getOFFProductByBarcode(String barcode) async => meal;
}

class _Cache extends Fake implements RemoteSearchCacheDataSource {
  @override
  MealDBO? getDetailedByBarcode(String code) => null;
  @override
  Future<void> cache(MealDBO meal) async {}
}

MealEntity _meal({String name = 'Steam sweet potato', String? brands}) =>
    MealEntity(
      code: 'potato',
      name: name,
      brands: brands,
      url: null,
      mealQuantity: null,
      mealUnit: 'g',
      servingQuantity: null,
      servingUnit: null,
      servingSize: null,
      nutriments: const MealNutrimentsEntity(
        energyKcal100: 86,
        sodium100: 50,
        carbohydrates100: 20,
        fat100: 0.1,
        proteins100: 1.6,
        sugars100: 4,
        saturatedFat100: 0,
        fiber100: 3,
      ),
      source: MealSourceEntity.off,
      detailed: true,
    );

/// The add-food screen's header sizes itself to the product: no empty frame
/// without a photo, the brand on its own line, and the Open Food Facts
/// notice behind a small (?) instead of a paragraph.
void main() {
  late _Day day;
  late _AddDay totals;
  late _AddIntake adds;
  late _Home home;
  late EnergyUnitProvider energy;
  Future<void> pumpDetail(
    WidgetTester tester,
    MealEntity meal, {
    double textScale = 1,
    DateTime? entry,
    _SavedMeals? saved,
  }) async {
    tester.view.physicalSize = const Size(411, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    day = _Day();
    totals = _AddDay();
    adds = _AddIntake();
    home = _Home();
    final bloc = MealDetailBloc(
      adds,
      totals,
      _Goal(),
      _Macros(),
      day,
      _Products(meal),
      _Cache(),
      customMealDataSource: saved,
    );
    energy = EnergyUnitProvider();
    locator.registerSingleton<HomeBloc>(home);
    locator.registerSingleton<DiaryBloc>(_Diary());
    locator.registerSingleton<CalendarDayBloc>(_Calendar());
    locator.registerSingleton<MealDetailBloc>(bloc);
    locator.registerSingleton<CacheManager>(_Images());
    locator.registerSingleton<GetConfigUsecase>(_GetConfig());
    locator.registerSingleton<UpdateLibraryItemUsecase>(
      _Library(saved?.existing),
    );
    if (saved != null) {
      final editBloc = EditMealBloc(_GetConfig(), saved);
      locator.registerSingleton<EditMealBloc>(editBloc);
      addTearDown(editBloc.close);
    }
    addTearDown(() async {
      await locator.reset();
      await bloc.close();
      energy.dispose();
    });
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: energy,
        child: MaterialApp(
          localizationsDelegates: const [S.delegate],
          supportedLocales: S.supportedLocales,
          routes: {
            NavigationOptions.editMealRoute: (_) => const EditMealScreen(),
          },
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            settings: RouteSettings(
              arguments: MealDetailScreenArguments(
                meal,
                IntakeTypeEntity.lunch,
                entry ?? DateTime(2026, 9, 23),
                false,
              ),
            ),
            builder: (_) => const MealDetailScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a one-off correction keeps its amount and leaves the Library alone',
    (tester) async {
      final saved = _SavedMeals(_meal(name: 'Saved potato'));
      await pumpDetail(tester, _meal(), saved: saved);
      expect(find.text('Saved potato'), findsWidgets);
      await tester.enterText(find.byType(TextFormField).first, '125');
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.edit_rounded));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.labelText == l10nEn.mealNameLabel,
        ),
        'Just this potato',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.byType(Checkbox),
        find.byType(ListView),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10nEn.buttonSaveLabel));
      await tester.pumpAndSettle();
      expect(find.text('Just this potato'), findsWidgets);
      expect(locator<MealDetailBloc>().state.totalKcal, closeTo(107.5, 1e-8));
      totals.written.complete();
      await tester.tap(find.text(l10nEn.addLabel));
      await tester.pumpAndSettle();
      expect(adds.saved.single.meal.name, 'Just this potato');
      expect(adds.saved.single.amount, 125);
      expect(saved.writes, isEmpty);
    },
  );

  testWidgets('a stale Today route follows the day boundary, then saves once', (
    tester,
  ) async {
    var now = DateTime(2026, 9, 24, 4, 29);
    DayBoundaryCalc.clock = () => now;
    addTearDown(() => DayBoundaryCalc.clock = DateTime.now);
    await pumpDetail(tester, _meal(), entry: DateTime(2026, 9, 22, 12));
    expect(
      find.text(l10nEn.mealDetailDayTotalLabel('186', '2000 kcal')),
      findsOneWidget,
    );
    now = DateTime(2026, 9, 24, 4, 30);
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(
      find.text(l10nEn.mealDetailDayTotalLabel('86', '2000 kcal')),
      findsOneWidget,
    );
    energy.updateUsesKilojoules(true);
    await tester.pumpAndSettle();
    expect(
      find.text(l10nEn.mealDetailDayTotalLabel('360', '8368 kJ')),
      findsOneWidget,
    );

    await tester.tap(find.text(l10nEn.addLabel));
    await tester.tap(find.text(l10nEn.addLabel), warnIfMissed: false);
    await tester.pump();
    expect(day.checks, [now]);
    expect(adds.saved.single.dateTime, now);
    expect(adds.saved.single.totalKcal, 86);
    expect(home.refreshes, 0);
    totals.written.complete();
    await tester.pumpAndSettle();
    expect(home.refreshes, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('cancel a real duplicate and retry on a fixed calendar day', (
    tester,
  ) async {
    await pumpDetail(tester, _meal());
    day.duplicate = true;
    await tester.tap(find.text(l10nEn.addLabel));
    await tester.pumpAndSettle();
    expect(find.text(l10nEn.duplicateMealDialogContent), findsOneWidget);
    await tester.tap(find.text(l10nEn.dialogCancelLabel));
    await tester.pumpAndSettle();
    expect(adds.saved, isEmpty);
    totals.written.complete();
    await tester.tap(find.text(l10nEn.addLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, l10nEn.addLabel));
    await tester.pumpAndSettle();
    expect(adds.saved.single.dateTime, DateTime(2026, 9, 23));
    expect(home.refreshes, 1);
  });

  testWidgets('a slow previous-day preview cannot replace the latest one', (
    tester,
  ) async {
    await pumpDetail(tester, _meal());
    final bloc = locator<MealDetailBloc>();
    final slow = Completer<double>();
    day.pending = slow;
    bloc.add(LoadDailyTotalsEvent(DateTime(2026, 9, 23)));
    await tester.pump();
    day.pending = null;
    bloc.add(LoadDailyTotalsEvent(DateTime(2026, 9, 24)));
    await tester.pumpAndSettle();
    slow.complete(999);
    await tester.pumpAndSettle();
    expect(bloc.state.dayKcalConsumed, 0);
    expect(
      find.text(l10nEn.mealDetailDayTotalLabel('86', '2000 kcal')),
      findsOneWidget,
    );
  });

  testWidgets('a product without a photo shows no image frame', (tester) async {
    await pumpDetail(tester, _meal(brands: 'Homemade'));

    expect(find.byType(ThumbnailImage), findsNothing);
    expect(find.text('Homemade'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Open Food Facts notice opens from a small (?)', (
    tester,
  ) async {
    await pumpDetail(tester, _meal());

    expect(find.text(l10nEn.offDisclaimer), findsNothing);
    // Scrolled to the end, the last row clears the bottom sheet.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text(l10nEn.micronutrientsLabel), findsNothing);
    await tester.tap(find.byTooltip('Open Food Facts'));
    await tester.pumpAndSettle();
    expect(find.text(l10nEn.offDisclaimer), findsOneWidget);
  });

  testWidgets('a long name and brand fit at 2x text', (tester) async {
    await pumpDetail(
      tester,
      _meal(
        name: 'Steamed sweet potato with rosemary and a little olive oil',
        brands: 'Homemade, from the farmers market',
      ),
      textScale: 2,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Homemade, from the farmers market'), findsOneWidget);
  });
}
