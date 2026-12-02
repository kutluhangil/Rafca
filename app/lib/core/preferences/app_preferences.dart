import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Storage keys for user-level preferences persisted on device.
abstract final class AppPreferenceKeys {
  const AppPreferenceKeys._();

  static const themeMode = 'rafca.theme_mode';
  static const locale = 'rafca.locale';
  static const cloudSyncEnabled = 'rafca.cloud_sync_enabled';
  static const onboardingCompleted = 'rafca.onboarding_completed';
}

/// Device [SharedPreferences] instance, overridden at app startup in `main.dart`.
///
/// Defaults to `null` so unit and widget tests that do not care about disk
/// persistence stay self-contained without mocking platform channels.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

ThemeMode readPersistedThemeMode(SharedPreferences? prefs) {
  final raw = prefs?.getString(AppPreferenceKeys.themeMode);
  return switch (raw) {
    'dark' => ThemeMode.dark,
    'light' => ThemeMode.light,
    _ => ThemeMode.system,
  };
}

void writePersistedThemeMode(SharedPreferences? prefs, ThemeMode mode) {
  if (prefs == null) return;
  unawaited(prefs.setString(AppPreferenceKeys.themeMode, mode.name));
}

Locale? readPersistedLocale(SharedPreferences? prefs) {
  final raw = prefs?.getString(AppPreferenceKeys.locale);
  return switch (raw) {
    'tr' => const Locale('tr'),
    'en' => const Locale('en'),
    _ => null,
  };
}

void writePersistedLocale(SharedPreferences? prefs, Locale? locale) {
  if (prefs == null) return;
  final value = locale == null ? 'system' : locale.languageCode;
  unawaited(prefs.setString(AppPreferenceKeys.locale, value));
}

/// Persisted state notifier for the cloud sync toggle.
class CloudSyncController extends StateNotifier<bool> {
  CloudSyncController([this._prefs])
      : super(_prefs?.getBool(AppPreferenceKeys.cloudSyncEnabled) ?? false);

  final SharedPreferences? _prefs;

  void setEnabled(bool enabled) {
    state = enabled;
    final prefs = _prefs;
    if (prefs != null) {
      unawaited(prefs.setBool(AppPreferenceKeys.cloudSyncEnabled, enabled));
    }
  }
}

/// State provider for cloud sync toggle, backed by [SharedPreferences].
final cloudSyncEnabledProvider =
    StateNotifierProvider<CloudSyncController, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return CloudSyncController(prefs);
});

/// Persisted completion flag for the first-run onboarding flow.
///
/// Defaults to `true` when [SharedPreferences] is not injected (unit/widget
/// tests that boot directly into the library) and `false` on a fresh device
/// where [SharedPreferences] is present until the user finishes or skips.
class OnboardingController extends StateNotifier<bool> {
  OnboardingController([this._prefs])
      : super(
          _prefs == null
              ? true
              : (_prefs.getBool(AppPreferenceKeys.onboardingCompleted) ?? false),
        );

  final SharedPreferences? _prefs;

  void complete() {
    state = true;
    final prefs = _prefs;
    if (prefs != null) {
      unawaited(prefs.setBool(AppPreferenceKeys.onboardingCompleted, true));
    }
  }

  void reset() {
    state = false;
    final prefs = _prefs;
    if (prefs != null) {
      unawaited(prefs.setBool(AppPreferenceKeys.onboardingCompleted, false));
    }
  }
}

/// Whether the user has completed or skipped first-run onboarding.
final onboardingCompletedProvider =
    StateNotifierProvider<OnboardingController, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return OnboardingController(prefs);
});
