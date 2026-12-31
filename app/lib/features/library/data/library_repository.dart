import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../review/models/review_models.dart';
import '../models/library_models.dart';
import 'demo_library.dart';

class LibraryRepository {
  LibraryRepository(this._db);

  final AppDatabase _db;
  static int _idCounter = 0;

  static String _nextLocalId(String prefix) {
    _idCounter = (_idCounter + 1) & 0xFFFF;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
  }

  /// Watch all books in the library. Supports filtering and sorting.
  Stream<List<LibraryBook>> watchLibraryBooks({
    String? shelfId,
    ReadingStatus? statusFilter,
    MatchConfidence? confidenceFilter,
    bool? onLoanFilter,
    BookSortOption sortOption = BookSortOption.addedAtDesc,
    String? searchQuery,
  }) {
    final query = _db.select(_db.userBooks).join([
      leftOuterJoin(
        _db.catalogBooks,
        _db.catalogBooks.id.equalsExp(_db.userBooks.bookId),
      ),
      leftOuterJoin(
        _db.shelves,
        _db.shelves.id.equalsExp(_db.userBooks.shelfId),
      ),
      leftOuterJoin(
        _db.bookLoans,
        _db.bookLoans.userBookId.equalsExp(_db.userBooks.id) &
            _db.bookLoans.returnedAt.isNull(),
      ),
    ]);

    // BluePrint §8: UNKNOWN and REVIEW items stay in the pending review banner
    // and are not mixed with confirmed library books unless explicitly filtered.
    query.where(
      confidenceFilter != null
          ? _db.userBooks.confidence.equalsValue(confidenceFilter)
          : _db.userBooks.confidence.equalsValue(MatchConfidence.matched),
    );

    if (shelfId != null) {
      query.where(_db.userBooks.shelfId.equals(shelfId));
    }

    if (statusFilter != null) {
      query.where(_db.userBooks.status.equalsValue(statusFilter));
    }

    if (onLoanFilter == true) {
      query.where(_db.bookLoans.id.isNotNull() & _db.bookLoans.returnedAt.isNull());
    }

    switch (sortOption) {
      case BookSortOption.addedAtDesc:
        query.orderBy([OrderingTerm.desc(_db.userBooks.addedAt)]);
      case BookSortOption.titleAsc:
      case BookSortOption.authorAsc:
        // Resolved title/author combines manual overrides and catalog metadata,
        // so deterministic case-insensitive ordering runs after row mapping.
        query.orderBy([OrderingTerm.desc(_db.userBooks.addedAt)]);
      case BookSortOption.shelfPositionAsc:
        query.orderBy([
          OrderingTerm.asc(_db.userBooks.shelfPosition),
          OrderingTerm.asc(_db.userBooks.addedAt),
        ]);
    }

    return query.watch().map((rows) {
      final mapped = _mapRows(rows, searchQuery);
      if (sortOption == BookSortOption.titleAsc) {
        mapped.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      } else if (sortOption == BookSortOption.authorAsc) {
        mapped.sort(
          (a, b) => a.author.toLowerCase().compareTo(b.author.toLowerCase()),
        );
      }
      return mapped;
    });
  }

  static String _resolveTitle(UserBook userBook, CatalogBook? catalogBook) {
    final manual = userBook.manualTitle?.trim();
    if (manual != null && manual.isNotEmpty) return manual;
    final catalog = catalogBook?.title.trim();
    if (catalog != null && catalog.isNotEmpty) return catalog;
    return 'Bilinmeyen Eser';
  }

  static String _resolveAuthor(UserBook userBook, CatalogBook? catalogBook) {
    final manual = userBook.manualAuthor?.trim();
    if (manual != null && manual.isNotEmpty) return manual;
    if (catalogBook != null && catalogBook.authors.isNotEmpty) {
      final first = catalogBook.authors.first.trim();
      if (first.isNotEmpty) return first;
    }
    return 'Bilinmeyen Yazar';
  }

