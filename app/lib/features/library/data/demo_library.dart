import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../../l10n/app_localizations.dart';
import '../../review/models/review_models.dart';
import '../models/library_models.dart';
import 'library_repository.dart';

const _livingRoom = 'demo_living';
const _study = 'demo_study';

/// The fictional shelf shown by the first-run tour.
///
/// Titles, authors and artwork are invented for Rafça. The covers were
/// painted without lettering, so titles are typeset by the app and follow the
/// reader's language.
List<LibraryBook> demoBooks(AppLocalizations l10n) {
  final books = [
    ('raven', l10n.demoBookRaven, 'E. M. Harrow', '#1F4A55', 2004),
    ('sand', l10n.demoBookSand, 'Idris Vane', '#B8683A', 1987),
    ('ash', l10n.demoBookAsh, 'T. Oakfield', '#3C3A3F', 1961),
    ('eye_light', l10n.demoBookEye, 'Martin Grell', '#B3322B', 1952),
    ('fog', l10n.demoBookFog, 'Ada Whitlock', '#6B6A2F', 1911),
    ('planet_light', l10n.demoBookPlanet, 'Luc Fontenay', '#E7A08C', 1949),
    ('whale', l10n.demoBookWhale, 'Josiah Crane', '#17375E', 1873),
    ('stairs', l10n.demoBookStairs, 'Lev Morozin', '#C79A2B', 1889),
    ('coat_light', l10n.demoBookCoat, 'Selma Karaca', '#1E6B4A', 1946),
    ('clocks', l10n.demoBookClocks, 'Nedim Arslanlı', '#7A2A35', 1958),
  ];
  final now = DateTime.now();
  return [
    for (final (i, (id, title, author, color, year)) in books.indexed)
      LibraryBook(
        id: 'demo_$id',
        title: title,
        author: author,
        publishYear: year,
        coverUrl: '${LibraryBook.assetCoverScheme}assets/demo/$id.webp',
        spineColor: color,
        status: switch (i) {
          1 => ReadingStatus.reading,
          0 || 3 || 6 => ReadingStatus.read,
          _ => ReadingStatus.unread,
        },
        shelfId: i < 6 ? _livingRoom : _study,
        shelfName: i < 6 ? l10n.demoShelfLiving : l10n.demoShelfStudy,
        shelfPosition: i < 6 ? i + 1 : i - 5,
        addedAt: now.subtract(Duration(minutes: i)),
      ),
  ];
}

/// In-memory stand-in for the library while the tour runs.
///
/// It shares [LibraryRepository]'s interface so the tour drives the real
/// screens, and it never opens the database: sample books cannot leak into the
/// reader's library, the sync queue or a backup.
class DemoLibraryRepository implements LibraryRepository {
  final _changes = StreamController<void>.broadcast();
  List<LibraryBook> _books = const [];
  List<LibraryShelf> _shelves = const [];
  int _nextId = 0;

  /// Puts the scanned sample books into the library.
  void seed(List<LibraryBook> books) {
    _books = [...books];
    final names = {for (final b in books) b.shelfId!: b.shelfName!};
    _shelves = [
      for (final MapEntry(:key, :value) in names.entries)
        LibraryShelf(id: key, name: value, createdAt: DateTime.now()),
    ];
    _changes.add(null);
  }

  void dispose() => unawaited(_changes.close());

  Stream<T> _watch<T>(T Function() read) => Stream.multi((controller) {
        controller.add(read());
        final changes = _changes.stream.listen((_) => controller.add(read()));
        controller.onCancel = changes.cancel;
      });

  void _update(String id, LibraryBook Function(LibraryBook) change) {
    _books = [for (final b in _books) b.id == id ? change(b) : b];
    _changes.add(null);
  }

  static LibraryBook _copy(
    LibraryBook b, {
    required String? shelfId,
    required String? shelfName,
    required BookLoanInfo? loan,
  }) =>
      LibraryBook(
        id: b.id,
        title: b.title,
        author: b.author,
        publishYear: b.publishYear,
        coverUrl: b.coverUrl,
        status: b.status,
        spineColor: b.spineColor,
        shelfPosition: shelfId == b.shelfId ? b.shelfPosition : null,
        activeLoan: loan,
        shelfId: shelfId,
        shelfName: shelfName,
        addedAt: b.addedAt,
      );

