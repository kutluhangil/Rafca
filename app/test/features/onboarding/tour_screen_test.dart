import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafca/core/app/rafca_app.dart';
import 'package:rafca/core/database/app_database.dart';
import 'package:rafca/core/database/tables.dart';
import 'package:rafca/core/localization/locale_controller.dart';
import 'package:rafca/core/preferences/app_preferences.dart';
import 'package:rafca/features/home/home_screen.dart';
import 'package:rafca/features/library/data/demo_library.dart';
import 'package:rafca/features/library/screens/browse_screen.dart';
import 'package:rafca/features/onboarding/screens/tour_screen.dart';
import 'package:rafca/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TrLocaleController extends LocaleController {
  _TrLocaleController() {
    state = const Locale('tr');
  }
}

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  Future<void> boot(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
          localeControllerProvider.overrideWith((ref) => _TrLocaleController()),
        ],
        child: const RafcaApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> shutDown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  }

  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets('first launch walks through the tour at $size', (tester) async {
      await boot(tester, size);
      expect(find.text('Rafça’ya hoş geldiniz'), findsOneWidget);

      await tester.tap(find.text('Tura başla'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Raf Tara'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 260));
      }
      await tester.pumpAndSettle();
      await tester.tap(find.text('10 kitabı ekle'));
      await tester.pumpAndSettle();

      // The sample books are on the real home screen.
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('10 Kitap'), findsOneWidget);
      expect(find.text('Bir kitaba dokunun'), findsOneWidget);

      await tester.tap(find.text('Sis Sokağı Dosyası').last);
      await tester.pumpAndSettle();
      expect(find.text('Salon, soldan 5. kitap'), findsOneWidget);
      await tester.tap(find.text('Okunuyor'));
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Kapaklara göz at'));
      await tester.pumpAndSettle();
      expect(find.byType(BrowseScreen), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Sıra sizin rafınızda'), findsOneWidget);
      expect(prefs.getBool(AppPreferenceKeys.onboardingCompleted), isNull);
      await tester.tap(find.text('Daha sonra'));
      await tester.pumpAndSettle();

      expect(find.byType(TourScreen), findsNothing);
      expect(find.text('Rafınız henüz boş'), findsOneWidget);
      expect(prefs.getBool(AppPreferenceKeys.onboardingCompleted), isTrue);
      expect(await db.select(db.userBooks).get(), isEmpty);
      expect(await db.select(db.shelves).get(), isEmpty);
      expect(tester.takeException(), isNull);
      await shutDown(tester);
    });
  }

  testWidgets('skipping goes straight to the empty library', (tester) async {
    await boot(tester, const Size(390, 844));
    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();
    expect(find.byType(TourScreen), findsNothing);
    expect(find.text('Rafınız henüz boş'), findsOneWidget);
    expect(prefs.getBool(AppPreferenceKeys.onboardingCompleted), isTrue);
    await shutDown(tester);
  });

  testWidgets('browsing by dragging changes the book in front', (tester) async {
    await boot(tester, const Size(390, 844));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TourScreen)),
    );
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    container.read(demoLibraryProvider).seed(demoBooks(l10n));
    Navigator.of(tester.element(find.byType(TourScreen))).push(
      MaterialPageRoute<void>(builder: (_) => const BrowseScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 / 10'), findsOneWidget);
    await tester.drag(find.text('1 / 10'), Offset.zero);
    await tester.dragFrom(const Offset(300, 250), const Offset(-142, 0));
    await tester.pumpAndSettle();
    expect(find.text('1 / 10'), findsNothing);
    await shutDown(tester);
  });

  test('sample library lends, returns, moves and removes in memory', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    final repo = DemoLibraryRepository()..seed(demoBooks(l10n));
    final id = (await repo.getAllBooks()).first.id;

    final loanId = await repo.loanBook(userBookId: id, borrowerName: 'Ece');
    expect((await repo.watchBook(id).first)!.activeLoan!.borrowerName, 'Ece');
    expect((await repo.watchLibraryBooks(onLoanFilter: true).first).length, 1);
    await repo.returnBook(loanId);
    expect((await repo.watchBook(id).first)!.isOnLoan, isFalse);

    await repo.updateReadingStatus(id, ReadingStatus.reading);
    expect((await repo.watchBook(id).first)!.status, ReadingStatus.reading);

    final shelf = await repo.createShelf('Mutfak');
    await repo.updateBookShelf(id, shelf);
    expect((await repo.watchBook(id).first)!.shelfName, 'Mutfak');
    await repo.deleteShelf(shelf);
    expect((await repo.watchBook(id).first)!.shelfId, isNull);

    await repo.deleteBook(id);
    expect(await repo.watchBook(id).first, isNull);
    expect((await repo.getAllBooks()).length, 9);
  });
}
