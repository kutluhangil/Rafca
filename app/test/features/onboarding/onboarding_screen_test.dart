import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafca/core/app/rafca_app.dart';
import 'package:rafca/core/database/app_database.dart';
import 'package:rafca/core/preferences/app_preferences.dart';
import 'package:rafca/design/theme/spine_theme.dart';
import 'package:rafca/features/onboarding/screens/onboarding_screen.dart';
import 'package:rafca/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('OnboardingScreen', () {
    testWidgets('walks through 3 slides and completes onboarding', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var completedCalled = false;

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: SpineTheme.dark,
            locale: const Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: OnboardingScreen(
              onCompleted: () => completedCalled = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(container.read(onboardingCompletedProvider), isFalse);
      expect(find.text('Kütüphaneniz, dijitalleşti.'), findsOneWidget);
      expect(find.text('Atla'), findsOneWidget);

      // Slide 1 -> Slide 2
      await tester.tap(find.text('DEVAM ET'));
      await tester.pumpAndSettle();
      expect(find.text('Her sırtı anında tanıyın.'), findsOneWidget);

      // Slide 2 -> Slide 3
      await tester.tap(find.text('DEVAM ET'));
      await tester.pumpAndSettle();
      expect(find.text('Rafına veya rengine göre düzenleyin.'), findsOneWidget);
      expect(find.text('Atla'), findsNothing);

      // Complete
      await tester.tap(find.text('BAŞLA'));
      await tester.pumpAndSettle();
      expect(completedCalled, isTrue);
      expect(container.read(onboardingCompletedProvider), isTrue);
      expect(prefs.getBool(AppPreferenceKeys.onboardingCompleted), isTrue);
    });

    testWidgets('skip completes onboarding immediately', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var completedCalled = false;

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: SpineTheme.dark,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: OnboardingScreen(
              onCompleted: () => completedCalled = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Your library, digitized.'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(completedCalled, isTrue);
      expect(container.read(onboardingCompletedProvider), isTrue);
      expect(prefs.getBool(AppPreferenceKeys.onboardingCompleted), isTrue);
    });

    testWidgets('appRouter redirects fresh device to onboarding then home', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: const RafcaApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Fresh prefs -> lands on onboarding
      expect(find.byType(OnboardingScreen), findsOneWidget);

      // Skip -> lands on HomeScreen (localized as Skip in test en_US locale)
      await tester.tap(find.byType(TextButton).first);
      await tester.pumpAndSettle();
      expect(find.byType(OnboardingScreen), findsNothing);
      expect(prefs.getBool(AppPreferenceKeys.onboardingCompleted), isTrue);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  });
}
