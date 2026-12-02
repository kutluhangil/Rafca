import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../preferences/app_preferences.dart';

part 'theme_mode_controller.g.dart';

/// Which theme the app is showing, persisted via [sharedPreferencesProvider].
@riverpod
class ThemeModeController extends _$ThemeModeController {
  @override
  ThemeMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return readPersistedThemeMode(prefs);
  }

  void set(ThemeMode mode) {
    state = mode;
    writePersistedThemeMode(ref.read(sharedPreferencesProvider), mode);
  }

  /// Cycles system -> dark -> light -> system.
  ///
  /// Dark comes first because it is the primary experience: a user reaching
  /// for the toggle from `system` on a light phone is asking to see the dark
  /// theme the product was designed in.
  void cycle() {
    final next = switch (state) {
      ThemeMode.system => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.light,
      ThemeMode.light => ThemeMode.system,
    };
    set(next);
  }
}
