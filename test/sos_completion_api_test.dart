import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lapor_bencana/services/api_client.dart';
import 'package:lapor_bencana/services/sos_completion_api.dart';
import 'package:lapor_bencana/models/disaster_category.dart';

void main() {
  test(
    'category labels resolve only to matching active backend categories',
    () {
      const categories = [
        DisasterCategory(id: 4, name: 'Banjir', slug: 'banjir', isActive: true),
        DisasterCategory(
          id: 8,
          name: 'Gempa Bumi',
          slug: 'gempa-bumi',
          isActive: true,
        ),
        DisasterCategory(
          id: 9,
          name: 'Bencana Lainnya',
          slug: 'bencana-lainnya',
          isActive: true,
        ),
        DisasterCategory(
          id: 11,
          name: 'Tanah Longsor',
          slug: 'tanah-longsor',
          isActive: true,
        ),
        DisasterCategory(
          id: 12,
          name: 'Angin Puting Beliung',
          slug: 'angin-puting-beliung',
          isActive: true,
        ),
        DisasterCategory(
          id: 10,
          name: 'Kebakaran',
          slug: 'kebakaran',
          isActive: true,
        ),
      ];

      expect(sosCategoryOptions.map((option) => option.label), [
        'Banjir',
        'Gempa bumi',
        'Tanah longsor',
        'Kebakaran',
        'Angin puting beliung',
        'Lainnya',
      ]);
      expect(resolveSosCategory(categories, sosCategoryOptions[0])?.id, 4);
      expect(resolveSosCategory(categories, sosCategoryOptions[1])?.id, 8);
      expect(resolveSosCategory(categories, sosCategoryOptions[2])?.id, 11);
      expect(resolveSosCategory(categories, sosCategoryOptions[3])?.id, 10);
      expect(resolveSosCategory(categories, sosCategoryOptions[4])?.id, 12);
      expect(resolveSosCategory(categories, sosCategoryOptions[5])?.id, 9);
      expect(resolveSosCategory(const [], sosCategoryOptions[5]), isNull);
      expect(
        resolveSosCategory([
          const DisasterCategory(
            id: 30,
            name: 'Kebakaran',
            slug: 'kebakaran',
            isActive: false,
          ),
        ], sosCategoryOptions[3]),
        isNull,
      );
    },
  );

  test('completion payload uses backend multipart field names', () {
    expect(
      buildSosCompletionFields(
        categoryId: 17,
        condition: 'Terjebak dan tidak bisa keluar',
        hasVictims: true,
        victimCount: 2,
        needs: ['Evakuasi', 'Air bersih'],
        additionalNotes: '  Mohon bantuan segera.  ',
      ),
      {
        'category_id': '17',
        'victim_condition': 'Terjebak dan tidak bisa keluar',
        'has_victims': '1',
        'victim_count': '2',
        'needs[0]': 'Evakuasi',
        'needs[1]': 'Air bersih',
        'additional_notes': 'Mohon bantuan segera.',
      },
    );
  });

  test('no-victim payload is explicit and optional fields are omitted', () {
    expect(
      buildSosCompletionFields(
        categoryId: 3,
        condition: 'Dalam keadaan terancam',
        hasVictims: false,
        victimCount: 0,
        needs: const [],
      ),
      {
        'category_id': '3',
        'victim_condition': 'Dalam keadaan terancam',
        'has_victims': '0',
        'victim_count': '0',
      },
    );
  });

  test('posts to same report sos endpoint with token and appended photos', () async {
    final client = _FakeApiClient(
      http.Response(
        '{"success":true,"data":{"report":{"id":42,"report_number":"LBR-42"}}}',
        200,
      ),
    );
    final report = await completeSosReport(
      client: client,
      token: 'session-token',
      reportId: '42',
      fields: const {'category_id': '17'},
      photos: [
        MultipartUploadFile(
          bytes: Uint8List.fromList([1, 2, 3]),
          filename: 'scene.jpg',
          contentType: 'image/jpeg',
        ),
      ],
    );

    expect(client.path, '/reports/42/sos-details');
    expect(client.token, 'session-token');
    expect(client.files.single.filename, 'scene.jpg');
    expect(report['id'], 42);
  });

  test('rejects a response that does not confirm the same report id', () async {
    final client = _FakeApiClient(
      http.Response('{"data":{"report":{"id":99}}}', 200),
    );
    await expectLater(
      completeSosReport(
        client: client,
        token: 'token',
        reportId: '42',
        fields: const {},
      ),
      throwsA(isA<ApiException>()),
    );
  });

  test('maps authorization not found and validation errors for the form', () async {
    for (final status in [401, 403, 404, 422]) {
      final client = _FakeApiClient(
        http.Response(
          '{"message":"Rejected","errors":{"category_id":["Kategori wajib."]}}',
          status,
        ),
      );
      await expectLater(
        completeSosReport(
          client: client,
          token: 'token',
          reportId: '42',
          fields: const {},
        ),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', status)
              .having((error) => error.message, 'message', isNotEmpty),
        ),
      );
    }
  });

  test(
    'maps server failure and leaves network exceptions visible to the form',
    () async {
      final serverError = _FakeApiClient(
        http.Response('{"message":"Server bermasalah"}', 500),
      );
      await expectLater(
        completeSosReport(
          client: serverError,
          token: 'token',
          reportId: '42',
          fields: const {},
        ),
        throwsA(
          isA<ApiException>().having(
            (error) => error.message,
            'message',
            'Server bermasalah',
          ),
        ),
      );

      final networkError = _FailingApiClient();
      await expectLater(
        completeSosReport(
          client: networkError,
          token: 'token',
          reportId: '42',
          fields: const {},
        ),
        throwsA(
          isA<ApiException>().having(
            (error) => error.message,
            'message',
            'Tidak dapat terhubung ke server.',
          ),
        ),
      );
    },
  );
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient(this.response);

  final http.Response response;
  String? path;
  String? token;
  List<MultipartUploadFile> files = const [];

  @override
  Future<http.Response> postMultipart(
    String path, {
    required String token,
    required Map<String, String> fields,
    List<MultipartUploadFile> files = const [],
  }) async {
    this.path = path;
    this.token = token;
    this.files = files;
    return response;
  }
}

class _FailingApiClient extends ApiClient {
  @override
  Future<http.Response> postMultipart(
    String path, {
    required String token,
    required Map<String, String> fields,
    List<MultipartUploadFile> files = const [],
  }) async => throw const ApiException('Tidak dapat terhubung ke server.');
}
