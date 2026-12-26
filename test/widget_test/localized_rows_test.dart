import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/onboarding/presentation/widgets/onboarding_first_page_body.dart';
import 'package:opennutritracker/features/recipes/presentation/widgets/recipe_nutrition_summary.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/export_import_bloc.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/export_import_dialog.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/import_custom_food_data_dialog.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:provider/provider.dart';

class _Import extends Fake implements ExportImportBloc {
  _Import(this.state);

  @override
  final ExportImportState state;

  @override
  Stream<ExportImportState> get stream => const Stream.empty();
}

class _Home extends Fake implements HomeBloc {
  @override
  void add(HomeEvent event) {}
}

class _Diary extends Fake implements DiaryBloc {
  @override
  void add(DiaryEvent event) {}
}

class _Calendar extends Fake implements CalendarDayBloc {
  @override
  void add(CalendarDayEvent event) {}
}

const _locale = Locale('de');

Future<void> _pumpSmallScreen(WidgetTester tester, Widget body) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 720);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: _locale,
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(1.6)),
        child: child!,
      ),
      home: Scaffold(body: body),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  final strings = lookupS(_locale);

  testWidgets('onboarding leaves room beside the heading for sources', (
    tester,
  ) async {
    await _pumpSmallScreen(
      tester,
      SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: OnboardingFirstPageBody(setPageContent: (_, _, _, _) {}),
      ),
    );
    final heading = tester.getRect(find.text(strings.genderLabel));
    final sources = tester.getRect(find.byTooltip(strings.sourcesIconTooltip));
    expect(heading.right, lessThanOrEqualTo(sources.left));
    expect(sources.right, lessThanOrEqualTo(304));
  });

  testWidgets('recipe totals reflow with long unit labels and kJ values', (
    tester,
  ) async {
    await _pumpSmallScreen(
      tester,
      ChangeNotifierProvider(
        create: (_) => EnergyUnitProvider(usesKilojoules: true),
        child: const SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: RecipeNutritionSummary(
            nutrimentsPer100: MealNutrimentsEntity(
              energyKcal100: 250,
              carbohydrates100: 40,
              fat100: 5,
              proteins100: 10,
              sugars100: null,
              saturatedFat100: null,
              fiber100: null,
            ),
            totalWeightG: 1000,
          ),
        ),
      ),
    );
    final totals = [
      for (final value in ['10460', '400', '50', '100'])
        tester.getRect(find.text(value)),
    ];
    expect(totals.last.top, greaterThan(totals.first.bottom));
    for (final (i, rect) in totals.indexed) {
      expect(rect.left, greaterThanOrEqualTo(16));
      expect(rect.right, lessThanOrEqualTo(304));
      for (final other in totals.skip(i + 1)) {
        expect(rect.overlaps(other), isFalse);
      }
    }
    expect(find.text('${strings.carbsLabel} g'), findsOneWidget);
  });

  for (final custom in [false, true]) {
    for (final success in [false, true]) {
      testWidgets('${custom ? 'Custom food' : 'Backup'} dialog shows full '
          '${success ? 'success' : 'error'} status at large text sizes', (
        tester,
      ) async {
        addTearDown(() => locator.reset());
        locator.registerSingleton<HomeBloc>(_Home());
        locator.registerSingleton<DiaryBloc>(_Diary());
        locator.registerSingleton<CalendarDayBloc>(_Calendar());
        locator.registerSingleton<ExportImportBloc>(
          _Import(success ? ExportImportSuccess() : ExportImportError()),
        );
        await _pumpSmallScreen(
          tester,
          custom
              ? const ImportCustomFoodDataDialog()
              : const ExportImportDialog(),
        );
        final status = find.text(
          success
              ? strings.exportImportSuccessLabel
              : strings.exportImportErrorLabel,
        );
        await tester.ensureVisible(status);
        await tester.pumpAndSettle();
        expect(tester.widget<Text>(status).maxLines, isNull);
        expect(tester.getRect(status).right, lessThanOrEqualTo(320));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
