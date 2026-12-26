import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:opennutritracker/generated/l10n.dart';

class LocaleProvider extends ChangeNotifier {
  Locale? locale;

  // Food lookup happens outside the widget tree. Use the same preference
  // list and fallback as MaterialApp, leaving country ranking device-based.
  static Locale? _selection;

  static String get foodLanguage =>
      resolveFoodLanguage(PlatformDispatcher.instance.locales);

  static String resolveFoodLanguage(List<Locale> preferred) =>
      basicLocaleListResolution(
        _selection == null ? preferred : [_selection!],
        S.supportedLocales,
      ).languageCode;

  LocaleProvider({this.locale}) {
    _selection = locale;
  }

  void updateLocale(Locale? newLocale) {
    _selection = locale = newLocale;
    notifyListeners();
  }
}
