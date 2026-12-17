import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:lapor_bencana_app/main.dart';
import 'package:lapor_bencana_app/services/auth_service.dart';

void main() {
  test('payload SOS memakai nilai minimal dan koordinat valid', () {
    final report = buildSosReport(const LatLng(-0.95, 100.35));

    expect(report.kind, 'Bencana Lainnya');
    expect(report.title, 'SOS - Butuh bantuan segera');
    expect(
      report.description,
      'SOS satu ketukan. Pengirim membutuhkan bantuan segera. Rincian belum diisi.',
    );
    expect(report.victims, 0);
    expect(report.condition, isEmpty);
    expect(report.needs, isEmpty);
    expect(report.latitude, -0.95);
    expect(report.longitude, 100.35);
    expect(report.address, 'Koordinat: -0.95, 100.35');
    expect(report.conditionGood, 0);
    expect(report.vulnerableChildren, 0);
  });

  testWidgets('BATAL menghentikan hitung mundur tanpa mengirim SOS', (
    tester,
  ) async {
    final session = AuthSession();
    addTearDown(session.dispose);
    final location = Completer<LatLng>();
    var submitted = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SosOneTapPage(
                    session: session,
                    onReportChanged: (_) {},
                    onRemoveLocalReport: (_) {},
                    locationProvider: () => location.future,
                    submitReport: (_) async {
                      submitted = true;
                      return {'id': '1', 'report_number': 'LB000001'};
                    },
                  ),
                ),
              ),
              child: const Text('Buka SOS'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka SOS'));
    await tester.pumpAndSettle();
    expect(find.text('Mengirim SOS dalam 5...'), findsOneWidget);

    await tester.tap(find.text('BATAL'));
    await tester.pumpAndSettle();

    expect(find.text('Buka SOS'), findsOneWidget);
    expect(submitted, isFalse);
  });

  testWidgets('SOS dikirim otomatis setelah hitung mundur dan lokasi tersedia', (
    tester,
  ) async {
    final session = AuthSession();
    addTearDown(session.dispose);
    final submittedReports = <ReportData>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SosOneTapPage(
                    session: session,
                    onReportChanged: (_) {},
                    onRemoveLocalReport: (_) {},
                    locationProvider: () async => const LatLng(-0.95, 100.35),
                    submitReport: (report) async {
                      submittedReports.add(report);
                      return {
                        'id': '42',
                        'report_number': 'LB000042',
                        'status': 'menunggu',
                      };
                    },
                  ),
                ),
              ),
              child: const Text('Buka SOS'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka SOS'));
    await tester.pumpAndSettle();
    for (var second = 0; second < 5; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();
    await tester.pump();

    expect(submittedReports, hasLength(1));
    expect(submittedReports.single.kind, 'Bencana Lainnya');
    expect(submittedReports.single.victims, 0);
    expect(find.text('SOS terkirim'), findsOneWidget);
    expect(find.text('Nomor laporan: LB000042'), findsOneWidget);
  });
}