  List<LibraryBook> _mapRows(List<TypedResult> rows, [String? searchQuery]) {
    final list = <LibraryBook>[];

    for (final row in rows) {
      final userBook = row.readTable(_db.userBooks);
      final catalogBook = row.readTableOrNull(_db.catalogBooks);
      final shelf = row.readTableOrNull(_db.shelves);
      final loan = row.readTableOrNull(_db.bookLoans);

      final title = _resolveTitle(userBook, catalogBook);
      final author = _resolveAuthor(userBook, catalogBook);

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.toLowerCase().trim();
        final matchesTitle = title.toLowerCase().contains(q);
        final matchesAuthor = author.toLowerCase().contains(q);
        final matchesPub = (catalogBook?.publisher ?? '').toLowerCase().contains(q);
        if (!matchesTitle && !matchesAuthor && !matchesPub) {
          continue;
        }
      }

      BookLoanInfo? loanInfo;
      if (loan != null && loan.returnedAt == null) {
        loanInfo = BookLoanInfo(
          id: loan.id,
          borrowerName: loan.borrowerName,
          borrowerContact: loan.borrowerContact,
          loanedAt: loan.loanedAt,
          dueDate: loan.dueDate,
          notes: loan.notes,
        );
      }

      list.add(
        LibraryBook(
          id: userBook.id,
          catalogBookId: userBook.bookId,
          title: title,
          author: author,
          publisher: catalogBook?.publisher,
          publishYear: catalogBook?.publishYear,
          coverUrl: catalogBook?.coverUrl,
          status: userBook.status,
          confidence: userBook.confidence,
          spineColor: userBook.spineColor,
          capturePath: userBook.capturePath,
          shelfPosition: userBook.shelfPosition,
          activeLoan: loanInfo,
          shelfId: userBook.shelfId,
          shelfName: shelf?.name,
          addedAt: userBook.addedAt,
        ),
      );
    }

