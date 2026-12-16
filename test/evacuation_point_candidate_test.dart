import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lapor_bencana/map/evacuation_point_candidate.dart';
import 'package:lapor_bencana/repositories/evacuation_point_candidates_repository.dart';
import 'package:lapor_bencana/services/api_client.dart';

void main() {
  group('EvacuationPointCandidate parsing', () {
    test('keeps nullable coordinates and actual capacity null', () {
      final candidate = EvacuationPointCandidate.fromJson(_candidateJson());

      expect(candidate.latitude, isNull);
      expect(candidate.longitude, isNull);
      expect(candidate.actualCapacity, isNull);
      expect(candidate.recommendedCapacity, 123);
    });

    test('parses both TES and TEA types from the API field', () {
      expect(
        EvacuationPointCandidate.fromJson(_candidateJson()).locationType,
        'TES',
      );
      expect(
        EvacuationPointCandidate.fromJson(_candidateJson(locationType: 'TEA'))
            .locationType,
        'TEA',
      );
    });

    test('parses Laravel paginator fields and candidate rows', () {
      final page = EvacuationPointCandidatePage.fromJson({
        'current_page': 2,
        'data': [_candidateJson(), _candidateJson(id: 2, locationType: 'TEA')],
        'last_page': 10,
        'per_page': 20,
        'total': 196,
      });

      expect(page.currentPage, 2);
      expect(page.lastPage, 10);
      expect(page.perPage, 20);
      expect(page.total, 196);
      expect(page.items, hasLength(2));
      expect(page.items.last.locationType, 'TEA');
    });
  });

  group('EvacuationPointCandidatesRepository', () {
    test('builds query filters and parses paginated API response', () async {
      final client = _FakeApiClient(
        _jsonResponse({
          'success': true,
          'data': {
            'candidates': {
              'current_page': 1,
              'data': [_candidateJson(locationType: 'TEA')],
              'last_page': 1,
              'per_page': 20,
              'total': 1,
            },
          },
        }),
      );
      final repository = EvacuationPointCandidatesRepository(client: client);

      final page = await repository.fetchCandidates(
        type: 'TEA',
        sector: 'E',
        page: 1,
        perPage: 20,
      );

      expect(page.total, 1);
      expect(page.items.single.locationType, 'TEA');
      expect(client.lastPath, contains('type=TEA'));
      expect(client.lastPath, contains('sector=E'));
      expect(client.lastPath, contains('per_page=20'));
    });

    test(
      'fetches and parses candidate detail from the detail envelope',
      () async {
        final client = _FakeApiClient(
          _jsonResponse({
            'success': true,
            'data': {'candidate': _candidateJson(id: 42, locationType: 'TEA')},
          }),
        );
        final repository = EvacuationPointCandidatesRepository(client: client);

        final candidate = await repository.fetchCandidate(42);

        expect(client.lastPath, '/evacuation-point-candidates/42');
        expect(candidate.id, 42);
        expect(candidate.locationType, 'TEA');
        expect(candidate.latitude, isNull);
      },
    );

    test('turns HTTP error responses into ApiException', () async {
      final repository = EvacuationPointCandidatesRepository(
        client: _FakeApiClient(
          _jsonResponse({
            'success': false,
            'message': 'Server tidak tersedia.',
          }, statusCode: 503),
        ),
      );

      await expectLater(
        repository.fetchCandidates(),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', 503)
              .having(
                (error) => error.message,
                'message',
                'Server tidak tersedia.',
              ),
        ),
      );
    });

    test('rejects an invalid pagination response', () async {
      final repository = EvacuationPointCandidatesRepository(
        client: _FakeApiClient(
          _jsonResponse({
            'success': true,
            'data': {'candidates': []},
          }),
        ),
      );

      await expectLater(
        repository.fetchCandidates(),
        throwsA(isA<ApiException>()),
      );
    });

    test(
      'passes connection errors to the caller without fabricating data',
      () async {
        final repository = EvacuationPointCandidatesRepository(
          client: _FakeApiClient(
            http.Response('{}', 200),
            error: const ApiException('Tidak dapat terhubung.'),
          ),
        );

        await expectLater(
          repository.fetchCandidates(),
          throwsA(
            isA<ApiException>().having(
              (error) => error.message,
              'message',
              'Tidak dapat terhubung.',
            ),
          ),
        );
      },
    );
  });
}

Map<String, dynamic> _candidateJson({
  int id = 1,
  String locationType = 'TES',
}) => {
  'id': id,
  'source_code': '70',
  'name': 'DPRD SUMATERA BARAT V',
  'location_type': locationType,
  'sector': 'E',
  'zone': '59',
  'source_status': null,
  'address': null,
  'latitude': null,
  'longitude': null,
  'recommended_capacity': 123,
  'actual_capacity': null,
  'coordinate_verification_status': 'belum_diverifikasi',
  'data_verification_status': 'belum_diverifikasi',
  'operational_status': 'belum_dikonfirmasi',
  'source_document': 'referensi_evakuasi_padang.pdf',
  'source_page': 'PDF p.16',
  'notes': null,
};

http.Response _jsonResponse(Object body, {int statusCode = 200}) =>
    http.Response(
      jsonEncode(body),
      statusCode,
      headers: {'content-type': 'application/json'},
    );

class _FakeApiClient extends ApiClient {
  _FakeApiClient(this.response, {this.error});

  final http.Response response;
  final Object? error;
  String? lastPath;

  @override
  Future<http.Response> get(String path, {String? token}) async {
    lastPath = path;
    if (error != null) throw error!;
    return response;
  }
}
