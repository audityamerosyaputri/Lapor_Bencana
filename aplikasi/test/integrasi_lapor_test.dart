import 'package:flutter_test/flutter_test.dart';
import 'package:lapor_bencana_app/main.dart' as app;

void main() {
  test('Rute biasa, SOS dan rincian terpisah', () {
    expect(app.reportSubmissionUri(isSos: false).path, endsWith('/reports'));
    expect(app.reportSubmissionUri(isSos: true).path, endsWith('/reports/sos'));
    expect(app.sosDetailsUri('42').path, endsWith('/reports/42/sos-details'));
  });
  test('Laporan publik dan kebutuhan aktif', () {
    final result = app.readMapPage('public-reports', {
      'success': true,
      'data': {
        'reports': {
          'last_page': 2,
          'data': [
            {
              'latitude': '-0.95',
              'longitude': 100.35,
              'category': {'name': 'Banjir'},
              'needs': [
                {'item_name': 'Air'},
              ],
              'status': 'menunggu',
            },
            {'latitude': 'NaN', 'longitude': 12},
          ],
        },
      },
    });
    expect(result.last, 2);
    expect(result.rows.single['judul'], 'Banjir');
    expect(result.rows.single['deskripsi'], contains('Air'));
  });
  test('Titik aktif dan alamat', () {
    final result = app.readMapPage('evacuation-points', {
      'success': true,
      'data': {
        'evacuation_points': {
          'last_page': 1,
          'data': [
            {
              'name': 'A',
              'address': 'Contoh',
              'latitude': 1,
              'longitude': 2,
              'is_active': true,
            },
            {'name': 'B', 'latitude': 1, 'longitude': 2, 'is_active': false},
          ],
        },
      },
    });
    expect(result.rows.single['alamat'], 'Contoh');
  });
  test('Data tambahan dan respons gagal', () {
    expect(
      app.readMapPage('posko', {
        'success': true,
        'data': [],
        'meta': {'last_page': 3},
      }).last,
      3,
    );
    expect(
      () => app.readMapPage('public-reports', {'success': false}),
      throwsFormatException,
    );
  });
}
