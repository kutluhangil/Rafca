import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

/// Build-time Supabase configuration injected via `--dart-define`.
///
/// When absent, Rafça runs 100% local-first with zero network calls to Supabase
/// and reports cloud sync honestly as unconfigured in Settings.
@immutable
class SupabaseConfig {
  const SupabaseConfig({
    required this.url,
    required this.anonKey,
  });

  static const fromEnvironment = SupabaseConfig(
    url: String.fromEnvironment('SUPABASE_URL', defaultValue: ''),
    anonKey: String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: ''),
  );

  final String url;
  final String anonKey;

  bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}

/// Outcome of a single [CloudSyncService.syncPending] pass.
@immutable
class SyncReport {
  const SyncReport({
    required this.synced,
    required this.failed,
    this.skippedReason,
    this.lastError,
  });

  final int synced;
  final int failed;
  final String? skippedReason;
  final String? lastError;

  bool get hasErrors => failed > 0 || lastError != null;
}

/// Abstraction over the remote Supabase backend so [CloudSyncService] can be
/// unit-tested cleanly without a live network or platform channels.
abstract interface class RemoteSyncGateway {
  bool get isConfigured;

  /// Ensures an authenticated (anonymous or signed-in) session exists and
  /// returns its `auth.uid()`.
  Future<String> ensureAuthenticatedUserId();

  Future<void> upsertRow(String table, Map<String, dynamic> row);

  Future<void> deleteRow(String table, String id, String userId);
}

/// No-op gateway used when `SUPABASE_URL` / `SUPABASE_ANON_KEY` are not set.
class UnconfiguredRemoteSyncGateway implements RemoteSyncGateway {
  const UnconfiguredRemoteSyncGateway();

  @override
  bool get isConfigured => false;

  @override
  Future<String> ensureAuthenticatedUserId() {
    throw StateError('Supabase is not configured in this build.');
  }

  @override
  Future<void> upsertRow(String table, Map<String, dynamic> row) {
    throw StateError('Supabase is not configured in this build.');
  }

  @override
  Future<void> deleteRow(String table, String id, String userId) {
    throw StateError('Supabase is not configured in this build.');
  }
}

/// Production [RemoteSyncGateway] backed by `supabase_flutter`.
class SupabaseRemoteSyncGateway implements RemoteSyncGateway {
  SupabaseRemoteSyncGateway([this._client]);

  final SupabaseClient? _client;

  SupabaseClient get _resolvedClient => _client ?? Supabase.instance.client;

  @override
  bool get isConfigured => true;

  @override
  Future<String> ensureAuthenticatedUserId() async {
    final existing = _resolvedClient.auth.currentUser;
    if (existing != null) return existing.id;

    throw StateError('Sign in before syncing.');
  }

  @override
  Future<void> upsertRow(String table, Map<String, dynamic> row) async {
    await _resolvedClient.from(table).upsert(row, onConflict: 'id');
  }

  @override
  Future<void> deleteRow(String table, String id, String userId) async {
    await _resolvedClient
        .from(table)
        .delete()
        .eq('id', id)
        .eq('user_id', userId);
  }
}

/// Drains [SyncQueueDao] into Supabase (SPINE_BLUEPRINT.md 6.2).
///
/// Privacy invariant: `capture_path` (raw shelf photos and spine crops) is
/// NEVER serialized or transmitted — only bibliographic metadata, shelf
/// structure, scan counts, and loan records leave the device.
class CloudSyncService {
  CloudSyncService({
    required this.db,
    required this.gateway,
  });

  final AppDatabase db;
  final RemoteSyncGateway gateway;

  bool get isConfigured => gateway.isConfigured;

  Future<SyncReport>? _running;

  Future<SyncReport> syncPending() =>
      _running ??= _drain().whenComplete(() => _running = null);

  Future<SyncReport> _drain() async {
    if (!gateway.isConfigured) {
      return const SyncReport(
        synced: 0,
        failed: 0,
        skippedReason: 'not_configured',
      );
    }

    final entries = (await db.syncQueueDao.pending()).toList();
    if (entries.isEmpty) {
      return const SyncReport(synced: 0, failed: 0);
    }

    final String userId;
    try {
      userId = await gateway.ensureAuthenticatedUserId();
    } catch (error) {
      return SyncReport(
        synced: 0,
        failed: entries.length,
        lastError: error.toString(),
      );
    }

    var synced = 0;
    var failed = 0;
    String? lastError;

    // Upserts run parent->child (shelf -> userBook -> scan -> loan) so foreign
    // keys always exist remotely; deletes run afterwards in reverse child->parent
    // order (loan -> scan -> userBook -> shelf) so FK constraints never reject a
    // delete and unlinked children update before their parent is removed.
    entries.sort((a, b) {
      final opA = a.operation == SyncOperation.delete ? 1 : 0;
      final opB = b.operation == SyncOperation.delete ? 1 : 0;
      if (opA != opB) return opA.compareTo(opB);
      final entityOrder = opA == 0
          ? a.entity.index.compareTo(b.entity.index)
          : b.entity.index.compareTo(a.entity.index);
      return entityOrder == 0 ? a.id.compareTo(b.id) : entityOrder;
    });
    for (final entry in entries) {
      try {
        await _syncEntry(entry, userId);
        await db.syncQueueDao.markSynced(entry.id);
        synced++;
      } catch (error) {
        final message = error.toString();
        await db.syncQueueDao.markFailed(entry.id, message);
        failed++;
        lastError = message;
      }
    }

    return SyncReport(
      synced: synced,
      failed: failed,
      lastError: lastError,
    );
  }

