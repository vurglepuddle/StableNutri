import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:opennutritracker/core/utils/locale_provider.dart';
import 'package:opennutritracker/core/utils/off_const.dart';
import 'package:opennutritracker/core/utils/supported_language.dart';
import 'package:opennutritracker/features/add_meal/data/data_sources/off_data_source.dart';
import 'package:opennutritracker/features/add_meal/data/dto/off/off_product_dto.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  test('Android and food lookup include every shipped language', () {
    final android = File(
      'android/app/src/main/res/xml/locales_config.xml',
    ).readAsStringSync();
    final languages = S.supportedLocales.map((locale) => locale.languageCode);
    expect(
      RegExp(
        r'android:name="([^"]+)"',
      ).allMatches(android).map((match) => match[1]),
      unorderedEquals(languages),
    );
    for (final language in languages) {
      expect(SupportedLanguage.fromCode(language).name, language);
      for (final uri in [
        OFFConst.getOffBarcodeSearchUri('123'),
        OFFConst.getOffWordSearchUrl('rice'),
        OFFConst.getOffLegacyWordSearchUrl('rice'),
      ]) {
        expect(
          uri.queryParameters['fields']!.split(','),
          contains('product_name_$language'),
        );
      }
    }
  });

  test('Russian cycle days use the right plural forms', () {
    final ru = lookupS(const Locale('ru'));
    expect(ru.appTitle, 'Stable');
    expect([1, 2, 5, 11, 21].map((n) => ru.cycleDaysUnit(n)), [
      'день',
      'дня',
      'дней',
      'дней',
      'день',
    ]);
    expect(ru.cycleCheckIn, 'Ваш цикл уже закончился?');
    expect(ru.duplicateMealDialogContent, isNot(contains('сегодня')));
  });

  testWidgets('names and search language follow the in-app setting and reset', (
    tester,
  ) async {
    const preferred = [Locale('fr'), Locale('de')];
    final provider = LocaleProvider(locale: const Locale('ru'));
    addTearDown(() {
      provider.updateLocale(null);
      provider.dispose();
    });
    PackageInfo.setMockInitialValues(
      appName: 'Stable',
      packageName: 'test',
      version: '1',
      buildNumber: '1',
      buildSignature: '',
    );
    Uri? requested;
    final source = OFFDataSource(
      clientFactory: () => MockClient((request) async {
        requested = request.url;
        return http.Response(
          jsonEncode({'hits': [], 'count': 0, 'page': 1}),
          200,
        );
      }),
    );
    await source.fetchSearchWordResults('хлеб');
    expect(requested!.queryParameters['langs'], 'ru,en');
    final item = OFFProductDTO.fromJson({
      'product_name_ru': 'Хлеб',
      'product_name_de': 'Brot',
      'product_name': 'Bread',
    });
    expect(MealEntity.fromOFFProduct(item).name, 'Хлеб');
    expect(LocaleProvider.resolveFoodLanguage(preferred), 'ru');
    provider.updateLocale(null);
    expect(LocaleProvider.resolveFoodLanguage(preferred), 'de');
    provider.updateLocale(const Locale('de'));
    expect(MealEntity.fromOFFProduct(item).name, 'Brot');
  });
}
