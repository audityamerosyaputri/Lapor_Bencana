import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lapor_bencana/map/map_models.dart';
import 'package:lapor_bencana/models/disaster_category.dart';
import 'package:lapor_bencana/services/api_client.dart';
import 'package:lapor_bencana/services/report_submission_api.dart';
import 'package:lapor_bencana/sos/sos_flow_controller.dart';

const _category = DisasterCategory(
  id: 8,
  name: 'Bencana Lainnya',
  slug: 'bencana-lainnya',
  isActive: true,
);

List<DisasterCategory> _categories() => const [
  DisasterCategory(id: 2, name: 'Kebakaran', slug: 'kebakaran', isActive: true),
  _category,
];

ReportApiSubmission _success() => const ReportApiSubmission(
  reportId: '42',
  reportNumber: 'LBR-202612050001-ABC123',
);

Future<void> _waitForFlow() =>
    Future<void>.delayed(const Duration(milliseconds: 40));

SosFlowController _controller({
  required SosLocationProvider location,
  SosCategoriesProvider? categories,
  required SosReportSubmitter submit,
}) => SosFlowController(
  locationProvider: location,
  categoriesProvider: categories ?? () async => _categories(),
  submitReport: submit,
  countdownSeconds: 1,
  tickInterval: const Duration(milliseconds: 5),
);

