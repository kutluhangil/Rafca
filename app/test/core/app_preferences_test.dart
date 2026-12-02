import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafca/core/localization/locale_controller.dart';
import 'package:rafca/core/preferences/app_preferences.dart';
import 'package:rafca/core/theme/theme_mode_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppPreferences persistence', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('ThemeModeController persists and reloads across restarts', () async {
      final prefs = await SharedPreferences.getInstance();

      final container1 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      expect(container1.read(themeModeControllerProvider), ThemeMode.system);
      container1.read(themeModeControllerProvider.notifier).set(ThemeMode.dark);
      expect(container1.read(themeModeControllerProvider), ThemeMode.dark);
      container1.dispose();

      final container2 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      expect(container2.read(themeModeControllerProvider), ThemeMode.dark);
      container2.dispose();
    });

    test('LocaleController persists and reloads across restarts', () async {
      final prefs = await SharedPreferences.getInstance();

      final container1 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      expect(container1.read(localeControllerProvider), isNull);
      container1
          .read(localeControllerProvider.notifier)
          .setLanguage(RafcaLanguage.english);
      expect(container1.read(localeControllerProvider), const Locale('en'));
      container1.dispose();

      final container2 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      expect(container2.read(localeControllerProvider), const Locale('en'));
      container2
          .read(localeControllerProvider.notifier)
          .setLanguage(RafcaLanguage.system);
      container2.dispose();

      final container3 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      expect(container3.read(localeControllerProvider), isNull);
      container3.dispose();
    });

    test('CloudSyncController persists and reloads across restarts', () async {
      final prefs = await SharedPreferences.getInstance();

      final container1 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      expect(container1.read(cloudSyncEnabledProvider), isFalse);
      container1.read(cloudSyncEnabledProvider.notifier).setEnabled(true);
      expect(container1.read(cloudSyncEnabledProvider), isTrue);
      container1.dispose();

      final container2 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      expect(container2.read(cloudSyncEnabledProvider), isTrue);
      container2.dispose();
    });
  });
}
