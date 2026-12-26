import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';
import 'package:opennutritracker/core/utils/calorie_gauge_provider.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/features/home/presentation/widgets/dashboard_widget.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:provider/provider.dart';

import '../../../../helpers/font_loading.dart';

Widget _dashboard({
  required double textScale,
  double lower = 1350,
  double upper = 1600,
  double supplied = 1064,
  double burned = 0,
  bool rangeBar = true,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => EnergyUnitProvider()),
      ChangeNotifierProvider(
        create: (_) => CalorieGaugeProvider(usesRangeGauge: rangeBar),
      ),
    ],
    child: MaterialApp(
      theme: buildAppTheme(AppPalette.light),
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: DashboardWidget(
            totalKcalSupplied: supplied,
            totalKcalBurned: burned,
            dailyIntakeLowerKcal: lower,
            dailyIntakeUpperKcal: upper,
            totalCarbsIntake: 555,
            totalFatsIntake: 555,
            totalProteinsIntake: 555,
            totalCarbsGoal: 555,
            totalFatsGoal: 555,
            totalProteinsGoal: 555,
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFont);

  // A Pixel 9a at its display size setting: 1080 px at 460 dpi.
  void usePhoneWidth(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2424);
    tester.view.devicePixelRatio = 460 / 160;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// How far the headline had to shrink to fit its row: 1 is full size.
  double headlineScale(WidgetTester tester) {
    final caption = find.text('290–540 left');
    return tester.getRect(caption).width /
        tester.renderObject<RenderBox>(caption).size.width;
  }

  testWidgets('the headline and its status fit with 1.3x text', (tester) async {
    usePhoneWidth(tester);
    await tester.pumpWidget(_dashboard(textScale: 1.3));
    await tester.pumpAndSettle();
    expect(headlineScale(tester), greaterThan(0.95));

    // Separator spacing contracts so burned energy stays beside the status
    // at the user's actual phone width and text scale.
    await tester.pumpWidget(_dashboard(textScale: 1.3, burned: 500));
    await tester.pumpAndSettle();
    expect(find.text('ACTIVE'), findsNothing);
    expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
    expect(headlineScale(tester), closeTo(1, 0.01));
    expect(
      tester.getCenter(find.text('500')).dy,
      closeTo(tester.getCenter(find.text('kcal')).dy, 0.5),
    );
  });

  testWidgets('"555/555 g" fits a macro tile at full size with 1.3x text', (
    tester,
  ) async {
    usePhoneWidth(tester);
    await tester.pumpWidget(_dashboard(textScale: 1.3));
    await tester.pumpAndSettle();

    final line = tester.getSize(find.text('fat')).height;
    for (final amount in find.text('555/555 g').evaluate()) {
      final box = amount.renderObject! as RenderBox;
      // One line, drawn as wide as it lays out: the tile did not have to
      // wrap or shrink it.
      expect(box.size.height, lessThan(line * 1.5));
      final drawn = tester.getRect(find.byWidget(amount.widget));
      expect(drawn.width, moreOrLessEquals(box.size.width, epsilon: 0.01));
    }
    expect(find.text('555/555 g'), findsNWidgets(3));
  });

  for (final scale in [1.3, 1.6, 2.0]) {
    testWidgets('circle stays centered and readable at 320px / $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _dashboard(
          textScale: scale,
          burned: 1095,
          supplied: 1064,
          rangeBar: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final center = tester.getRect(find.text('kcal'));
      expect(center.center.dx, closeTo(160, 1));
      expect(center.width, lessThanOrEqualTo(136));
      final status = tester.getRect(find.text('286–536 kcal left'));
      expect(status.top, greaterThan(center.bottom));
      expect(status.left, greaterThanOrEqualTo(0));
      expect(status.right, lessThanOrEqualTo(320));
    });
    testWidgets('active calorie header wraps at 320px / $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_dashboard(textScale: scale, burned: 122));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('120'), findsOneWidget);
    });
  }

  testWidgets('the macro amount stays on one line at 2x text', (tester) async {
    usePhoneWidth(tester);
    await tester.pumpWidget(_dashboard(textScale: 2));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final line = tester.getSize(find.text('fat')).height;
    for (final amount in find.text('555/555 g').evaluate()) {
      // Same style ladder as the label: a wrapped amount would be two lines.
      expect(
        (amount.renderObject! as RenderBox).size.height,
        lessThan(line * 1.5),
      );
    }
  });

  testWidgets('the bar names the range once and says what is left', (
    tester,
  ) async {
    usePhoneWidth(tester);
    await tester.pumpWidget(_dashboard(textScale: 1));
    await tester.pumpAndSettle();

    expect(find.text('1350–1600 range'), findsOneWidget);
    expect(find.text('290–540 left'), findsOneWidget);
    expect(find.textContaining('toward'), findsNothing);
    expect(find.textContaining('reach'), findsNothing);
  });

  testWidgets('a single goal reads as a goal, not a range', (tester) async {
    usePhoneWidth(tester);
    await tester.pumpWidget(_dashboard(textScale: 1, lower: 1500, upper: 1500));
    await tester.pumpAndSettle();

    expect(find.text('goal 1500'), findsOneWidget);
    expect(find.text('440 left'), findsOneWidget);
    expect(find.textContaining('range'), findsNothing);
  });
}
