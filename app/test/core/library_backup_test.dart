import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafca/core/database/app_database.dart';
import 'package:rafca/core/database/library_backup.dart';
import 'package:rafca/core/database/tables.dart';

void main() {
  late AppDatabase db;
  late LibraryBackup backup;
  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    backup = LibraryBackup(db);
  });
  tearDown(() => db.close());

  test(
    'portable backup keeps unconfirmed books, empty shelves and loan history',
    () async {
      final now = DateTime.utc(2026);
      await db
          .into(db.shelves)
          .insert(
            ShelvesCompanion.insert(id: 's', name: 'Empty', createdAt: now),
          );
      await db
          .into(db.catalogBooks)
          .insert(
            CatalogBooksCompanion.insert(
              id: const Value(1),
              title: 'Title',
              authors: const Value(['Author']),
            ),
          );
      await db
          .into(db.userBooks)
          .insert(
            UserBooksCompanion.insert(
              id: 'b',
              bookId: const Value(1),
              confidence: MatchConfidence.review,
              addedAt: now,
              shelfPosition: const Value(3),
              capturePath: const Value('/private/path'),
            ),
          );
      await db
          .into(db.bookLoans)
          .insert(
            BookLoansCompanion.insert(
              id: 'l',
              userBookId: 'b',
              borrowerName: 'Test',
              loanedAt: now,
              returnedAt: Value(now),
            ),
          );
      await db
          .into(db.scans)
          .insert(
            ScansCompanion.insert(
              id: 't',
              createdAt: now,
              capturePath: const Value('/private/scan'),
            ),
          );
      await db.into(db.catalogBooks).insert(
      CatalogBooksCompanion.insert(id: const Value(2), title: 'Deleted'),
    );
    final content = await backup.exportJson();
    expect(content, isNot(contains('Deleted')));
      expect(content, isNot(contains('/private')));
      await expectLater(
        backup.importJson(content),
        throwsA(isA<LibraryNotEmpty>()),
      );
      final target = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(target.close);
      final portable = LibraryBackup(target);
      await portable.importJson(content);
      expect(jsonDecode(await portable.exportJson()), jsonDecode(content));
      expect(await target.syncQueueDao.pending(), hasLength(4));
    },
  );

  test(
    'invalid loan rolls back shelves and queue, legacy files rejected',
    () async {
      final data = jsonDecode(await backup.exportJson());
      data['shelves'] = [
        {'id': 's', 'name': 'Shelf', 'sortOrder': 0, 'createdAt': 0},
      ];
      data['loans'] = [
        {
          'id': 'l',
          'userBookId': 'missing',
          'borrowerName': 'Test',
          'loanedAt': 0,
        },
      ];
      await expectLater(backup.importJson(jsonEncode(data)), throwsA(anything));
      expect(await db.select(db.shelves).get(), isEmpty);
      expect(await db.syncQueueDao.pending(), isEmpty);
      await expectLater(backup.importJson('[]'), throwsFormatException);
    },
  );
}
