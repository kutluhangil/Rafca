import 'package:drift/drift.dart' hide Column;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafca/core/database/app_database.dart';
import 'package:rafca/core/database/tables.dart';
import 'package:rafca/design/components/book_cover.dart';
import 'package:rafca/design/components/primary_button.dart';
import 'package:rafca/design/theme/spine_theme.dart';
import 'package:rafca/features/library/models/library_models.dart';
import 'package:rafca/features/library/screens/library_screen.dart';
import 'package:rafca/l10n/app_localizations.dart';

void main() {
  group('LibraryScreen', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    Widget wrap(Widget child, [WidgetTester? tester]) {
      if (tester != null) {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
      }
      return ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          theme: SpineTheme.dark,
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        ),
      );
    }

    testWidgets('renders empty state when library has no books', (tester) async {
      addTearDown(() => tester.view.resetPhysicalSize());
      await tester.pumpWidget(wrap(const LibraryScreen(), tester));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Rafınız henüz boş'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('renders populated state with covers and counts', (tester) async {
      final now = DateTime.now();

      // Seed 2 matched books
      await db.into(db.catalogBooks).insert(
            CatalogBooksCompanion.insert(
              id: const Value(701),
              title: 'Tutunamayanlar',
              authors: const Value(['Oğuz Atay']),
            ),
          );
      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'ub_p1',
              bookId: const Value(701),
              confidence: MatchConfidence.matched,
              spineColor: const Value('#304E2E'),
              addedAt: now,
            ),
          );

      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'ub_p2',
              manualTitle: const Value('Tehlikeli Oyunlar'),
              manualAuthor: const Value('Oğuz Atay'),
              confidence: MatchConfidence.matched,
              spineColor: const Value('#C9963F'),
              addedAt: now.add(const Duration(seconds: 1)),
            ),
          );

      addTearDown(() => tester.view.resetPhysicalSize());
      await tester.pumpWidget(wrap(const LibraryScreen(), tester));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Kitaplık'), findsOneWidget);
      expect(find.byType(BookCover), findsNWidgets(2));
      expect(find.text('2 Kitap'), findsOneWidget);
      expect(find.text('Tutunamayanlar'), findsOneWidget);
      expect(find.text('Tehlikeli Oyunlar'), findsOneWidget);
      expect(find.text('Oğuz Atay'), findsNWidgets(2));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('renders pending reviews banner when unreviewed items exist', (tester) async {
      final now = DateTime.now();

      // Seed 1 matched book + 1 review book
      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'ub_m',
              manualTitle: const Value('Onaylı Kitap'),
              confidence: MatchConfidence.matched,
              addedAt: now,
            ),
          );
      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'ub_r',
              manualTitle: const Value('İnceleme Bekleyen'),
              confidence: MatchConfidence.review,
              addedAt: now,
            ),
          );

      addTearDown(() => tester.view.resetPhysicalSize());
      await tester.pumpWidget(wrap(const LibraryScreen(), tester));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      // Populated catalog shows matched book
      expect(find.text('Onaylı Kitap'), findsOneWidget);

      // Pending banner appears with count 1
      expect(find.textContaining('1 BEKLEYEN ÖĞE'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('search filters list of books in real time', (tester) async {
      final now = DateTime.now();

      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'b1',
              manualTitle: const Value('Körlük'),
              manualAuthor: const Value('Jose Saramago'),
              confidence: MatchConfidence.matched,
              addedAt: now,
            ),
          );
      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'b2',
              manualTitle: const Value('Görmek'),
              manualAuthor: const Value('Jose Saramago'),
              confidence: MatchConfidence.matched,
              addedAt: now,
            ),
          );

      addTearDown(() => tester.view.resetPhysicalSize());
      await tester.pumpWidget(wrap(const LibraryScreen(), tester));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Körlük'), findsOneWidget);
      expect(find.text('Görmek'), findsOneWidget);

      // Enter search query
      await tester.enterText(find.byType(TextField), 'Körlük');
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.widgetWithText(BookCover, 'Körlük'), findsOneWidget);
      expect(find.text('Görmek'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('filters by on-loan chip and renders sort menu', (tester) async {
      final now = DateTime.now();

      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'loaned_1',
              manualTitle: const Value('Ödünç Verilen Kitap'),
              manualAuthor: const Value('Yazar 1'),
              confidence: MatchConfidence.matched,
              shelfPosition: const Value(2),
              addedAt: now,
            ),
          );

      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'free_1',
              manualTitle: const Value('Raftaki Kitap'),
              manualAuthor: const Value('Yazar 2'),
              confidence: MatchConfidence.matched,
              shelfPosition: const Value(1),
              addedAt: now.add(const Duration(seconds: 1)),
            ),
          );

      // Create loan for loaned_1
      await db.into(db.bookLoans).insert(
            BookLoansCompanion.insert(
              id: 'loan_sample_1',
              userBookId: 'loaned_1',
              borrowerName: 'Deniz Kaya',
              loanedAt: now,
            ),
          );

      addTearDown(() => tester.view.resetPhysicalSize());
      await tester.pumpWidget(wrap(const LibraryScreen(), tester));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      // Both books initially visible
      expect(find.text('Ödünç Verilen Kitap'), findsOneWidget);
      expect(find.text('Raftaki Kitap'), findsOneWidget);

      // The lent book is marked on its cover
      expect(find.byIcon(Icons.person_rounded), findsOneWidget);

      // Sorting lives in the "more" menu
      await tester.tap(find.byTooltip('Diğer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byWidgetPredicate(
        (w) => w is CheckedPopupMenuItem && w.value == BookSortOption.authorAsc,
      ));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Raftaki Kitap')).dx,
        greaterThan(tester.getTopLeft(find.text('Ödünç Verilen Kitap')).dx),
      );

      // Tap Ödünçtekiler filter chip
      await tester.tap(find.text('Ödünçtekiler'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      // Only loaned book visible
      expect(find.text('Ödünç Verilen Kitap'), findsOneWidget);
      expect(find.text('Raftaki Kitap'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('renders populated header without overflow on narrow 360px phone', (
      tester,
    ) async {
      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'narrow_1',
              manualTitle: const Value('Saatleri Ayarlama Enstitüsü'),
              manualAuthor: const Value('Ahmet Hamdi Tanpınar'),
              confidence: MatchConfidence.matched,
              spineColor: const Value('#C9963F'),
              addedAt: DateTime.now(),
            ),
          );

      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(wrap(const LibraryScreen()));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Saatleri Ayarlama Enstitüsü'), findsOneWidget);
      expect(tester.takeException(), null);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  });
}
