import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../features/review/models/review_models.dart';
import '../database/tables.dart';

/// Default production endpoint hosted on macmini-server behind Cloudflare Tunnel.
/// Override at build time with `--dart-define=MATCH_API_URL=https://...`.
const defaultMatchApiBaseUrl = String.fromEnvironment(
  'MATCH_API_URL',
  defaultValue: 'https://rafca-match.kutluhangil.dev',
);

/// Maps Flutter locale language code to Open Library ISO 639-2 code used by `matchd`.
String languageHintForLocale(Locale? locale) {
  return switch (locale?.languageCode) {
    'en' => 'eng',
    'tr' => 'tur',
    _ => 'tur',
  };
}

/// One spine candidate payload sent to `POST /v1/match`.
/// Contains ONLY OCR text — images never leave the device in `/v1/match`.
@immutable
class MatchSpineInput {
  const MatchSpineInput({
    required this.id,
    required this.forward,
    this.reverse = '',
    this.languageHint = 'tur',
  });

  final String id;
  final String forward;
  final String reverse;
  final String languageHint;

  /// Matches `matchd`'s `maxSpineTextRunes = 512` ceiling so dense back-cover
  /// OCR blocks never cause a whole shelf batch to fail with HTTP 400.
  static const int maxSpineTextRunes = 512;

  static String _clampText(String value) {
    final runes = value.runes;
    if (runes.length <= maxSpineTextRunes) return value;
    return String.fromCharCodes(runes.take(maxSpineTextRunes));
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'forward': _clampText(forward),
        'reverse': _clampText(reverse),
        if (languageHint.isNotEmpty) 'language_hint': languageHint,
      };
}

/// One ranked catalog hit returned by `matchd`.
@immutable
class MatchBookHit {
  const MatchBookHit({
    required this.id,
    required this.title,
    required this.authors,
    required this.score,
    this.olKey,
    this.isbn13,
    this.subtitle,
    this.publisher,
    this.publishYear,
    this.language,
    this.coverUrl,
  });

  factory MatchBookHit.fromJson(Map<String, dynamic> json) {
    final book = json['book'] as Map<String, dynamic>? ?? const {};
    final rawAuthors = book['authors'] as List<dynamic>? ?? const [];
    final year = book['publish_year'] as int?;
    return MatchBookHit(
      id: (book['id'] as num?)?.toInt() ?? 0,
      olKey: _nonEmpty(book['ol_key'] as String?),
      isbn13: _nonEmpty(book['isbn13'] as String?),
      title: (book['title'] as String? ?? '').trim(),
      subtitle: _nonEmpty(book['subtitle'] as String?),
      authors: rawAuthors.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList(),
      publisher: _nonEmpty(book['publisher'] as String?),
      publishYear: (year != null && year > 0) ? year : null,
      language: _nonEmpty(book['language'] as String?),
      coverUrl: _nonEmpty(book['cover_url'] as String?),
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
    );
  }

  final int id;
  final String? olKey;
  final String? isbn13;
  final String title;
  final String? subtitle;
  final List<String> authors;
  final String? publisher;
  final int? publishYear;
  final String? language;
  final String? coverUrl;
  final double score;

  ReviewCandidateBook toReviewCandidateBook({String unknownAuthor = ''}) {
    return ReviewCandidateBook(
      id: id,
      title: title,
      author: authors.isNotEmpty ? authors.first : unknownAuthor,
      publisher: publisher,
      publishYear: publishYear,
      coverUrl: coverUrl,
      score: score.clamp(0.0, 1.0),
    );
  }

