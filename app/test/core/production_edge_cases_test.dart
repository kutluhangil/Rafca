import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:rafca/core/api/match_api_client.dart';
import 'package:rafca/core/database/app_database.dart';
import 'package:rafca/core/database/library_backup.dart';
import 'package:rafca/core/database/tables.dart';
import 'package:rafca/core/sync/cloud_sync_service.dart';
import 'package:rafca/design/components/primary_button.dart';
import 'package:rafca/design/theme/spine_theme.dart';
import 'package:rafca/features/ar_lens/models/ar_lens_models.dart';
import 'package:rafca/features/ar_lens/services/ar_matching_engine.dart';
import 'package:rafca/features/ar_lens/state/ar_lens_controller.dart';
import 'package:rafca/features/capture/preprocessing/preprocessor.dart';
import 'package:rafca/features/capture/scan/ocr_engine.dart';
import 'package:rafca/features/capture/scan/scan_controller.dart';
import 'package:rafca/features/capture/state/capture_notifier.dart';
import 'package:rafca/features/library/data/library_repository.dart';
import 'package:rafca/features/library/models/library_models.dart';
import 'package:rafca/features/library/screens/book_detail_screen.dart';
import 'package:rafca/features/library/screens/library_screen.dart';
import 'package:rafca/features/review/models/review_models.dart';
import 'package:rafca/features/review/screens/scan_results_screen.dart';
import 'package:rafca/features/review/state/review_controller.dart';
import 'package:rafca/features/settings/services/export_service.dart';
import 'package:rafca/l10n/app_localizations.dart';
import 'package:spine_clustering/spine_clustering.dart';

class _RecordingSyncGateway implements RemoteSyncGateway {
  final List<String> ops = [];

  @override
  bool get isConfigured => true;

  @override
  Future<String> ensureAuthenticatedUserId() async =>
      '11111111-1111-4111-8111-111111111111';

  @override
  Future<void> upsertRow(String table, Map<String, dynamic> row) async {
    ops.add('upsert:$table');
  }

  @override
  Future<void> deleteRow(String table, String id, String userId) async {
    ops.add('delete:$table');
  }
}

class _DelayedOcrEngine implements OcrEngine {
  _DelayedOcrEngine(this.completer);

  final Completer<List<OcrTextElement>> completer;

  @override
  Future<List<OcrTextElement>> recognizePath(
    String imagePath, {
    int rotationDegrees = 0,
    int? imageWidth,
    int? imageHeight,
  }) =>
      completer.future;

  @override
  Future<List<OcrTextElement>> recognizeRawFrame({
    required Uint8List bytes,
    required int width,
    required int height,
    required int rotationDegrees,
    required int formatRawValue,
    required int bytesPerRow,
  }) =>
      completer.future;

  @override
  void dispose() {}
}