  Future<void> _syncEntry(SyncQueueEntry entry, String userId) async {
    final table = _tableName(entry.entity);
    final remoteId = toDeterministicUuid(entry.rowId);

    if (entry.operation == SyncOperation.delete) {
      await gateway.deleteRow(table, remoteId, userId);
      return;
    }

    final payload = await _buildUpsertPayload(entry, userId, remoteId);
    if (payload == null) {
      // Row was deleted locally before the queue drained.
      return;
    }
    await gateway.upsertRow(table, payload);
  }

  Future<Map<String, dynamic>?> _buildUpsertPayload(
    SyncQueueEntry entry,
    String userId,
    String remoteId,
  ) async {
    switch (entry.entity) {
      case SyncEntity.shelf:
        final row = await (db.select(db.shelves)
              ..where((t) => t.id.equals(entry.rowId)))
            .getSingleOrNull();
        if (row == null) return null;
        return {
          'id': remoteId,
          'user_id': userId,
          'name': row.name,
          'sort_order': row.sortOrder,
          'created_at': row.createdAt.toUtc().toIso8601String(),
        };

      case SyncEntity.userBook:
        final row = await (db.select(db.userBooks)
              ..where((t) => t.id.equals(entry.rowId)))
            .getSingleOrNull();
        if (row == null) return null;

        CatalogBook? catalog;
        if (row.bookId != null) {
          catalog = await (db.select(db.catalogBooks)
                ..where((t) => t.id.equals(row.bookId!)))
              .getSingleOrNull();
        }

        // Preserve bibliographic identity cleanly across independent Postgres
        // catalog instances by always carrying effective title/author fields
        // and omitting foreign `book_id` when syncing to an external Supabase.
        final effectiveTitle =
            (row.manualTitle != null && row.manualTitle!.trim().isNotEmpty)
                ? row.manualTitle!.trim()
                : (catalog?.title ?? 'Untitled');
        final effectiveAuthor =
            (row.manualAuthor != null && row.manualAuthor!.trim().isNotEmpty)
                ? row.manualAuthor!.trim()
                : (catalog != null && catalog.authors.isNotEmpty
                    ? catalog.authors.join(', ')
                    : null);

        return {
          'id': remoteId,
          'user_id': userId,
          'book_id': null,
          'manual_title': effectiveTitle,
          'manual_author': effectiveAuthor,
          'shelf_id':
              row.shelfId == null ? null : toDeterministicUuid(row.shelfId!),
          'status': row.status.name,
          'confidence': row.confidence.name,
          'spine_color': row.spineColor,
          'shelf_position': row.shelfPosition,
          'added_at': row.addedAt.toUtc().toIso8601String(),
        };

      case SyncEntity.scan:
        final row = await (db.select(db.scans)
              ..where((t) => t.id.equals(entry.rowId)))
            .getSingleOrNull();
        if (row == null) return null;
        return {
          'id': remoteId,
          'user_id': userId,
          'detected_count': row.detectedCount,
          'matched_count': row.matchedCount,
          'created_at': row.createdAt.toUtc().toIso8601String(),
        };

      case SyncEntity.loan:
        final row = await (db.select(db.bookLoans)
              ..where((t) => t.id.equals(entry.rowId)))
            .getSingleOrNull();
        if (row == null) return null;
        return {
          'id': remoteId,
          'user_id': userId,
          'user_book_id': toDeterministicUuid(row.userBookId),
          'borrower_name': row.borrowerName,
          'borrower_contact': row.borrowerContact,
          'loaned_at': row.loanedAt.toUtc().toIso8601String(),
          'due_date': row.dueDate?.toUtc().toIso8601String(),
          'returned_at': row.returnedAt?.toUtc().toIso8601String(),
          'notes': row.notes,
        };
    }
  }

  static String _tableName(SyncEntity entity) => switch (entity) {
        SyncEntity.shelf => 'shelves',
        SyncEntity.userBook => 'user_books',
        SyncEntity.scan => 'scans',
        SyncEntity.loan => 'book_loans',
      };
}

final _uuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

// Fixed RFC 4122 URL-derived namespace bytes for Rafça local IDs.
const _rafcaNamespaceBytes = <int>[
  0x6b, 0xa7, 0xb8, 0x11, 0x9d, 0xad, 0x11, 0xd1,
  0x80, 0xb4, 0x00, 0xc0, 0x4f, 0xd4, 0x30, 0xc8,
];