  static String? _nonEmpty(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

/// Server resolution result for one spine.
@immutable
class MatchSpineResponse {
  const MatchSpineResponse({
    required this.id,
    required this.query,
    required this.confidence,
    required this.source,
    required this.hits,
  });

  factory MatchSpineResponse.fromJson(Map<String, dynamic> json) {
    final rawHits = json['hits'] as List<dynamic>? ?? const [];
    final band = switch ((json['confidence'] as String? ?? '').toLowerCase()) {
      'matched' => MatchConfidence.matched,
      'review' => MatchConfidence.review,
      _ => MatchConfidence.unknown,
    };
    return MatchSpineResponse(
      id: json['id'] as String? ?? '',
      query: json['query'] as String? ?? '',
      confidence: band,
      source: json['source'] as String? ?? 'none',
      hits: rawHits
          .whereType<Map<String, dynamic>>()
          .map(MatchBookHit.fromJson)
          .where((h) => h.title.isNotEmpty)
          .toList(),
    );
  }

  final String id;
  final String query;
  final MatchConfidence confidence;
  final String source;
  final List<MatchBookHit> hits;
}

/// Transcription returned by `POST /v1/enhance` (Claude VLM single-crop fallback).
@immutable
class EnhanceReading {
  const EnhanceReading({
    required this.title,
    required this.author,
  });

  factory EnhanceReading.fromJson(Map<String, dynamic> json) {
    return EnhanceReading(
      title: (json['title'] as String? ?? '').trim(),
      author: (json['author'] as String? ?? '').trim(),
    );
  }

  final String title;
  final String author;

  bool get isEmpty => title.isEmpty && author.isEmpty;
  String get combinedQuery => [title, author].where((s) => s.isNotEmpty).join(' ');
}

/// HTTP or API error returned by `matchd`.
class MatchApiException implements Exception {
  const MatchApiException({
    required this.statusCode,
    required this.message,
  });

  final int statusCode;
  final String message;

  bool get isEnhanceUnavailable => statusCode == 503;

  @override
  String toString() => 'MatchApiException($statusCode): $message';
}

/// HTTP client for the Rafça Go `matchd` service (`SPINE_BLUEPRINT.md` §7.4 & §8.1).
class MatchApiClient {
  MatchApiClient({
    String? baseUrl,
    http.Client? httpClient,
  })  : baseUrl = (baseUrl ?? defaultMatchApiBaseUrl).replaceAll(RegExp(r'/+$'), ''),
        _client = httpClient ?? http.Client(),
        _ownsClient = httpClient == null;

  final String baseUrl;
  final http.Client _client;
  final bool _ownsClient;

  /// Stay comfortably below `matchd`'s `maxSpinesPerBatch = 100` and 1 MiB body
  /// limit so wide bookcases never fail with HTTP 400 / 413.
  static const int maxBatchSize = 50;

  /// Sends OCR spine texts to `POST /v1/match`, chunking oversized shelves into
  /// server-safe batches automatically.
  Future<List<MatchSpineResponse>> matchSpines(
    List<MatchSpineInput> spines, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    if (spines.isEmpty) return const [];

    final allResponses = <MatchSpineResponse>[];
    for (var start = 0; start < spines.length; start += maxBatchSize) {
      final end = (start + maxBatchSize < spines.length)
          ? start + maxBatchSize
          : spines.length;
      final chunk = spines.sublist(start, end);
      allResponses.addAll(await _matchBatch(chunk, timeout: timeout));
    }
    return allResponses;
  }

  Future<List<MatchSpineResponse>> _matchBatch(
    List<MatchSpineInput> spines, {
    required Duration timeout,
  }) async {
    final uri = Uri.parse('$baseUrl/v1/match');
    final response = await _client
        .post(
          uri,
          headers: const {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode({
            'spines': spines.map((s) => s.toJson()).toList(),
          }),
        )
        .timeout(timeout);

    final body = utf8.decode(response.bodyBytes);
    if (response.statusCode != 200) {
      throw MatchApiException(
        statusCode: response.statusCode,
        message: _extractError(body),
      );
    }

    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final rawResults = decoded['results'] as List<dynamic>? ?? const [];
    return rawResults
        .whereType<Map<String, dynamic>>()
        .map(MatchSpineResponse.fromJson)
        .toList();
  }

  /// Releases the underlying HTTP connection pool when owned by this client.
  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }

  /// Sends a single user-approved spine crop to `POST /v1/enhance` for VLM transcription.
  Future<EnhanceReading> enhanceSpine({
    required Uint8List imageBytes,
    String mediaType = 'image/png',
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final uri = Uri.parse('$baseUrl/v1/enhance');
    final response = await _client
        .post(
          uri,
          headers: const {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode({
            'image': base64Encode(imageBytes),
            'media_type': mediaType,
          }),
        )
        .timeout(timeout);

    final body = utf8.decode(response.bodyBytes);
    if (response.statusCode != 200) {
      throw MatchApiException(
        statusCode: response.statusCode,
        message: _extractError(body),
      );
    }

    final decoded = jsonDecode(body) as Map<String, dynamic>;
    return EnhanceReading.fromJson(decoded);
  }

  /// Searches the remote catalog via `POST /v1/match` for manual search queries.
  Future<List<ReviewCandidateBook>> searchCatalog(
    String query, {
    String languageHint = 'tur',
    String unknownAuthor = '',
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final results = await matchSpines(
      [
        MatchSpineInput(
          id: 'search',
          forward: trimmed,
          reverse: '',
          languageHint: languageHint,
        ),
      ],
      timeout: timeout,
    );

    if (results.isEmpty) return const [];
    return results.first.hits
        .map((hit) => hit.toReviewCandidateBook(unknownAuthor: unknownAuthor))
        .toList();
  }

  static String _extractError(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic> && decoded['error'] is String) {
        return decoded['error'] as String;
      }
    } catch (_) {}
    return body.isNotEmpty ? body : 'HTTP error';
  }
}

final matchApiClientProvider = Provider<MatchApiClient>((ref) {
  final client = MatchApiClient();
  ref.onDispose(client.close);
  return client;
});
