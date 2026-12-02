import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../preferences/app_preferences.dart';

/// Supported locales for manual selection.
enum RafcaLanguage {
  system,
  turkish,
  english;

  Locale? get locale {
    switch (this) {
      case RafcaLanguage.system:
        return null;
      case RafcaLanguage.turkish:
        return const Locale('tr');
      case RafcaLanguage.english:
        return const Locale('en');
    }
  }
}

/// State notifier managing the application locale, persisted on device.
class LocaleController extends StateNotifier<Locale?> {
  LocaleController([this._prefs]) : super(readPersistedLocale(_prefs));

  final SharedPreferences? _prefs;

  void setLocale(Locale? locale) {
    state = locale;
    writePersistedLocale(_prefs, locale);
  }

  void setLanguage(RafcaLanguage language) {
    setLocale(language.locale);
  }
}

final localeControllerProvider =
    StateNotifierProvider<LocaleController, Locale?>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LocaleController(prefs);
});