/// Converts any local SQLite primary key into a valid PostgreSQL `uuid`.
///
/// Already-valid UUIDs pass through normalized to lowercase; arbitrary local
/// IDs (e.g. `book_1730...`, `shelf_1`) map deterministically via RFC 4122
/// UUIDv5 (SHA-1) so foreign keys remain consistent across syncs.
String toDeterministicUuid(String rawId) {
  if (_uuidPattern.hasMatch(rawId)) {
    return rawId.toLowerCase();
  }
  final nameBytes = utf8.encode('rafca:v1:$rawId');
  final input = Uint8List(_rafcaNamespaceBytes.length + nameBytes.length)
    ..setRange(0, _rafcaNamespaceBytes.length, _rafcaNamespaceBytes)
    ..setRange(_rafcaNamespaceBytes.length, _rafcaNamespaceBytes.length + nameBytes.length, nameBytes);

  final hash = _sha1(input);
  final bytes = Uint8List.fromList(hash.sublist(0, 16));
  bytes[6] = (bytes[6] & 0x0f) | 0x50; // version 5
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // RFC 4122 variant

  String hex(int b) => b.toRadixString(16).padLeft(2, '0');
  final buf = StringBuffer();
  for (var i = 0; i < 16; i++) {
    if (i == 4 || i == 6 || i == 8 || i == 10) buf.write('-');
    buf.write(hex(bytes[i]));
  }
  return buf.toString();
}

/// Minimal pure-Dart SHA-1 (RFC 3174) for deterministic UUIDv5 generation.
Uint8List _sha1(Uint8List data) {
  var h0 = 0x67452301;
  var h1 = 0xEFCDAB89;
  var h2 = 0x98BADCFE;
  var h3 = 0x10325476;
  var h4 = 0xC3D2E1F0;

  final bitLen = data.length * 8;
  final padLen = ((56 - (data.length + 1) % 64) + 64) % 64;
  final padded = Uint8List(data.length + 1 + padLen + 8)
    ..setRange(0, data.length, data);
  padded[data.length] = 0x80;
  final bd = ByteData.view(padded.buffer);
  bd.setUint32(padded.length - 8, (bitLen ~/ 0x100000000) & 0xffffffff);
  bd.setUint32(padded.length - 4, bitLen & 0xffffffff);

  final w = Uint32List(80);
  int rotl(int x, int n) => ((x << n) | (x >>> (32 - n))) & 0xffffffff;

  for (var offset = 0; offset < padded.length; offset += 64) {
    for (var i = 0; i < 16; i++) {
      w[i] = bd.getUint32(offset + i * 4);
    }
    for (var i = 16; i < 80; i++) {
      w[i] = rotl(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1);
    }

    var a = h0;
    var b = h1;
    var c = h2;
    var d = h3;
    var e = h4;

    for (var i = 0; i < 80; i++) {
      int f;
      int k;
      if (i < 20) {
        f = (b & c) | ((~b & 0xffffffff) & d);
        k = 0x5A827999;
      } else if (i < 40) {
        f = b ^ c ^ d;
        k = 0x6ED9EBA1;
      } else if (i < 60) {
        f = (b & c) | (b & d) | (c & d);
        k = 0x8F1BBCDC;
      } else {
        f = b ^ c ^ d;
        k = 0xCA62C1D6;
      }
      final temp = (rotl(a, 5) + f + e + k + w[i]) & 0xffffffff;
      e = d;
      d = c;
      c = rotl(b, 30);
      b = a;
      a = temp;
    }

    h0 = (h0 + a) & 0xffffffff;
    h1 = (h1 + b) & 0xffffffff;
    h2 = (h2 + c) & 0xffffffff;
    h3 = (h3 + d) & 0xffffffff;
    h4 = (h4 + e) & 0xffffffff;
  }

  final out = Uint8List(20);
  final outBd = ByteData.view(out.buffer);
  outBd
    ..setUint32(0, h0)
    ..setUint32(4, h1)
    ..setUint32(8, h2)
    ..setUint32(12, h3)
    ..setUint32(16, h4);
  return out;
}

/// Whether `Supabase.initialize` succeeded at startup.
final supabaseInitializedProvider = Provider<bool>((ref) => false);

/// Provides the remote sync gateway based on build-time Supabase config.
final remoteSyncGatewayProvider = Provider<RemoteSyncGateway>((ref) {
  final initialized = ref.watch(supabaseInitializedProvider);
  if (!initialized || !SupabaseConfig.fromEnvironment.isConfigured) {
    return const UnconfiguredRemoteSyncGateway();
  }
  return SupabaseRemoteSyncGateway();
});

/// Provides the app-wide [CloudSyncService].
final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final gateway = ref.watch(remoteSyncGatewayProvider);
  return CloudSyncService(db: db, gateway: gateway);
});

/// Reactively watches how many local mutations await cloud synchronization.
final pendingSyncCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.syncQueueEntries).watch().map((rows) => rows.length);
});
