import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rafca/core/api/match_api_client.dart';
import 'package:rafca/core/database/tables.dart';

void main() {
  group('MatchApiClient', () {
    test('matchSpines sends batch payload and parses confidence bands and hits', () async {
      late Map<String, dynamic> capturedBody;
      final client = MatchApiClient(
        baseUrl: 'https://rafca-match.kutluhangil.dev/',
        httpClient: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.toString(), 'https://rafca-match.kutluhangil.dev/v1/match');
          capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'results': [
                {
                  'id': 'c1',
                  'query': 'tutunamayanlar oguz atay',
                  'confidence': 'matched',
                  'source': 'index',
                  'hits': [
                    {
                      'book': {
                        'id': 42,
                        'ol_key': '/books/OL1M',
                        'isbn13': '9789754700114',
                        'title': 'Tutunamayanlar',
                        'authors': ['Oğuz Atay'],
                        'publisher': 'İletişim Yayınları',
                        'publish_year': 1972,
                        'language': 'tur',
                        'cover_url': 'https://covers.openlibrary.org/b/id/1-M.jpg',
                      },
                      'score': 0.94,
                      'trigram': 0.91,
                      'text_rank': 1.0,
                    },
                  ],
                },
                {
                  'id': 'c2',
                  'query': 'dune',
                  'confidence': 'review',
                  'source': 'index',
                  'hits': [
                    {
                      'book': {
                        'id': 77,
                        'title': 'Dune',
                        'authors': ['Frank Herbert'],
                      },
                      'score': 0.78,
                    },
                  ],
                },
              ],
            }),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final results = await client.matchSpines(const [
        MatchSpineInput(
          id: 'c1',
          forward: 'TUTUNAMAYANLAR OĞUZ ATAY',
          reverse: 'ATAY OĞUZ TUTUNAMAYANLAR',
          languageHint: 'tur',
        ),
      ]);

      expect((capturedBody['spines'] as List<dynamic>).length, 1);
      expect(results.length, 2);
      expect(results[0].confidence, MatchConfidence.matched);
      expect(results[0].hits.first.title, 'Tutunamayanlar');
      expect(results[0].hits.first.authors, ['Oğuz Atay']);
      expect(results[0].hits.first.publishYear, 1972);
      expect(results[1].confidence, MatchConfidence.review);
    });

    test('enhanceSpine encodes base64 image and parses VLM reading', () async {
      late Map<String, dynamic> capturedBody;
      final sampleBytes = Uint8List.fromList([137, 80, 78, 71]);

      final client = MatchApiClient(
        baseUrl: 'https://rafca-match.kutluhangil.dev',
        httpClient: MockClient((request) async {
          expect(request.url.path, '/v1/enhance');
          capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'title': 'Saatleri Ayarlama Enstitüsü',
              'author': 'Ahmet Hamdi Tanpınar',
            }),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final reading = await client.enhanceSpine(
        imageBytes: sampleBytes,
        mediaType: 'image/png',
      );

      expect(capturedBody['image'], base64Encode(sampleBytes));
      expect(capturedBody['media_type'], 'image/png');
      expect(reading.title, 'Saatleri Ayarlama Enstitüsü');
      expect(reading.author, 'Ahmet Hamdi Tanpınar');
      expect(reading.combinedQuery, 'Saatleri Ayarlama Enstitüsü Ahmet Hamdi Tanpınar');
    });

    test('enhanceSpine throws MatchApiException with isEnhanceUnavailable on 503', () async {
      final client = MatchApiClient(
        baseUrl: 'https://rafca-match.kutluhangil.dev',
        httpClient: MockClient((request) async {
          return http.Response(
            jsonEncode({'error': 'enhance is not configured on this deployment'}),
            503,
          );
        }),
      );

      expect(
        () => client.enhanceSpine(imageBytes: Uint8List.fromList([1, 2, 3])),
        throwsA(
          isA<MatchApiException>()
              .having((e) => e.statusCode, 'statusCode', 503)
              .having((e) => e.isEnhanceUnavailable, 'isEnhanceUnavailable', isTrue),
        ),
      );
    });

    test('searchCatalog maps hits into ReviewCandidateBook list', () async {
      final client = MatchApiClient(
        baseUrl: 'https://rafca-match.kutluhangil.dev',
        httpClient: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'results': [
                {
                  'id': 'search',
                  'query': 'puslu kitalar',
                  'confidence': 'matched',
                  'source': 'index',
                  'hits': [
                    {
                      'book': {
                        'id': 901,
                        'title': 'Puslu Kıtalar Atlası',
                        'authors': ['İhsan Oktay Anar'],
                        'publisher': 'İletişim',
                        'publish_year': 1995,
                      },
                      'score': 0.91,
                    },
                  ],
                },
              ],
            }),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final candidates = await client.searchCatalog('Puslu Kıtalar');
      expect(candidates.length, 1);
      expect(candidates.first.id, 901);
      expect(candidates.first.title, 'Puslu Kıtalar Atlası');
      expect(candidates.first.author, 'İhsan Oktay Anar');
    });

    test('languageHintForLocale maps tr/en/null to ISO 639-2 codes', () {
      expect(languageHintForLocale(const Locale('tr')), 'tur');
      expect(languageHintForLocale(const Locale('en')), 'eng');
      expect(languageHintForLocale(null), 'tur');
    });
  });
}