void main() {
  test('kategori SOS hanya memilih kategori aktif Bencana Lainnya', () {
    final categories = [
      const DisasterCategory(
        id: 8,
        name: 'Bencana Lainnya',
        slug: 'bencana-lainnya',
        isActive: false,
      ),
      ..._categories(),
    ];

    expect(findSosCategory(categories)?.id, 8);
    expect(findSosCategory(const []), isNull);
  });

  test('payload memakai field API laporan dan koordinat GPS aktual', () {
    final fields = buildSosReportFields(
      _category,
      const MapCoordinate(-0.949876, 100.354321),
    );

    expect(fields, {
      'category_id': '8',
      'title': 'SOS - Butuh bantuan segera',
      'description': 'SOS satu ketukan. Pengirim membutuhkan bantuan segera. Rincian belum diisi.',
      'victim_count': '0',
      'latitude': '-0.949876',
      'longitude': '100.354321',
      'location_address': 'Koordinat: -0.949876, 100.354321',
    });
    expect(fields.containsKey('kind'), isFalse);
    expect(fields.containsKey('victims'), isFalse);
    expect(fields.keys.where((key) => key.startsWith('needs')), isEmpty);
  });

  test('hitung mundur dimulai dan lookup lokasi berjalan paralel', () async {
    var locationRequested = false;
    var categoriesRequested = false;
    var sent = false;
    final controller = _controller(
      location: () async {
        locationRequested = true;
        return const MapCoordinate(-0.95, 100.35);
      },
      categories: () async {
        categoriesRequested = true;
        return _categories();
      },
      submit: (_) async {
        sent = true;
        return _success();
      },
    );
    addTearDown(controller.dispose);

    controller.start();
    expect(controller.stage, SosStage.countdown);
    expect(locationRequested, isTrue);
    expect(categoriesRequested, isTrue);
    await _waitForFlow();
    expect(sent, isTrue);
    expect(controller.stage, SosStage.success);
    expect(controller.result?.reportNumber, 'LBR-202612050001-ABC123');
  });

  test('BATAL membatalkan timer dan mencegah request terlambat', () async {
    var sent = false;
    final unresolvedLocation = Completer<MapCoordinate>();
    final controller = _controller(
      location: () => unresolvedLocation.future,
      submit: (_) async {
        sent = true;
        return _success();
      },
    );
    addTearDown(controller.dispose);

    controller.start();
    expect(controller.cancel(), isTrue);
    unresolvedLocation.complete(const MapCoordinate(-0.95, 100.35));
    await _waitForFlow();
    expect(controller.stage, SosStage.cancelled);
    expect(sent, isFalse);
  });

  test('lokasi ditolak tidak pernah mengirim koordinat kosong', () async {
    var sent = false;
    final controller = _controller(
      location: () async => throw const SosLocationPermissionDenied(),
      submit: (_) async {
        sent = true;
        return _success();
      },
    );
    addTearDown(controller.dispose);

    controller.start();
    await _waitForFlow();
    expect(controller.stage, SosStage.locationUnavailable);
    expect(controller.message, contains('izin Lokasi'));
    expect(sent, isFalse);
  });

  test('koordinat tidak valid menghentikan pengiriman', () async {
    var sent = false;
    final controller = _controller(
      location: () async => const MapCoordinate(91, 100.35),
      submit: (_) async {
        sent = true;
        return _success();
      },
    );
    addTearDown(controller.dispose);

    controller.start();
    await _waitForFlow();
    expect(controller.stage, SosStage.locationUnavailable);
    expect(sent, isFalse);
  });

  test('kategori SOS tidak tersedia menghentikan pengiriman', () async {
    var sent = false;
    final controller = _controller(
      location: () async => const MapCoordinate(-0.95, 100.35),
      categories: () async => [_categories().first],
      submit: (_) async {
        sent = true;
        return _success();
      },
    );
    addTearDown(controller.dispose);

    controller.start();
    await _waitForFlow();
    expect(controller.stage, SosStage.failed);
    expect(controller.message, contains('tidak tersedia'));
    expect(sent, isFalse);
  });

  test('401 tidak menampilkan sukses dan menyimpan status error', () async {
    final controller = _controller(
      location: () async => const MapCoordinate(-0.95, 100.35),
      submit: (_) async =>
          throw const ApiException('Sesi berakhir.', statusCode: 401),
    );
    addTearDown(controller.dispose);

    controller.start();
    await _waitForFlow();
    expect(controller.stage, SosStage.failed);
    expect(controller.failureStatusCode, 401);
    expect(controller.result, isNull);
    expect(controller.message, contains('login berakhir'));
  });

  test('422 menampilkan pesan validasi dari API tanpa sukses', () async {
    final controller = _controller(
      location: () async => const MapCoordinate(-0.95, 100.35),
      submit: (_) async =>
          throw const ApiException('Kategori tidak aktif.', statusCode: 422),
    );
    addTearDown(controller.dispose);

    controller.start();
    await _waitForFlow();
    expect(controller.stage, SosStage.failed);
    expect(controller.failureStatusCode, 422);
    expect(controller.message, 'Kategori tidak aktif.');
    expect(controller.result, isNull);
  });

  test(
    'timeout POST tidak dapat dicoba ulang karena hasil simpan ambigu',
    () async {
      var attempts = 0;
      final controller = _controller(
        location: () async => const MapCoordinate(-0.95, 100.35),
        submit: (_) async {
          attempts++;
          if (attempts == 1) throw const ApiException('Tidak dapat terhubung.');
          return _success();
        },
      );
      addTearDown(controller.dispose);

      controller.start();
      await _waitForFlow();
      expect(controller.stage, SosStage.failed);
      expect(controller.result, isNull);
      expect(attempts, 1);

      await controller.retrySend();
      expect(controller.stage, SosStage.failed);
      expect(attempts, 1);
    },
  );

  test('lokasi tidak tersedia atau timeout menghentikan pengiriman', () async {
    var sent = false;
    final controller = _controller(
      location: () async => throw StateError('position unavailable/timeout'),
      submit: (_) async {
        sent = true;
        return _success();
      },
    );
    addTearDown(controller.dispose);

    controller.start();
    await _waitForFlow();
    expect(controller.stage, SosStage.locationUnavailable);
    expect(controller.message, contains('Lokasi belum tersedia'));
    expect(sent, isFalse);
  });

  test(
    'tap berulang saat request berjalan tidak mengirim duplikat serentak',
    () async {
      final sendCompleter = Completer<ReportApiSubmission>();
      var attempts = 0;
      final controller = _controller(
        location: () async => const MapCoordinate(-0.95, 100.35),
        submit: (_) {
          attempts++;
          return sendCompleter.future;
        },
      );
      addTearDown(controller.dispose);

      controller.start();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.stage, SosStage.sending);
      await controller.retrySend();
      expect(attempts, 1);
      sendCompleter.complete(_success());
      await _waitForFlow();
      expect(attempts, 1);
      expect(controller.stage, SosStage.success);
    },
  );

  test('SOS submission posts to dedicated endpoint and parses report_number', () async {
    final client = _FakeApiClient(
      http.Response(
        '{"data":{"report":{"id":42,"report_number":"LBR-42","status":"menunggu","created_at":"2026-12-05T10:00:00Z"}}}',
        201,
      ),
    );
    final result = await submitSosReportFields(
      client: client,
      token: 'test-token',
      fields: buildSosReportFields(
        _category,
        const MapCoordinate(-0.95, 100.35),
      ),
    );

    expect(client.path, '/reports/sos');
    expect(client.token, 'test-token');
    expect(client.fields['category_id'], '8');
    expect(client.fields['victim_count'], '0');
    expect(result.reportId, '42');
    expect(result.reportNumber, 'LBR-42');
  });

  test('ordinary report helper retains the regular report endpoint', () async {
    final client = _FakeApiClient(
      http.Response(
        '{"data":{"report":{"id":43,"report_number":"LBR-43"}}}',
        201,
      ),
    );

    await submitReportFields(
      client: client,
      token: 'test-token',
      fields: const {},
    );

    expect(client.path, '/reports');
  });

  test('shared API helper propagates HTTP 422 validation message', () async {
    final client = _FakeApiClient(
      http.Response(
        jsonEncode({
          'message': 'The given data was invalid.',
          'errors': {
            'latitude': ['Koordinat tidak valid.'],
          },
        }),
        422,
      ),
    );

    await expectLater(
      submitReportFields(client: client, token: 'test-token', fields: const {}),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 422)
            .having(
              (error) => error.message,
              'message',
              'Koordinat tidak valid.',
            ),
      ),
    );
  });
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient(this.response);

  final http.Response response;
  String? path;
  String? token;
  Map<String, String> fields = const {};

  @override
  Future<http.Response> postMultipart(
    String path, {
    required String token,
    required Map<String, String> fields,
    List<MultipartUploadFile> files = const [],
  }) async {
    this.path = path;
    this.token = token;
    this.fields = fields;
    return response;
  }
}
