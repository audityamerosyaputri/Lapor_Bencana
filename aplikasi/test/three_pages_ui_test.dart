import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lapor_bencana_app/main.dart';

ReportData _sampleReport() => ReportData(
  id: 'TEST-001',
  kind: 'Banjir',
  location: 'Padang Barat',
  victims: 12,
  condition: 'Air mulai surut',
  needs: const ['Air bersih'],
  description: 'Laporan uji tampilan',
  number: 'TEST-001',
  eventDate: '26 Oktober 2026',
  latitude: -0.9492,
  longitude: 100.3543,
  status: 'Diproses',
);

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets(
    'Peta Bencana menampilkan laporan dan filter tanpa Peta Kebutuhan',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MapHubPage(
              onUnauthorized: () async {},
              onReport: () {},
              onBack: () {},
              onViewMap: (_) {},
              reports: [_sampleReport()],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Peta Bencana'), findsOneWidget);
      expect(find.text('Peta Kebutuhan'), findsNothing);
      expect(find.text('Banjir'), findsNWidgets(2));
      expect(find.textContaining('12 korban'), findsOneWidget);
      expect(find.text('Lakukan ini sekarang'), findsOneWidget);
      expect(find.textContaining('Sumber:'), findsNothing);
      expect(find.text('Belum diverifikasi BPBD.'), findsNothing);
      expect(
        find.textContaining('Matikan listrik dan jauhi kabel'),
        findsNothing,
      );
      expect(find.textContaining('Matikan listrik di rumah atau hubungi PLN.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Filter berada dalam daftar horizontal dan dapat berada di luar layar.
      await tester.drag(find.text('Semua'), const Offset(-600, 0));
      await tester.pump();
      await tester.tap(find.text('Tanah Longsor'));
      await tester.pump();
      expect(find.text('Belum ada laporan untuk filter ini.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Bantuan menampilkan kontak dan kembali dari Posko Terdekat', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BantuanKontakDaruratPage(onReport: () {}),
                  ),
                ),
                child: const Text('Buka Bantuan'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Bantuan'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, 1100));
    await tester.pumpAndSettle();
    expect(find.text('Padang Sigap 112'), findsOneWidget);
    expect(find.text('Damkar Kota Padang'), findsOneWidget);
    expect(find.text('BPBD Sumatera Barat'), findsOneWidget);
    expect(find.text('Basarnas'), findsOneWidget);
    expect(find.text('BNPB'), findsOneWidget);
    expect(find.text('Ambulans'), findsOneWidget);
    expect(find.text('Posko Terdekat'), findsNWidgets(2));
    final layoutError = tester.takeException() as FlutterError?;
    if (layoutError != null) debugPrint(layoutError.toStringDeep());
    expect(layoutError, isNull);

    final nearestPostButton = find.widgetWithText(
      OutlinedButton,
      'Posko Terdekat',
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -1100));
    await tester.pumpAndSettle();
    await tester.ensureVisible(nearestPostButton);
    await tester.tap(nearestPostButton);
    // Hindari pumpAndSettle: halaman posko dapat menampilkan indikator muat
    // selama permintaan fasilitas eksternal masih berlangsung.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Peta fasilitas terdekat'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byTooltip('Kembali'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.drag(find.byType(ListView).first, const Offset(0, 1100));
    await tester.pumpAndSettle();
    expect(find.text('Padang Sigap 112'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new).first);
    await tester.pumpAndSettle();
    expect(find.text('Buka Bantuan'), findsOneWidget);
  });

  testWidgets('Profil mempertahankan bagian dan menu utama pada layar HP', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfilePage(onNavigation: _noopNavigation, onReport: _noop),
        ),
      ),
    );

    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Mode tamu'), findsOneWidget);
    expect(find.text('Profil belum terhubung'), findsOneWidget);
    expect(find.text('Edit Profil'), findsOneWidget);
    expect(find.text('Ubah Password'), findsOneWidget);
    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('Bahasa'), findsOneWidget);
    expect(find.text('Bantuan & Dukungan'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);
    final profileError = tester.takeException() as FlutterError?;
    if (profileError != null) {
      debugPrint(profileError.toStringDeep());
      debugDumpRenderTree();
    }
    expect(profileError, isNull);
  });
}

void _noopNavigation(int _) {}

void _noop() {}