  @override
  Stream<List<LibraryBook>> watchLibraryBooks({
    String? shelfId,
    ReadingStatus? statusFilter,
    MatchConfidence? confidenceFilter,
    bool? onLoanFilter,
    BookSortOption sortOption = BookSortOption.addedAtDesc,
    String? searchQuery,
  }) =>
      _watch(() {
        final query = searchQuery?.trim().toLowerCase() ?? '';
        final result = [
          for (final b in _books)
            if ((shelfId == null || b.shelfId == shelfId) &&
                (statusFilter == null || b.status == statusFilter) &&
                (confidenceFilter == null || b.confidence == confidenceFilter) &&
                (onLoanFilter != true || b.isOnLoan) &&
                ('${b.title} ${b.author}'.toLowerCase().contains(query)))
              b,
        ];
        int byText(String a, String b) =>
            a.toLowerCase().compareTo(b.toLowerCase());
        result.sort(
          (a, b) => switch (sortOption) {
            BookSortOption.titleAsc => byText(a.title, b.title),
            BookSortOption.authorAsc => byText(a.author, b.author),
            BookSortOption.shelfPositionAsc =>
              (a.shelfPosition ?? 0).compareTo(b.shelfPosition ?? 0),
            BookSortOption.addedAtDesc => b.addedAt.compareTo(a.addedAt),
          },
        );
        return result;
      });

  @override
  Stream<LibraryBook?> watchBook(String userBookId) =>
      _watch(() => _books.where((b) => b.id == userBookId).firstOrNull);

  @override
  Stream<List<LibraryShelf>> watchShelves() => _watch(
        () => [
          for (final s in _shelves)
            LibraryShelf(
              id: s.id,
              name: s.name,
              createdAt: s.createdAt,
              bookCount: _books.where((b) => b.shelfId == s.id).length,
              spineColors: [
                for (final b in _books)
                  if (b.shelfId == s.id) b.spineColor!,
              ],
            ),
        ],
      );

  @override
  Stream<int> watchPendingReviewCount() => Stream.value(0);

  @override
  Future<List<LibraryBook>> getAllBooks({String? shelfId}) async => [
        for (final b in _books)
          if (shelfId == null || b.shelfId == shelfId) b,
      ];

  @override
  Future<List<LibraryBook>> getPendingReviewBooks() async => const [];

  @override
  Future<void> updateReadingStatus(String id, ReadingStatus status) async =>
      _update(id, (b) => b.copyWith(status: status));

  @override
  Future<void> updateBookShelf(String id, String? shelfId) async {
    final name = _shelves.where((s) => s.id == shelfId).firstOrNull?.name;
    _update(
      id,
      (b) => _copy(b, shelfId: shelfId, shelfName: name, loan: b.activeLoan),
    );
  }

  @override
  Future<void> updateBookDetails(
    String id, {
    required String title,
    required String author,
  }) async =>
      _update(id, (b) => b.copyWith(title: title, author: author));

  @override
  Future<String> addBook({
    ReviewCandidateBook? candidateBook,
    String? manualTitle,
    String? manualAuthor,
    String? spineColor,
  }) async {
    final id = 'demo_added_${_nextId++}';
    _books = [
      LibraryBook(
        id: id,
        title: candidateBook?.title ?? manualTitle ?? '',
        author: candidateBook?.author ?? manualAuthor ?? '',
        spineColor: spineColor ?? '#31475E',
        addedAt: DateTime.now(),
      ),
      ..._books,
    ];
    _changes.add(null);
    return id;
  }

  @override
  Future<void> deleteBook(String id) async {
    _books = [
      for (final b in _books)
        if (b.id != id) b,
    ];
    _changes.add(null);
  }

  @override
  Future<String> createShelf(String name) async {
    final id = 'demo_shelf_${_nextId++}';
    _shelves = [
      ..._shelves,
      LibraryShelf(id: id, name: name.trim(), createdAt: DateTime.now()),
    ];
    _changes.add(null);
    return id;
  }

  @override
  Future<void> deleteShelf(String shelfId) async {
    _shelves = [
      for (final s in _shelves)
        if (s.id != shelfId) s,
    ];
    _books = [
      for (final b in _books)
        b.shelfId == shelfId
            ? _copy(b, shelfId: null, shelfName: null, loan: b.activeLoan)
            : b,
    ];
    _changes.add(null);
  }

  @override
  Future<String> loanBook({
    required String userBookId,
    required String borrowerName,
    String? borrowerContact,
    DateTime? dueDate,
    String? notes,
  }) async {
    final loan = BookLoanInfo(
      id: 'demo_loan_${_nextId++}',
      borrowerName: borrowerName.trim(),
      borrowerContact: borrowerContact,
      loanedAt: DateTime.now(),
      dueDate: dueDate,
      notes: notes,
    );
    _update(userBookId, (b) => b.copyWith(activeLoan: loan));
    return loan.id;
  }

  @override
  Future<void> returnBook(String loanId) async {
    final book = _books.where((b) => b.activeLoan?.id == loanId).firstOrNull;
    if (book == null) return;
    _update(
      book.id,
      (b) => _copy(b, shelfId: b.shelfId, shelfName: b.shelfName, loan: null),
    );
  }

  @override
  Stream<List<BookLoan>> watchLoans({bool activeOnly = true}) =>
      Stream.value(const []);

  @override
  Future<void> clearAllData() async => seed(const []);
}

final demoLibraryProvider = Provider<DemoLibraryRepository>((ref) {
  final repository = DemoLibraryRepository();
  ref.onDispose(repository.dispose);
  return repository;
});
