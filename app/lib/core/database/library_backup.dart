import 'dart:convert';

import 'package:drift/drift.dart';

import 'app_database.dart';
import 'tables.dart';

class LibraryNotEmpty implements Exception {}

class LibraryBackup {
  const LibraryBackup(this.db);
  final AppDatabase db;

  Future<String> exportJson() => db.transaction(() async {
    Future<List<Map<String, dynamic>>>
    rows<T extends Table, D extends DataClass>(TableInfo<T, D> table) async => [
      for (final row in await db.select(table).get())
        row.toJson()
          ..remove('capturePath')
          ..remove('pendingSync'),
    ];

    final books = await rows(db.userBooks);
    final catalogIds = books.map((book) => book['bookId']).toSet();
    return jsonEncode({
      'format': 'rafca-1',
      'catalog': [
        for (final book in await rows(db.catalogBooks))
          if (catalogIds.contains(book['id'])) book,
      ],
      'shelves': await rows(db.shelves),
      'books': books,
      'scans': await rows(db.scans),
      'loans': await rows(db.bookLoans),
    });
  });

  Future<void> importJson(String content) async {
    final data = jsonDecode(content);
    if (data is! Map<String, dynamic> || data['format'] != 'rafca-1') {
      throw const FormatException();
    }
    await restore(data, local: true);
  }

  Future<void> requireEmpty() async {
    for (final table in <TableInfo<Table, dynamic>>[
      db.userBooks,
      db.shelves,
      db.scans,
      db.bookLoans,
      db.syncQueueEntries,
    ]) {
      if (await (db.select(table)..limit(1)).getSingleOrNull() != null) {
        throw LibraryNotEmpty();
      }
    }
  }

  Future<void> restore(Map<String, dynamic> data, {required bool local}) =>
      db.transaction(() async {
        await requireEmpty();
        Iterable<Map<String, dynamic>> rows(String key) sync* {
          final rawList = data[key];
          if (rawList is! List) {
            throw const FormatException('Missing or invalid section list');
          }
          for (final entry in rawList) {
            if (entry is! Map<String, dynamic>) {
              throw const FormatException('Invalid row entry');
            }
            if (key != 'catalog') {
              final id = entry['id'];
              if (id is! String || id.trim().isEmpty) {
                throw const FormatException('Invalid row id');
              }
            }
            yield {...entry, 'capturePath': null, 'pendingSync': local};
          }
        }

        Future<void> queue(SyncEntity entity, String id) async {
          if (local) {
            await db.syncQueueDao.enqueue(
              entity: entity,
              rowId: id,
              operation: SyncOperation.upsert,
            );
          }
        }

        // The catalogue cache may survive a library reset.
        await db.delete(db.catalogBooks).go();
        for (final row in rows('catalog')) {
          row['authors'] = List<String>.from(row['authors'] as List);
          await db.into(db.catalogBooks).insert(CatalogBook.fromJson(row));
        }
        for (final row in rows('shelves')) {
          final shelf = Shelf.fromJson(row);
          await db.into(db.shelves).insert(shelf);
          await queue(SyncEntity.shelf, shelf.id);
        }
        for (final row in rows('books')) {
          final book = UserBook.fromJson(row);
          await db.into(db.userBooks).insert(book);
          await queue(SyncEntity.userBook, book.id);
        }
        for (final row in rows('scans')) {
          final scan = Scan.fromJson(row);
          await db.into(db.scans).insert(scan);
          await queue(SyncEntity.scan, scan.id);
        }
        for (final row in rows('loans')) {
          final loan = BookLoan.fromJson(row);
          await db.into(db.bookLoans).insert(loan);
          await queue(SyncEntity.loan, loan.id);
        }
      });
}
