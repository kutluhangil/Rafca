import 'package:drift/drift.dart' hide isNull, isNotNull, Column;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafca/core/database/app_database.dart';
import 'package:rafca/core/database/tables.dart';
import 'package:rafca/design/components/glass_controls.dart';
import 'package:rafca/design/components/primary_button.dart';
import 'package:rafca/design/theme/spine_theme.dart';
import 'package:rafca/features/library/screens/book_detail_screen.dart';
import 'package:rafca/l10n/app_localizations.dart';

void main() {
  group('BookDetailScreen', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    Widget wrap(Widget child) {
      return ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          theme: SpineTheme.dark,
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: child,
        ),
      );
    }

    testWidgets('renders the book and its edition', (tester) async {
      final now = DateTime.now();

      await db.into(db.catalogBooks).insert(
            CatalogBooksCompanion.insert(
              id: const Value(801),
              title: 'Rüzgarın Gölgesi',
              authors: const Value(['Carlos Ruiz Zafón']),
              publisher: const Value('Everest Yayınları'),
              publishYear: const Value(2001),
            ),
          );

      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'bd_1',
              bookId: const Value(801),
              confidence: MatchConfidence.matched,
              spineColor: const Value('#C9963F'),
              addedAt: now,
            ),
          );

      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(wrap(const BookDetailScreen(userBookId: 'bd_1')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Rüzgarın Gölgesi'), findsWidgets);
      expect(find.text('Carlos Ruiz Zafón'), findsWidgets);
      await tester.tap(find.byTooltip('Kitap bilgileri'));
      await tester.pumpAndSettle();
      expect(find.text('Everest Yayınları, 2001'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('edit details dialog updates title', (tester) async {
      final now = DateTime.now();

      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'bd_edit',
              manualTitle: const Value('Eski Başlık'),
              manualAuthor: const Value('Eski Yazar'),
              confidence: MatchConfidence.matched,
              addedAt: now,
            ),
          );

      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(wrap(const BookDetailScreen(userBookId: 'bd_edit')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Eski Başlık'), findsWidgets);

      // Edit lives in the info sheet
      await tester.tap(find.byTooltip('Kitap bilgileri'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(PrimaryButton, 'Düzenle'));
      await tester.pumpAndSettle();

      expect(find.text('Bilgileri Düzenle'), findsOneWidget);

      // Change title
      final titleField = find.widgetWithText(TextField, 'Eski Başlık');
      await tester.enterText(titleField, 'Yeni Başlık');
      await tester.pumpAndSettle();

      // Tap Save
      await tester.tap(find.widgetWithText(PrimaryButton, 'Kaydet'));
      await tester.pumpAndSettle();

      // Verify update
      final updated = await (db.select(db.userBooks)..where((u) => u.id.equals('bd_edit'))).getSingle();
      expect(updated.manualTitle, 'Yeni Başlık');

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('delete book removes book from database', (tester) async {
      final now = DateTime.now();

      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'bd_del',
              manualTitle: const Value('Silinecek Kitap'),
              confidence: MatchConfidence.matched,
              addedAt: now,
            ),
          );

      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(wrap(const BookDetailScreen(userBookId: 'bd_del')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      // Remove lives in the info sheet
      await tester.tap(find.byTooltip('Kitap bilgileri'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(PrimaryButton, 'Kaldır'));
      await tester.pumpAndSettle();

      expect(find.text('Kitabı Kaldır'), findsOneWidget);

      // Confirm delete
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Kaldır'),
        ),
      );
      await tester.pumpAndSettle();

      final exists = await (db.select(db.userBooks)..where((u) => u.id.equals('bd_del'))).getSingleOrNull();
      expect(exists, isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('lends the book and takes it back', (tester) async {
      final now = DateTime.now();

      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'bd_loan_widget',
              manualTitle: const Value('Fahrenheit 451'),
              manualAuthor: const Value('Ray Bradbury'),
              confidence: MatchConfidence.matched,
              shelfPosition: const Value(5),
              addedAt: now,
            ),
          );

      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(wrap(const BookDetailScreen(userBookId: 'bd_loan_widget')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Soldan 5. kitap'), findsOneWidget);

      await tester.tap(find.widgetWithText(GlassPrimaryButton, 'Ödünç Ver'));
      await tester.pumpAndSettle();

      expect(find.text('Ödünç Ver'), findsWidgets);

      // Enter borrower name into dialog's first textfield
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ).first,
        'Zeynep Kaya',
      );
      await tester.pump();

      // Submit dialog
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(PrimaryButton, 'Ödünç Ver'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ödünçte: Zeynep Kaya'), findsOneWidget);

      await tester.tap(find.widgetWithText(GlassPrimaryButton, 'İade Al'));
      await tester.pumpAndSettle();

      expect(find.text('Soldan 5. kitap'), findsOneWidget);
      expect(
        find.widgetWithText(GlassPrimaryButton, 'Ödünç Ver'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  });
}
