import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../review/models/review_models.dart';
import '../models/library_models.dart';

class LibraryRepository {
  LibraryRepository(this._db);

  final AppDatabase _db;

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

  /// Watch shelves with book count and representative spine colors.
  Stream<List<LibraryShelf>> watchShelves() {
    return _db.select(_db.shelves).watch().asyncMap((shelvesList) async {
      final result = <LibraryShelf>[];

      for (final shelf in shelvesList) {
        final books = await (_db.select(_db.userBooks)
              ..where((u) => u.shelfId.equals(shelf.id)))
            .get();

        final colors = books
            .map((b) => b.spineColor)
            .whereType<String>()
            .take(10)
            .toList();

        result.add(
          LibraryShelf(
            id: shelf.id,
            name: shelf.name,
            sortOrder: shelf.sortOrder,
            createdAt: shelf.createdAt,
            bookCount: books.length,
            spineColors: colors,
          ),
        );
      }

      return result;
    });
  }

  /// Watch a single book by its userBook ID.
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
    ])..where(_db.userBooks.id.equals(userBookId));

    return query.watchSingleOrNull().map((row) {
      if (row == null) return null;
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
    final userBookId = 'book_${DateTime.now().millisecondsSinceEpoch}';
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

  /// Deletes a book from the user's library and enqueues sync delete.
  Future<void> deleteBook(String userBookId) async {
    await _db.transaction(() async {
      await (_db.delete(_db.userBooks)..where((u) => u.id.equals(userBookId))).go();
      await _db.syncQueueDao.enqueue(
        entity: SyncEntity.userBook,
        rowId: userBookId,
        operation: SyncOperation.delete,
      );
    });
  }

  /// Creates a new shelf and enqueues sync.
  Future<String> createShelf(String name) async {
    final id = 'shelf_${DateTime.now().millisecondsSinceEpoch}';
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

  /// Deletes a shelf, unlinks its books, and enqueues sync delete.
  Future<void> deleteShelf(String shelfId) async {
    await _db.transaction(() async {
      // Unlink books from this shelf
      await (_db.update(_db.userBooks)..where((u) => u.shelfId.equals(shelfId))).write(
        const UserBooksCompanion(shelfId: Value(null)),
      );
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

  /// Records a book loan (Faz 11 — Ödünç Ver).
  Future<String> loanBook({
    required String userBookId,
    required String borrowerName,
    String? borrowerContact,
    DateTime? dueDate,
    String? notes,
  }) async {
    final loanId = 'loan_${DateTime.now().millisecondsSinceEpoch}';
    final now = DateTime.now();

    await _db.into(_db.bookLoans).insert(
          BookLoansCompanion(
            id: Value(loanId),
            userBookId: Value(userBookId),
            borrowerName: Value(borrowerName),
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

    return loanId;
  }

  /// Marks an active loan as returned (Faz 11 — İade Al).
  Future<void> returnBook(String loanId) async {
    final now = DateTime.now();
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

  /// Completely wipes local library data (userBooks, shelves, scans, syncQueue, bookLoans).
  Future<void> clearAllData() async {
    await _db.transaction(() async {
      await _db.delete(_db.bookLoans).go();
      await _db.delete(_db.userBooks).go();
      await _db.delete(_db.shelves).go();
      await _db.delete(_db.scans).go();
      await _db.delete(_db.syncQueueEntries).go();
    });
  }
}

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return LibraryRepository(db);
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

final libraryShelvesProvider = StreamProvider.autoDispose<List<LibraryShelf>>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.watchShelves();
});

final pendingReviewCountProvider = StreamProvider.autoDispose<int>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.watchPendingReviewCount();
});
