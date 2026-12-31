import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../models/review_models.dart';

class ReviewStateNotifier extends StateNotifier<ReviewBatch> {
  ReviewStateNotifier(super.initialState);

  /// Selects an alternative book edition, promoting the item to MATCHED.
  void selectAlternative(String itemId, ReviewCandidateBook book) {
    state = state.copyWith(
      items: [
        for (final item in state.items)
          if (item.id == itemId)
            item.copyWith(
              selectedBook: book,
              clearManual: true,
              confidence: MatchConfidence.matched,
              confidenceScore: 0.95,
            )
          else
            item,
      ],
    );
  }

  /// Sets manual title and author, promoting the item to MATCHED.
  void setManualEntry(String itemId, String title, String author) {
    state = state.copyWith(
      items: [
        for (final item in state.items)
          if (item.id == itemId)
            item.copyWith(
              manualTitle: title.trim(),
              manualAuthor: author.trim(),
              clearSelectedBook: true,
              confidence: MatchConfidence.matched,
              confidenceScore: 1.0,
            )
          else
            item,
      ],
    );
  }

  /// Discards the item from the scan results ("Not a book").
  void discardItem(String itemId) {
    state = state.copyWith(
      items: [
        for (final item in state.items)
          if (item.id == itemId)
            item.copyWith(isDiscarded: true)
          else
            item,
      ],
    );
  }

  /// Applies a fresh server match result (e.g. after `/v1/enhance` VLM transcription).
  void applyMatchResult(
    String itemId, {
    required MatchConfidence confidence,
    required double confidenceScore,
    ReviewCandidateBook? selectedBook,
    List<ReviewCandidateBook> alternatives = const [],
    String? rawText,
    String? manualTitle,
    String? manualAuthor,
  }) {
    state = state.copyWith(
      items: [
        for (final item in state.items)
          if (item.id == itemId)
            ReviewItem(
              id: item.id,
              cropPath: item.cropPath,
              spineColor: item.spineColor,
              rawText: rawText ?? item.rawText,
              confidence: confidence,
              confidenceScore: confidenceScore.clamp(0.0, 1.0),
              selectedBook: selectedBook,
              alternatives: alternatives,
              manualTitle: manualTitle,
              manualAuthor: manualAuthor,
              isDiscarded: false,
            )
          else
            item,
      ],
    );
  }

  /// Persists all active MATCHED books into local Drift SQLite and queues for sync.
  Future<int> saveMatchedToLibrary(AppDatabase db) async {
    if (state.isExistingPendingReview) {
      return _saveExistingPendingReview(db);
    }

    final toSave = state.matchedItems;
    if (toSave.isEmpty) return 0;

    final now = DateTime.now();

    await db.transaction(() async {
      // 1. Record the scan entry
      await db.into(db.scans).insert(
            ScansCompanion(
              id: Value(state.scanId),
              detectedCount: Value(state.items.length),
              matchedCount: Value(toSave.length),
              capturePath: Value(state.sourceImagePath),
              createdAt: Value(now),
              pendingSync: const Value(true),
            ),
          );
      await db.syncQueueDao.enqueue(
        entity: SyncEntity.scan,
        rowId: state.scanId,
        operation: SyncOperation.upsert,
      );

      // 2. Insert catalog entries and user books
      for (var i = 0; i < toSave.length; i++) {
        final item = toSave[i];
        final shelfPosition = i + 1; // 1-based physical order along the shelf (left to right)
        int? catalogBookId;

        if (item.selectedBook != null) {
          final b = item.selectedBook!;
          catalogBookId = b.id;

          // Upsert catalog book mirror
          await db.into(db.catalogBooks).insert(
                CatalogBooksCompanion(
                  id: Value(b.id),
                  title: Value(b.title),
                  authors: Value([b.author]),
                  publisher: Value(b.publisher),
                  publishYear: Value(b.publishYear),
                  coverUrl: Value(b.coverUrl),
                ),
                mode: InsertMode.insertOrReplace,
              );
        }

        final userBookId = '${state.scanId}_${item.id}';
        await db.into(db.userBooks).insert(
              UserBooksCompanion(
                id: Value(userBookId),
                bookId: Value(catalogBookId),
                manualTitle: Value(item.manualTitle),
                manualAuthor: Value(item.manualAuthor),
                status: const Value(ReadingStatus.unread),
                confidence: const Value(MatchConfidence.matched),
                spineColor: Value(item.spineColor),
                capturePath: Value(item.cropPath),
                shelfPosition: Value(shelfPosition),
                addedAt: Value(now),
                pendingSync: const Value(true),
              ),
              mode: InsertMode.insertOrReplace,
            );

        await db.syncQueueDao.enqueue(
          entity: SyncEntity.userBook,
          rowId: userBookId,
          operation: SyncOperation.upsert,
        );
      }
    });

    return toSave.length;
  }

  Future<int> _saveExistingPendingReview(AppDatabase db) async {
    final resolved = state.matchedItems;
    final discarded = state.items.where((i) => i.isDiscarded).toList();
    if (resolved.isEmpty && discarded.isEmpty) return 0;

    final orphanedPaths = <String>[];
    await db.transaction(() async {
      for (final item in resolved) {
        int? catalogBookId;
        if (item.selectedBook != null) {
          final b = item.selectedBook!;
          catalogBookId = b.id;
          await db.into(db.catalogBooks).insert(
                CatalogBooksCompanion(
                  id: Value(b.id),
                  title: Value(b.title),
                  authors: Value([b.author]),
                  publisher: Value(b.publisher),
                  publishYear: Value(b.publishYear),
                  coverUrl: Value(b.coverUrl),
                ),
                mode: InsertMode.insertOrReplace,
              );
        }

        await (db.update(db.userBooks)..where((u) => u.id.equals(item.id)))
            .write(
          UserBooksCompanion(
            bookId: Value(catalogBookId),
            manualTitle: Value(item.manualTitle),
            manualAuthor: Value(item.manualAuthor),
            confidence: const Value(MatchConfidence.matched),
            pendingSync: const Value(true),
          ),
        );
        await db.syncQueueDao.enqueue(
          entity: SyncEntity.userBook,
          rowId: item.id,
          operation: SyncOperation.upsert,
        );
      }

      for (final item in discarded) {
        final loans = await (db.select(db.bookLoans)
              ..where((l) => l.userBookId.equals(item.id)))
            .get();
        if (loans.isNotEmpty) {
          await (db.delete(db.bookLoans)
                ..where((l) => l.userBookId.equals(item.id)))
              .go();
          for (final loan in loans) {
            await db.syncQueueDao.enqueue(
              entity: SyncEntity.loan,
              rowId: loan.id,
              operation: SyncOperation.delete,
            );
          }
        }
        await (db.delete(db.userBooks)..where((u) => u.id.equals(item.id)))
            .go();
        await db.syncQueueDao.enqueue(
          entity: SyncEntity.userBook,
          rowId: item.id,
          operation: SyncOperation.delete,
        );
        if (item.cropPath.isNotEmpty) {
          orphanedPaths.add(item.cropPath);
        }
      }
    });

    for (final path in orphanedPaths) {
      try {
        final file = File(path);
        if (file.existsSync()) {
          await file.delete();
        }
      } catch (_) {}
    }

    return resolved.length;
  }
}

final reviewControllerProvider = StateNotifierProvider.autoDispose
    .family<ReviewStateNotifier, ReviewBatch, ReviewBatch>(
  (ref, initial) => ReviewStateNotifier(initial),
);
