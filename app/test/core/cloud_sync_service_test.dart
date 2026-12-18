import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafca/core/database/app_database.dart';
import 'package:rafca/core/database/tables.dart';
import 'package:rafca/core/database/library_backup.dart';
import 'package:rafca/core/sync/cloud_restore.dart';
import 'package:rafca/core/sync/cloud_sync_service.dart';

class _RecordingSyncGateway implements RemoteSyncGateway {
  _RecordingSyncGateway({
    this.failTables = const {},
  });

  static const userId = '11111111-1111-1111-1111-111111111111';
  final Set<String> failTables;
  final List<(String table, Map<String, dynamic> row)> upserts = [];
  final List<(String table, String id, String userId)> deletes = [];

  @override
  bool get isConfigured => true;

  @override
  Future<String> ensureAuthenticatedUserId() async => userId;

  @override
  Future<void> upsertRow(String table, Map<String, dynamic> row) async {
    if (failTables.contains(table)) {
      throw StateError('simulated failure for $table');
    }
    upserts.add((table, Map<String, dynamic>.from(row)));
  }

  @override
  Future<void> deleteRow(String table, String id, String userId) async {
    if (failTables.contains(table)) {
      throw StateError('simulated delete failure for $table');
    }
    deletes.add((table, id, userId));
  }
}

