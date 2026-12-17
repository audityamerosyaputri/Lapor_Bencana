import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lapor_bencana_app/main.dart';

void main() {
  testWidgets(
    'wizard memisahkan tiga tahap dan mempertahankan data saat kembali',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(home: ReportWizard(onSubmit: (_) {})),
      );
      await tester.pump();

      expect(find.text('Langkah 1 dari 3'), findsOneWidget);
      expect(find.text('Lokasi dan Jenis Bencana'), findsOneWidget);
      expect(find.byType(FlutterMap), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Selanjutnya'));
      await tester.pump();
      expect(find.text('Pilih jenis bencana'), findsOneWidget);
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Banjir').first);
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('report-location-input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('report-location-input')),
        'Padang Barat',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('report-address-input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('report-address-input')),
        'Jalan Veteran, Padang',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Selanjutnya'));
      await tester.pump();

      expect(find.text('Langkah 2 dari 3'), findsOneWidget);
      expect(find.text('Data Korban dan Kondisi'), findsOneWidget);
      expect(find.textContaining('Padang Barat'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Selanjutnya'));
      await tester.pump();
      expect(find.text('Jumlah korban belum valid'), findsOneWidget);
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('report-victims-input')),
        '1',
      );
      final reportScrollView = find
          .descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Kondisi baik'),
        250,
        scrollable: reportScrollView,
      );
      await tester.pumpAndSettle();
      // Teks kondisi hanya label. Tombol tambah di kartunya adalah kontrol
      // yang benar untuk mencatat satu orang dalam kondisi baik.
      await tester.tap(
        find.widgetWithIcon(OutlinedButton, Icons.add_rounded).at(1),
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Selanjutnya'));
      await tester.pump();
      expect(find.text('Kebutuhan korban belum dipilih'), findsOneWidget);
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Air bersih'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Air bersih'));
      await tester.tap(find.widgetWithText(FilledButton, 'Selanjutnya'));
      await tester.pump();

      expect(find.text('Langkah 3 dari 3'), findsOneWidget);
      expect(find.text('Foto dan Keterangan'), findsOneWidget);
      expect(find.text('0/5'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('report-description-input')),
        'Jalan mulai tergenang',
      );
      await tester.pump();
      expect(find.text('21/500'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Kembali'));
      await tester.pump();
      expect(find.text('Langkah 2 dari 3'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('report-victims-input')),
            )
            .controller!
            .text,
        '1',
      );
      expect(find.text('Kondisi baik'), findsOneWidget);
      expect(find.text('Air bersih'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Selanjutnya'));
      await tester.pump();
      expect(find.text('Langkah 3 dari 3'), findsOneWidget);
      expect(find.text('21/500'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('report-description-input')),
        List.filled(510, 'a').join(),
      );
      await tester.pump();
      expect(find.text('500/500'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Kirim Laporan'));
      await tester.pump();
      expect(find.text('Foto belum ditambahkan'), findsOneWidget);
      expect(find.text('Laporan Berhasil Terkirim'), findsNothing);
    },
  );
}