void main() {
  group('Production edge-case regressions', () {
    late AppDatabase db;
    late LibraryRepository repo;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      repo = LibraryRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('deleteBook cascades loan history cleanly under PRAGMA foreign_keys = ON', () async {
      final bookId = await repo.addBook(
        manualTitle: 'Tutunamayanlar',
        manualAuthor: 'Oğuz Atay',
      );
      final loan1 = await repo.loanBook(userBookId: bookId, borrowerName: 'Ali');
      await repo.returnBook(loan1);
      final loan2 = await repo.loanBook(userBookId: bookId, borrowerName: 'Veli');

      await repo.deleteBook(bookId);

      expect(await (db.select(db.userBooks)..where((u) => u.id.equals(bookId))).getSingleOrNull(), null);
      expect(await (db.select(db.bookLoans)..where((l) => l.userBookId.equals(bookId))).get(), isEmpty);

      final queue = await db.syncQueueDao.pending();
      expect(queue.any((e) => e.entity == SyncEntity.loan && e.rowId == loan1 && e.operation == SyncOperation.delete), isTrue);
      expect(queue.any((e) => e.entity == SyncEntity.loan && e.rowId == loan2 && e.operation == SyncOperation.delete), isTrue);
      expect(queue.any((e) => e.entity == SyncEntity.userBook && e.rowId == bookId && e.operation == SyncOperation.delete), isTrue);
    });

    test('rapid double loanBook closes previous loan and watchBook survives duplicate active loans', () async {
      final bookId = await repo.addBook(
        manualTitle: 'Dune',
        manualAuthor: 'Frank Herbert',
      );
      final id1 = await repo.loanBook(userBookId: bookId, borrowerName: 'First');
      final id2 = await repo.loanBook(userBookId: bookId, borrowerName: 'Second');
      expect(id1, isNot(id2));

      final activeLoans = await repo.watchLoans(activeOnly: true).first;
      expect(activeLoans.length, 1);
      expect(activeLoans.first.borrowerName, 'Second');

      // Even if corrupted/imported data has two active loans, watchBook never throws StateError.
      await db.into(db.bookLoans).insert(
            BookLoansCompanion.insert(
              id: 'corrupt_extra_loan',
              userBookId: bookId,
              borrowerName: 'Extra',
              loanedAt: DateTime.now().add(const Duration(seconds: 5)),
            ),
          );
      final book = await repo.watchBook(bookId).first;
      expect(book, isNotNull);
      expect(book!.isOnLoan, isTrue);
    });

    test('watchShelves updates reactively on book assignment and excludes pending items', () async {
      final shelfId = await repo.createShelf('Bilim Kurgu');
      final bookId = await repo.addBook(manualTitle: 'Mülksüzler', spineColor: '#2E4C6D');

      // Insert a pending (review) book assigned to the same shelf.
      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'pending_shelf_book',
              manualTitle: const Value('Belirsiz'),
              shelfId: Value(shelfId),
              confidence: MatchConfidence.review,
              addedAt: DateTime.now(),
            ),
          );

      final emissions = <List<LibraryShelf>>[];
      final sub = repo.watchShelves().listen(emissions.add);
      addTearDown(sub.cancel);

      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(emissions.last.single.bookCount, 0);

      await repo.updateBookShelf(bookId, shelfId);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(emissions.last.single.bookCount, 1);
      expect(emissions.last.single.spineColors, ['#2E4C6D']);
    });

    testWidgets('BookDetailScreen does not crash when book has shelfId while shelves stream loads', (tester) async {
      final shelfId = await repo.createShelf('Klasikler');
      final bookId = await repo.addBook(manualTitle: 'Huzur', manualAuthor: 'Tanpınar');
      await repo.updateBookShelf(bookId, shelfId);

      // Simulate shelves stream still loading on frame 1.
      final neverComplete = StreamController<List<LibraryShelf>>();
      addTearDown(neverComplete.close);

      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            libraryShelvesProvider.overrideWith((ref) => neverComplete.stream),
          ],
          child: MaterialApp(
            theme: SpineTheme.light,
            locale: const Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: BookDetailScreen(userBookId: bookId),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), null);
      expect(find.text('Huzur'), findsWidgets);

      // The shelf picker lives in the info sheet.
      await tester.tap(find.byTooltip('Kitap bilgileri'));
      await tester.pumpAndSettle();
      expect(find.text('Bulunduğu Raf'), findsOneWidget);
      expect(tester.takeException(), null);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    test('setManualEntry clears previous selectedBook and selectAlternative clears manual fields', () {
      const initial = ReviewBatch(
        scanId: 'scan_override',
        sourceImagePath: '',
        items: [
          ReviewItem(
            id: 'c1',
            cropPath: '',
            spineColor: '#8B3A2B',
            rawText: 'WRONG MATCH',
            confidence: MatchConfidence.matched,
            confidenceScore: 0.9,
            selectedBook: ReviewCandidateBook(
              id: 777,
              title: 'Yanlış Kitap',
              author: 'Yanlış Yazar',
              score: 0.9,
            ),
          ),
        ],
      );

      final notifier = ReviewStateNotifier(initial);
      notifier.setManualEntry('c1', 'Doğru Kitap', 'Doğru Yazar');

      final afterManual = notifier.state.items.single;
      expect(afterManual.selectedBook, null);
      expect(afterManual.displayTitle, 'Doğru Kitap');
      expect(afterManual.displayAuthor, 'Doğru Yazar');

      notifier.selectAlternative(
        'c1',
        const ReviewCandidateBook(id: 888, title: 'Katalog Kitabı', author: 'Katalog Yazarı'),
      );
      final afterSelect = notifier.state.items.single;
      expect(afterSelect.selectedBook?.id, 888);
      expect(afterSelect.manualTitle, null);
      expect(afterSelect.manualAuthor, null);
      expect(afterSelect.displayTitle, 'Katalog Kitabı');
    });

    test('computeShelfTiltDegrees treats upright portrait and landscape as leveled and flat table as unlevel', () {
      // Portrait upright facing vertical bookshelf
      final portrait = computeShelfTiltDegrees(0.0, 9.81, 0.0);
      expect(portrait.rollDegrees.abs(), lessThan(0.1));
      expect(portrait.pitchDegrees.abs(), lessThan(0.1));

      // Landscape upright facing vertical bookshelf
      final landscape = computeShelfTiltDegrees(9.81, 0.0, 0.0);
      expect(landscape.rollDegrees.abs(), lessThan(0.1));
      expect(landscape.pitchDegrees.abs(), lessThan(0.1));

      // Lying flat on a table facing ceiling -> pitch = 90° (NOT leveled!)
      final flat = computeShelfTiltDegrees(0.0, 0.0, 9.81);
      expect(flat.pitchDegrees.abs(), closeTo(90.0, 0.5));
    });

    test('CapturePreprocessor.warpPerspective bounds output dimensions before allocation', () {
      final src = img.Image(width: 200, height: 100);
      const preprocessor = CapturePreprocessor();
      final warped = preprocessor.warpPerspective(
        src,
        const [
          math.Point(0, 0),
          math.Point(200, 0),
          math.Point(200, 100),
          math.Point(0, 100),
        ],
        maxOutputSide: 50,
      );
      expect(warped.width, 50);
      expect(warped.height, 25);
    });

    test('stableSyntheticCatalogId is deterministic and stays in high 30-bit range', () {
      final a = stableSyntheticCatalogId('isbn:9789754704723');
      final b = stableSyntheticCatalogId('isbn:9789754704723');
      final c = stableSyntheticCatalogId('isbn:9786053754794');
      expect(a, b);
      expect(a, isNot(c));
      expect(a, greaterThanOrEqualTo(0x40000000));
      expect(a, lessThanOrEqualTo(0x7FFFFFFF));
    });

    test('LibraryBackup.importJson throws FormatException on missing sections or non-string ids', () async {
      final backup = LibraryBackup(db);
      await expectLater(
        backup.importJson(jsonEncode({'format': 'rafca-1'})),
        throwsFormatException,
      );
      await expectLater(
        backup.importJson(jsonEncode({
          'format': 'rafca-1',
          'catalog': [],
          'shelves': [{'id': 123}],
          'books': [],
          'scans': [],
          'loans': [],
        })),
        throwsFormatException,
      );
    });

    test('ExportService.generateCsv escapes carriage returns per RFC 4180', () {
      const service = ExportService();
      final csv = service.generateCsv([
        LibraryBook(
          id: 'ub_cr',
          title: 'Line1\rLine2',
          author: 'Author',
          status: ReadingStatus.unread,
          confidence: MatchConfidence.matched,
          addedAt: DateTime.utc(2026),
        ),
      ]);
      expect(csv, contains('"Line1\rLine2"'));
    });

    test('CloudSyncService drains upserts parent-first and deletes child-first', () async {
      final shelfId = await repo.createShelf('Roman');
      final bookId = await repo.addBook(manualTitle: 'Kürk Mantolu Madonna');
      await repo.updateBookShelf(bookId, shelfId);
      final loanId = await repo.loanBook(userBookId: bookId, borrowerName: 'Can');

      // Now delete the book (enqueues loan delete + userBook delete) and delete shelf.
      await repo.deleteBook(bookId);
      await repo.deleteShelf(shelfId);

      // Also enqueue a surviving book upsert to verify upserts run before deletes.
      await repo.addBook(manualTitle: 'Saatleri Ayarlama Enstitüsü');

      final gateway = _RecordingSyncGateway();
      final sync = CloudSyncService(db: db, gateway: gateway);
      final report = await sync.syncPending();

      expect(report.failed, 0);
      expect(loanId, isNotEmpty);

      final upsertIdx = gateway.ops.indexOf('upsert:user_books');
      final loanDelIdx = gateway.ops.indexOf('delete:book_loans');
      final bookDelIdx = gateway.ops.indexOf('delete:user_books');
      final shelfDelIdx = gateway.ops.indexOf('delete:shelves');
      expect(upsertIdx, lessThan(loanDelIdx));
      expect(loanDelIdx, lessThan(bookDelIdx));
      expect(bookDelIdx, lessThan(shelfDelIdx));
    });

    test('deleteShelf marks unlinked books pendingSync and enqueues userBook upserts', () async {
      final shelfId = await repo.createShelf('Tarih');
      final bookId = await repo.addBook(manualTitle: 'Nutuk');
      await repo.updateBookShelf(bookId, shelfId);

      // Clear queue to isolate deleteShelf side effects.
      await db.delete(db.syncQueueEntries).go();
      await repo.deleteShelf(shelfId);

      final queue = await db.syncQueueDao.pending();
      expect(
        queue.any((e) =>
            e.entity == SyncEntity.userBook &&
            e.rowId == bookId &&
            e.operation == SyncOperation.upsert),
        isTrue,
      );
      expect(
        queue.any((e) =>
            e.entity == SyncEntity.shelf &&
            e.rowId == shelfId &&
            e.operation == SyncOperation.delete),
        isTrue,
      );
    });

    test('deleteBook and clearAllData clean up orphaned on-device capture files', () async {
      final tmpDir = await Directory.systemTemp.createTemp('rafca_cleanup_');
      addTearDown(() async {
        if (tmpDir.existsSync()) await tmpDir.delete(recursive: true);
      });

      final crop1 = File('${tmpDir.path}/spine_1.png')..writeAsBytesSync([1, 2, 3]);
      final crop2 = File('${tmpDir.path}/spine_2.png')..writeAsBytesSync([4, 5, 6]);
      final scanImg = File('${tmpDir.path}/shelf_1.jpg')..writeAsBytesSync([7, 8, 9]);

      await db.into(db.scans).insert(
            ScansCompanion.insert(
              id: 'scan_clean',
              capturePath: Value(scanImg.path),
              createdAt: DateTime.now(),
            ),
          );
      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'ub_clean_1',
              manualTitle: const Value('Book 1'),
              capturePath: Value(crop1.path),
              confidence: MatchConfidence.matched,
              addedAt: DateTime.now(),
            ),
          );
      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'ub_clean_2',
              manualTitle: const Value('Book 2'),
              capturePath: Value(crop2.path),
              confidence: MatchConfidence.matched,
              addedAt: DateTime.now(),
            ),
          );

      await repo.deleteBook('ub_clean_1');
      expect(crop1.existsSync(), isFalse);
      expect(crop2.existsSync(), isTrue);

      await repo.clearAllData();
      expect(crop2.existsSync(), isFalse);
      expect(scanImg.existsSync(), isFalse);
    });

    test('MatchApiClient chunks >50 spines across multiple requests and clamps text', () async {
      final batchSizes = <int>[];
      var maxTextSeen = 0;

      final mockHttp = MockClient((request) async {
        final decoded = jsonDecode(request.body) as Map<String, dynamic>;
        final spines = decoded['spines'] as List<dynamic>;
        batchSizes.add(spines.length);
        final results = <Map<String, dynamic>>[];
        for (final s in spines.cast<Map<String, dynamic>>()) {
          final fwdLen = (s['forward'] as String).runes.length;
          if (fwdLen > maxTextSeen) maxTextSeen = fwdLen;
          results.add({
            'id': s['id'],
            'query': s['forward'],
            'confidence': 'unknown',
            'source': 'none',
            'hits': const <dynamic>[],
          });
        }
        return http.Response.bytes(
          utf8.encode(jsonEncode({'results': results})),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final client = MatchApiClient(
        baseUrl: 'https://example.test',
        httpClient: mockHttp,
      );
      final inputs = [
        for (var i = 0; i < 120; i++)
          MatchSpineInput(
            id: 's$i',
            forward: i == 0 ? 'İ' * 700 : 'Book $i',
          ),
      ];

      final responses = await client.matchSpines(inputs);
      expect(responses.length, 120);
      expect(batchSizes, [50, 50, 20]);
      expect(maxTextSeen, MatchSpineInput.maxSpineTextRunes);
    });

    test('ArMatchingEngine folds Turkish dotted/dotless I without splitting words', () {
      final engine = ArMatchingEngine();
      engine.updateIndex([
        LibraryBook(
          id: 'tr_1',
          title: 'İstanbul Hatırası',
          author: 'Ahmet Ümit',
          status: ReadingStatus.read,
          confidence: MatchConfidence.matched,
          addedAt: DateTime.utc(2026),
        ),
      ]);

      final hit = engine.classifyText(
        id: 'ar_tr',
        rawText: 'İSTANBUL HATIRASI AHMET ÜMİT',
        normalizedRect: const Rect.fromLTWH(0, 0, 0.2, 0.8),
      );
      expect(hit.status, ArBookStatus.ownedRead);
      expect(hit.matchedTitle, 'İstanbul Hatırası');
    });

    test('ArLensController ignores late OCR frame after stopLens and survives dispose', () async {
      final completer = Completer<List<OcrTextElement>>();
      final controller = ArLensController(
        engine: ArMatchingEngine(),
        repo: repo,
        ocrEngine: _DelayedOcrEngine(completer),
      );
      await controller.startLens();
      expect(controller.canAcceptFrame, isTrue);

      final inFlight = controller.processFrame(
        imagePath: '/tmp/frame.jpg',
        imageWidth: 100,
        imageHeight: 100,
      );
      expect(controller.canAcceptFrame, isFalse);

      controller.stopLens();
      completer.complete([
        const OcrTextElement(
          text: 'Ghost Book',
          corners: [Point2(0, 0), Point2(50, 0), Point2(50, 50), Point2(0, 50)],
          sourceRotation: 0,
        ),
      ]);
      await inFlight;
      expect(controller.state.isActive, isFalse);
      expect(controller.state.items, isEmpty);

      controller.dispose();
    });

    testWidgets('ScanResultsScreen enables save when discarding all existing pending items', (tester) async {
      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'pending_discard_only',
              manualTitle: const Value('Noise Spine'),
              confidence: MatchConfidence.unknown,
              addedAt: DateTime.now(),
            ),
          );

      const batch = ReviewBatch(
        scanId: 'pending_batch_1',
        sourceImagePath: '',
        isExistingPendingReview: true,
        items: [
          ReviewItem(
            id: 'pending_discard_only',
            cropPath: '',
            spineColor: '#333333',
            rawText: 'Noise Spine',
            confidence: MatchConfidence.unknown,
            confidenceScore: 0.1,
            isDiscarded: true,
          ),
        ],
      );

      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: SpineTheme.light,
            locale: const Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ScanResultsScreen(initialBatch: batch),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final saveBtn = find.widgetWithText(PrimaryButton, 'Kaydet');
      expect(saveBtn, findsOneWidget);
      final widget = tester.widget<PrimaryButton>(saveBtn);
      expect(widget.onPressed, isNotNull);

      final notifier = ReviewStateNotifier(batch);
      await notifier.saveMatchedToLibrary(db);
      expect(
        await (db.select(db.userBooks)
              ..where((u) => u.id.equals('pending_discard_only')))
            .getSingleOrNull(),
        isNull,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('LibraryScreen displays PendingReviewsBanner even when confirmed library is empty', (tester) async {
      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'pending_only_book',
              manualTitle: const Value('Belirsiz Kitap'),
              confidence: MatchConfidence.review,
              addedAt: DateTime.now(),
            ),
          );

      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: SpineTheme.light,
            locale: const Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: LibraryScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('1'), findsWidgets);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  });
}