    return list;
  }

  /// Watch count of items pending review or correction (BLUEPRINT §8).
  Stream<int> watchPendingReviewCount() {
    final countExp = _db.userBooks.id.count();
    final query = _db.selectOnly(_db.userBooks)
      ..addColumns([countExp])
      ..where(
        _db.userBooks.confidence.equalsValue(MatchConfidence.review) |
            _db.userBooks.confidence.equalsValue(MatchConfidence.unknown),
      );

    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  /// Watch shelves with confirmed book count and representative spine colors.
  ///
  /// Uses a single reactive leftOuterJoin across `shelves` and `user_books` so
  /// shelf cards update live whenever books are added, moved, or deleted,
  /// without N+1 queries or pending-review count mismatches.
  Stream<List<LibraryShelf>> watchShelves() {
    final query = _db.select(_db.shelves).join([
      leftOuterJoin(
        _db.userBooks,
        _db.userBooks.shelfId.equalsExp(_db.shelves.id) &
            _db.userBooks.confidence.equalsValue(MatchConfidence.matched),
      ),
    ])..orderBy([
        OrderingTerm.asc(_db.shelves.sortOrder),
        OrderingTerm.asc(_db.shelves.createdAt),
        OrderingTerm.asc(_db.userBooks.shelfPosition),
        OrderingTerm.asc(_db.userBooks.addedAt),
      ]);

    return query.watch().map((rows) {
      final shelfOrder = <String>[];
      final shelfMeta = <String, Shelf>{};
      final counts = <String, int>{};
      final colors = <String, List<String>>{};

      for (final row in rows) {
        final shelf = row.readTable(_db.shelves);
        final book = row.readTableOrNull(_db.userBooks);
        if (!shelfMeta.containsKey(shelf.id)) {
          shelfOrder.add(shelf.id);
          shelfMeta[shelf.id] = shelf;
          counts[shelf.id] = 0;
          colors[shelf.id] = <String>[];
        }
        if (book != null) {
          counts[shelf.id] = counts[shelf.id]! + 1;
          final color = book.spineColor;
          if (color != null && colors[shelf.id]!.length < 10) {
            colors[shelf.id]!.add(color);
          }
        }
      }

      return [
        for (final id in shelfOrder)
          LibraryShelf(
            id: id,
            name: shelfMeta[id]!.name,
            sortOrder: shelfMeta[id]!.sortOrder,
            createdAt: shelfMeta[id]!.createdAt,
            bookCount: counts[id]!,
            spineColors: colors[id]!,
          ),
      ];
    });
  }

  /// Watch a single book by its userBook ID.
  ///
  /// Uses `watch()` instead of `watchSingleOrNull()` so corrupted/imported
  /// duplicate active loan rows can never crash the detail screen with
  /// `StateError: Too many elements`.
  Stream<LibraryBook?> watchBook(String userBookId) {
    final query = _db.select(_db.userBooks).join([
      leftOuterJoin(
        _db.catalogBooks,
        _db.catalogBooks.id.equalsExp(_db.userBooks.bookId),
      ),
      leftOuterJoin(
        _db.shelves,
        _db.shelves.id.equalsExp(_db.userBooks.shelfId),
      ),
      leftOuterJoin(
        _db.bookLoans,
        _db.bookLoans.userBookId.equalsExp(_db.userBooks.id) &
            _db.bookLoans.returnedAt.isNull(),
      ),
    ])
      ..where(_db.userBooks.id.equals(userBookId))
      ..orderBy([OrderingTerm.desc(_db.bookLoans.loanedAt)]);

    return query.watch().map((rows) {
      if (rows.isEmpty) return null;
      final row = rows.first;
      final userBook = row.readTable(_db.userBooks);
      final catalogBook = row.readTableOrNull(_db.catalogBooks);
      final shelf = row.readTableOrNull(_db.shelves);
      final loan = row.readTableOrNull(_db.bookLoans);

      final loanInfo = loan != null
          ? BookLoanInfo(
              id: loan.id,
              borrowerName: loan.borrowerName,
              borrowerContact: loan.borrowerContact,
              loanedAt: loan.loanedAt,
              dueDate: loan.dueDate,
              notes: loan.notes,
            )
          : null;

      return LibraryBook(
        id: userBook.id,
        catalogBookId: userBook.bookId,
        title: _resolveTitle(userBook, catalogBook),
        author: _resolveAuthor(userBook, catalogBook),
        publisher: catalogBook?.publisher,
        publishYear: catalogBook?.publishYear,
        coverUrl: catalogBook?.coverUrl,
        status: userBook.status,
        confidence: userBook.confidence,
        spineColor: userBook.spineColor,
        capturePath: userBook.capturePath,
        shelfPosition: userBook.shelfPosition,
        activeLoan: loanInfo,
        shelfId: userBook.shelfId,
        shelfName: shelf?.name,
        addedAt: userBook.addedAt,
      );
    });
  }

  /// Updates reading status of a book and enqueues sync.
  Future<void> updateReadingStatus(String userBookId, ReadingStatus status) async {
    await _db.transaction(() async {
      await (_db.update(_db.userBooks)..where((u) => u.id.equals(userBookId))).write(
        UserBooksCompanion(
          status: Value(status),
          pendingSync: const Value(true),
        ),
      );
      await _db.syncQueueDao.enqueue(
        entity: SyncEntity.userBook,
        rowId: userBookId,
        operation: SyncOperation.upsert,
      );
    });
  }

  /// Assigns or unassigns a book to a shelf.
  Future<void> updateBookShelf(String userBookId, String? shelfId) async {
    await _db.transaction(() async {
      await (_db.update(_db.userBooks)..where((u) => u.id.equals(userBookId))).write(
        UserBooksCompanion(
          shelfId: Value(shelfId),
          pendingSync: const Value(true),
        ),
      );
      await _db.syncQueueDao.enqueue(
        entity: SyncEntity.userBook,
        rowId: userBookId,
        operation: SyncOperation.upsert,
      );
    });
  }

  /// Updates manual book details.
  Future<void> updateBookDetails(
    String userBookId, {
    required String title,
    required String author,
  }) async {
    await _db.transaction(() async {
      await (_db.update(_db.userBooks)..where((u) => u.id.equals(userBookId))).write(
        UserBooksCompanion(
          manualTitle: Value(title.trim()),
          manualAuthor: Value(author.trim()),
          pendingSync: const Value(true),
        ),
      );
      await _db.syncQueueDao.enqueue(
        entity: SyncEntity.userBook,
        rowId: userBookId,
        operation: SyncOperation.upsert,
      );
    });
  }

  /// Adds a single matched or manual book directly to the user's library and enqueues sync.
  Future<String> addBook({
    ReviewCandidateBook? candidateBook,
    String? manualTitle,
    String? manualAuthor,
    String? spineColor,
  }) async {
    final userBookId = _nextLocalId('book');
    final now = DateTime.now();

    await _db.transaction(() async {
      int? catalogBookId;
      if (candidateBook != null) {
        catalogBookId = candidateBook.id;
        await _db.into(_db.catalogBooks).insert(
              CatalogBooksCompanion(
                id: Value(candidateBook.id),
                title: Value(candidateBook.title),
                authors: Value([candidateBook.author]),
                publisher: Value(candidateBook.publisher),
                publishYear: Value(candidateBook.publishYear),
                coverUrl: Value(candidateBook.coverUrl),
              ),
              mode: InsertMode.insertOrReplace,
            );
      }

      await _db.into(_db.userBooks).insert(
            UserBooksCompanion(
              id: Value(userBookId),
              bookId: Value(catalogBookId),
              manualTitle: Value(manualTitle),
              manualAuthor: Value(manualAuthor),
              status: const Value(ReadingStatus.unread),
              confidence: const Value(MatchConfidence.matched),
              spineColor: Value(spineColor ?? '#C9963F'),
              addedAt: Value(now),
              pendingSync: const Value(true),
            ),
            mode: InsertMode.insertOrReplace,
          );

      await _db.syncQueueDao.enqueue(
        entity: SyncEntity.userBook,
        rowId: userBookId,
        operation: SyncOperation.upsert,
      );
    });

    return userBookId;
  }

  /// Deletes a book (and any dependent loan history rows) from the user's
  /// library and enqueues sync deletes atomically so SQLite FK constraints
  /// never fail when deleting a previously loaned book.
  ///
  /// Also removes the unreferenced on-device spine crop file after commit so
  /// long-lived libraries do not leak orphaned storage.
  Future<void> deleteBook(String userBookId) async {
    String? orphanedCapturePath;
    await _db.transaction(() async {
      final existing = await (_db.select(_db.userBooks)
            ..where((u) => u.id.equals(userBookId)))
          .getSingleOrNull();
      final candidatePath = existing?.capturePath;

      final loans = await (_db.select(_db.bookLoans)
            ..where((l) => l.userBookId.equals(userBookId)))
          .get();
      if (loans.isNotEmpty) {
        await (_db.delete(_db.bookLoans)
              ..where((l) => l.userBookId.equals(userBookId)))
            .go();
        for (final loan in loans) {
          await _db.syncQueueDao.enqueue(
            entity: SyncEntity.loan,
            rowId: loan.id,
            operation: SyncOperation.delete,
          );
        }
      }
      await (_db.delete(_db.userBooks)..where((u) => u.id.equals(userBookId))).go();
      await _db.syncQueueDao.enqueue(
        entity: SyncEntity.userBook,
        rowId: userBookId,
        operation: SyncOperation.delete,
      );

      if (candidatePath != null && candidatePath.isNotEmpty) {
        final stillReferenced = await (_db.select(_db.userBooks)
              ..where((u) => u.capturePath.equals(candidatePath))
              ..limit(1))
            .getSingleOrNull();
        if (stillReferenced == null) {
          orphanedCapturePath = candidatePath;
        }
      }
    });

    if (orphanedCapturePath != null) {
      await _deleteLocalFileQuietly(orphanedCapturePath!);
    }
  }

  /// Creates a new shelf and enqueues sync.
  Future<String> createShelf(String name) async {
    final id = _nextLocalId('shelf');
    final now = DateTime.now();

    await _db.transaction(() async {
      await _db.into(_db.shelves).insert(
            ShelvesCompanion(
              id: Value(id),
              name: Value(name.trim()),
              createdAt: Value(now),
              pendingSync: const Value(true),
            ),
          );
      await _db.syncQueueDao.enqueue(
        entity: SyncEntity.shelf,
        rowId: id,
        operation: SyncOperation.upsert,
      );
    });

    return id;
  }

  /// Deletes a shelf, unlinks its books, and enqueues sync updates + delete.
  Future<void> deleteShelf(String shelfId) async {
    await _db.transaction(() async {
      final affectedBooks = await (_db.select(_db.userBooks)
            ..where((u) => u.shelfId.equals(shelfId)))
          .get();
      // Unlink books from this shelf and mark them pending sync so remote
      // records do not keep a stale shelf reference.
      if (affectedBooks.isNotEmpty) {
        await (_db.update(_db.userBooks)..where((u) => u.shelfId.equals(shelfId)))
            .write(
          const UserBooksCompanion(
            shelfId: Value(null),
            pendingSync: Value(true),
          ),
        );
        for (final book in affectedBooks) {
          await _db.syncQueueDao.enqueue(
            entity: SyncEntity.userBook,
            rowId: book.id,
            operation: SyncOperation.upsert,
          );
        }
      }
      // Delete shelf
      await (_db.delete(_db.shelves)..where((s) => s.id.equals(shelfId))).go();
      await _db.syncQueueDao.enqueue(
        entity: SyncEntity.shelf,
        rowId: shelfId,
        operation: SyncOperation.delete,
      );
    });
  }

  /// Fetches all books in the library once (for export and analytics).
  Future<List<LibraryBook>> getAllBooks({String? shelfId}) async {
    final query = _db.select(_db.userBooks).join([
      leftOuterJoin(
        _db.catalogBooks,
        _db.catalogBooks.id.equalsExp(_db.userBooks.bookId),
      ),
      leftOuterJoin(
        _db.shelves,
        _db.shelves.id.equalsExp(_db.userBooks.shelfId),
      ),
      leftOuterJoin(
        _db.bookLoans,
        _db.bookLoans.userBookId.equalsExp(_db.userBooks.id) &
            _db.bookLoans.returnedAt.isNull(),
      ),
    ]);

    query.where(_db.userBooks.confidence.equalsValue(MatchConfidence.matched));

    if (shelfId != null) {
      query.where(_db.userBooks.shelfId.equals(shelfId));
    }

    query.orderBy([OrderingTerm.desc(_db.userBooks.addedAt)]);
    final rows = await query.get();
    return _mapRows(rows);
  }

  /// Fetches all unconfirmed (`review` / `unknown`) books waiting for user resolution.
  Future<List<LibraryBook>> getPendingReviewBooks() async {
    final query = _db.select(_db.userBooks).join([
      leftOuterJoin(
        _db.catalogBooks,
        _db.catalogBooks.id.equalsExp(_db.userBooks.bookId),
      ),
      leftOuterJoin(
        _db.shelves,
        _db.shelves.id.equalsExp(_db.userBooks.shelfId),
      ),
      leftOuterJoin(
        _db.bookLoans,
        _db.bookLoans.userBookId.equalsExp(_db.userBooks.id) &
            _db.bookLoans.returnedAt.isNull(),
      ),
    ]);

    query.where(
      _db.userBooks.confidence.equalsValue(MatchConfidence.review) |
          _db.userBooks.confidence.equalsValue(MatchConfidence.unknown),
    );
    query.orderBy([OrderingTerm.desc(_db.userBooks.addedAt)]);

    final rows = await query.get();
    return _mapRows(rows);
  }

  /// Records a book loan atomically (Faz 11 — Ödünç Ver).
  ///
  /// Closes any stale active loan for the same book inside the same transaction
  /// so rapid double-taps can never create duplicate active loans or duplicate
  /// library rows.
  Future<String> loanBook({
    required String userBookId,
    required String borrowerName,
    String? borrowerContact,
    DateTime? dueDate,
    String? notes,
  }) async {
    final loanId = _nextLocalId('loan');
    final now = DateTime.now();

    await _db.transaction(() async {
      final activeLoans = await (_db.select(_db.bookLoans)
            ..where(
              (l) => l.userBookId.equals(userBookId) & l.returnedAt.isNull(),
            ))
          .get();
      for (final existing in activeLoans) {
        await (_db.update(_db.bookLoans)..where((l) => l.id.equals(existing.id)))
            .write(
          BookLoansCompanion(
            returnedAt: Value(now),
            pendingSync: const Value(true),
          ),
        );
        await _db.syncQueueDao.enqueue(
          entity: SyncEntity.loan,
          rowId: existing.id,
          operation: SyncOperation.upsert,
        );
      }

      await _db.into(_db.bookLoans).insert(
            BookLoansCompanion(
              id: Value(loanId),
              userBookId: Value(userBookId),
              borrowerName: Value(borrowerName.trim()),
              borrowerContact: Value(borrowerContact),
              loanedAt: Value(now),
              dueDate: Value(dueDate),
              notes: Value(notes),
              pendingSync: const Value(true),
            ),
          );

      await _db.syncQueueDao.enqueue(
        entity: SyncEntity.loan,
        rowId: loanId,
        operation: SyncOperation.upsert,
      );
    });

    return loanId;
  }

  /// Marks an active loan as returned atomically (Faz 11 — İade Al).
  Future<void> returnBook(String loanId) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      await (_db.update(_db.bookLoans)..where((l) => l.id.equals(loanId))).write(
        BookLoansCompanion(
          returnedAt: Value(now),
          pendingSync: const Value(true),
        ),
      );

      await _db.syncQueueDao.enqueue(
        entity: SyncEntity.loan,
        rowId: loanId,
        operation: SyncOperation.upsert,
      );
    });
  }

  /// Watches all active loans or full history.
  Stream<List<BookLoan>> watchLoans({bool activeOnly = true}) {
    final query = _db.select(_db.bookLoans);
    if (activeOnly) {
      query.where((l) => l.returnedAt.isNull());
    }
    query.orderBy([(l) => OrderingTerm.desc(l.loanedAt)]);
    return query.watch();
  }

  /// Completely wipes local library data (userBooks, shelves, scans, syncQueue,
  /// bookLoans) and deletes associated on-device capture files.
  Future<void> clearAllData() async {
    final filesToDelete = <String>{};
    await _db.transaction(() async {
      final books = await _db.select(_db.userBooks).get();
      for (final b in books) {
        if (b.capturePath != null && b.capturePath!.isNotEmpty) {
          filesToDelete.add(b.capturePath!);
        }
      }
      final scans = await _db.select(_db.scans).get();
      for (final s in scans) {
        if (s.capturePath != null && s.capturePath!.isNotEmpty) {
          filesToDelete.add(s.capturePath!);
        }
      }
      await _db.delete(_db.bookLoans).go();
      await _db.delete(_db.userBooks).go();
      await _db.delete(_db.shelves).go();
      await _db.delete(_db.scans).go();
      await _db.delete(_db.syncQueueEntries).go();
    });

    for (final path in filesToDelete) {
      await _deleteLocalFileQuietly(path);
    }
  }

  static Future<void> _deleteLocalFileQuietly(String path) async {
    try {
      final file = File(path);
      if (file.existsSync()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort cleanup; never fail a committed DB mutation over file I/O.
    }
  }
}