void main() {
  group('toDeterministicUuid', () {
    test('preserves valid UUIDs normalized to lowercase', () {
      const id = 'A1111111-2222-3333-4444-555555555555';
      expect(toDeterministicUuid(id), 'a1111111-2222-3333-4444-555555555555');
    });

    test('maps arbitrary local IDs deterministically to RFC 4122 UUIDv5', () {
      final a1 = toDeterministicUuid('book_1730000001');
      final a2 = toDeterministicUuid('book_1730000001');
      final b = toDeterministicUuid('book_1730000002');

      expect(a1, equals(a2));
      expect(a1, isNot(equals(b)));
      expect(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-5[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ).hasMatch(a1),
        isTrue,
      );
    });
  });

  group('CloudSyncService', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('skips cleanly when gateway is unconfigured', () async {
      final service = CloudSyncService(
        db: db,
        gateway: const UnconfiguredRemoteSyncGateway(),
      );

      expect(service.isConfigured, isFalse);
      final report = await service.syncPending();
      expect(report.synced, 0);
      expect(report.failed, 0);
      expect(report.skippedReason, 'not_configured');
    });

    test('drains shelves, books, scans, and loans without leaking image paths', () async {
      final gateway = _RecordingSyncGateway();
      final service = CloudSyncService(db: db, gateway: gateway);
      final now = DateTime.utc(2026, 12, 2, 10, 0);

      await db.into(db.shelves).insert(
            ShelvesCompanion.insert(
              id: 'shelf_living_room',
              name: 'Salon',
              sortOrder: const Value(1),
              createdAt: now,
            ),
          );
      await db.syncQueueDao.enqueue(
        entity: SyncEntity.shelf,
        rowId: 'shelf_living_room',
        operation: SyncOperation.upsert,
        at: now,
      );

      await db.into(db.catalogBooks).insert(
            CatalogBooksCompanion.insert(
              id: const Value(42),
              title: 'Tutunamayanlar',
              authors: const Value(['Oğuz Atay']),
            ),
          );

      await db.into(db.userBooks).insert(
            UserBooksCompanion.insert(
              id: 'book_local_1',
              bookId: const Value(42),
              shelfId: const Value('shelf_living_room'),
              status: const Value(ReadingStatus.read),
              confidence: MatchConfidence.matched,
              spineColor: const Value('#C8A96B'),
              capturePath: const Value('/private/device/crop_secret.jpg'),
              shelfPosition: const Value(3),
              addedAt: now,
            ),
          );
      await db.syncQueueDao.enqueue(
        entity: SyncEntity.userBook,
        rowId: 'book_local_1',
        operation: SyncOperation.upsert,
        at: now,
      );

      await db.into(db.scans).insert(
            ScansCompanion.insert(
              id: 'scan_local_1',
              detectedCount: const Value(8),
              matchedCount: const Value(7),
              capturePath: const Value('/private/device/shelf_photo_secret.jpg'),
              createdAt: now,
            ),
          );
      await db.syncQueueDao.enqueue(
        entity: SyncEntity.scan,
        rowId: 'scan_local_1',
        operation: SyncOperation.upsert,
        at: now,
      );

      await db.into(db.bookLoans).insert(
            BookLoansCompanion.insert(
              id: 'loan_local_1',
              userBookId: 'book_local_1',
              borrowerName: 'Ahmet',
              loanedAt: now,
            ),
          );
      await db.syncQueueDao.enqueue(
        entity: SyncEntity.loan,
        rowId: 'loan_local_1',
        operation: SyncOperation.upsert,
        at: now,
      );

      // Editing a parent after the loan must not invert foreign-key order.
      await db.syncQueueDao.enqueue(
        entity: SyncEntity.shelf,
        rowId: 'shelf_living_room',
        operation: SyncOperation.upsert,
      );
      final request = service.syncPending();
      expect(service.syncPending(), same(request));
      final report = await request;
      expect(report.synced, 4);
      expect(report.failed, 0);
      expect(await db.syncQueueDao.pending(), isEmpty);

      expect(gateway.upserts.map((u) => u.$1).toList(), [
        'shelves',
        'user_books',
        'scans',
        'book_loans',
      ]);

      final shelfPayload = gateway.upserts[0].$2;
      final bookPayload = gateway.upserts[1].$2;
      final scanPayload = gateway.upserts[2].$2;
      final loanPayload = gateway.upserts[3].$2;

      final restored = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(restored.close);
      await CloudRestore(
        LibraryBackup(restored),
        (table, offset) async => gateway.upserts
            .where((u) => u.$1 == table)
            .skip(offset)
            .map((u) => u.$2)
            .toList(),
      ).run();
      final book = await restored.select(restored.userBooks).getSingle();
      expect(book.shelfPosition, 3);
      expect(book.manualTitle, 'Tutunamayanlar');
      expect(book.pendingSync, isFalse);
      expect(
        (await restored.select(restored.bookLoans).getSingle()).userBookId,
        book.id,
      );
      expect(await restored.syncQueueDao.pending(), isEmpty);

      // Foreign keys match deterministic UUIDs
      expect(bookPayload['shelf_id'], equals(shelfPayload['id']));
      expect(loanPayload['user_book_id'], equals(bookPayload['id']));

      // Portable catalog fallback populated for external Supabase
      expect(bookPayload['manual_title'], 'Tutunamayanlar');
      expect(bookPayload['manual_author'], 'Oğuz Atay');
      expect(bookPayload['shelf_position'], 3);

      // Privacy invariant: NEVER transmit capture_path / local photo paths
      expect(bookPayload.containsKey('capture_path'), isFalse);
      expect(scanPayload.containsKey('capture_path'), isFalse);
      expect(bookPayload.toString(), isNot(contains('crop_secret')));
      expect(scanPayload.toString(), isNot(contains('shelf_photo_secret')));

      // Local pendingSync flags cleared
      final syncedBook = await (db.select(db.userBooks)
            ..where((t) => t.id.equals('book_local_1')))
          .getSingle();
      expect(syncedBook.pendingSync, isFalse);
    });

    test('forwards deletes and records errors without dropping failed entries', () async {
      final gateway = _RecordingSyncGateway(failTables: {'user_books'});
      final service = CloudSyncService(db: db, gateway: gateway);
      final now = DateTime.utc(2026, 12, 2, 10, 0);

      await db.syncQueueDao.enqueue(
        entity: SyncEntity.shelf,
        rowId: 'deleted_shelf_1',
        operation: SyncOperation.delete,
        at: now,
      );
      await db.syncQueueDao.enqueue(
        entity: SyncEntity.userBook,
        rowId: 'failing_book_1',
        operation: SyncOperation.delete,
        at: now,
      );

      final report = await service.syncPending();
      expect(report.synced, 1);
      expect(report.failed, 1);
      expect(report.hasErrors, isTrue);

      expect(gateway.deletes.length, 1);
      expect(gateway.deletes.first.$1, 'shelves');
      expect(gateway.deletes.first.$2, toDeterministicUuid('deleted_shelf_1'));

      final remaining = await db.syncQueueDao.pending();
      expect(remaining.length, 1);
      expect(remaining.first.rowId, 'failing_book_1');
      expect(remaining.first.attempts, 1);
      expect(remaining.first.lastError, contains('simulated delete failure'));
    });
  });
}
