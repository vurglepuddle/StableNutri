import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/dashboard_section.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/dashboard_order_screen.dart';
import 'package:opennutritracker/generated/l10n.dart';

import '../helpers/test_l10n.dart';

void main() {
  Future<void> open(
    WidgetTester tester,
    Future<void> Function(List<DashboardSection>) onSave, {
    List<DashboardSection> initial = DashboardSection.values,
    double scale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DashboardOrderScreen(
                    initialOrder: initial,
                    onSave: onSave,
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'arrows move the named section, and only Save commits the order',
    (tester) async {
      List<DashboardSection>? saved;
      final initial = DashboardSection.values.toList();
      await open(tester, (order) async {
        saved = order;
      }, initial: initial);
      final water = find.text(l10nEn.trendsWaterLabel);
      final fasting = find.text(l10nEn.fastingTitle);
      final down = find.byTooltip('Move down · ${l10nEn.trendsWaterLabel}');
      expect(
        tester.getTopLeft(water).dy,
        lessThan(tester.getTopLeft(fasting).dy),
      );
      await tester.tap(down);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(water).dy,
        greaterThan(tester.getTopLeft(fasting).dy),
      );
      expect(saved, isNull);
      expect(initial, DashboardSection.values);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(saved, isNull);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(water).dy,
        lessThan(tester.getTopLeft(fasting).dy),
      );
      await tester.tap(down);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10nEn.buttonSaveLabel));
      await tester.pumpAndSettle();
      expect(saved!.take(2), [
        DashboardSection.fasting,
        DashboardSection.water,
      ]);
      expect(saved, unorderedEquals(DashboardSection.values));
      expect(find.text('Open'), findsOneWidget);
    },
  );

  testWidgets(
    'drag target index moves water between meals without an extra offset',
    (tester) async {
      List<DashboardSection>? saved;
      await open(tester, (order) async {
        saved = order;
      });
      final list = tester.widget<ReorderableListView>(
        find.byType(ReorderableListView),
      );
      expect(find.byType(ReorderableDragStartListener), findsWidgets);
      list.onReorderItem!(0, 4);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10nEn.buttonSaveLabel));
      await tester.pumpAndSettle();
      expect(saved!.sublist(3, 6), [
        DashboardSection.breakfast,
        DashboardSection.water,
        DashboardSection.lunch,
      ]);
    },
  );

  testWidgets('reset fits narrow layouts and a failed write keeps the draft', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    List<DashboardSection>? attempted;
    await open(
      tester,
      (order) async {
        attempted = order;
        throw StateError('write failed');
      },
      initial: DashboardSection.values.reversed.toList(),
      scale: 2,
    );
    await tester.tap(find.text(l10nEn.buttonResetLabel));
    await tester.pumpAndSettle();
    expect(attempted, isNull);
    await tester.tap(find.text(l10nEn.buttonSaveLabel));
    await tester.pumpAndSettle();
    expect(attempted, DashboardSection.values);
    expect(find.text(l10nEn.dashboardOrderSaveFailed), findsOneWidget);
    expect(find.byType(DashboardOrderScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