/// The reader's library, or the sample library while the first-run tour is on
/// screen. The switch lives here so no screen has to know about the tour.
final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  if (!ref.watch(onboardingCompletedProvider)) {
    return ref.watch(demoLibraryProvider);
  }
  return LibraryRepository(ref.watch(appDatabaseProvider));
});

typedef LibraryFilterParams = ({
  String? shelfId,
  ReadingStatus? statusFilter,
  bool? onLoanFilter,
  BookSortOption? sortOption,
  String? search,
});

final libraryBooksProvider = StreamProvider.autoDispose.family<List<LibraryBook>, LibraryFilterParams>(
  (ref, params) {
    final repo = ref.watch(libraryRepositoryProvider);
    return repo.watchLibraryBooks(
      shelfId: params.shelfId,
      statusFilter: params.statusFilter,
      onLoanFilter: params.onLoanFilter,
      sortOption: params.sortOption ?? BookSortOption.addedAtDesc,
      searchQuery: params.search,
    );
  },
);

final libraryBookProvider =
    StreamProvider.autoDispose.family<LibraryBook?, String>(
  (ref, id) => ref.watch(libraryRepositoryProvider).watchBook(id),
);

final libraryShelvesProvider = StreamProvider.autoDispose<List<LibraryShelf>>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.watchShelves();
});

final pendingReviewCountProvider = StreamProvider.autoDispose<int>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.watchPendingReviewCount();
});

/// The shelf the reader is standing in front of; null shows every book.
final selectedShelfProvider = StateProvider<String?>((ref) => null);
