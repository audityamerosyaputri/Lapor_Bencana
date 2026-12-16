// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lapor_bencana/main.dart';

void main() {
  testWidgets('Landing page renders', (WidgetTester tester) async {
    await tester.pumpWidget(const LaporBencanaApp());

    expect(find.byType(LandingPage), findsOneWidget);
    expect(find.text('Kenapa LaporBencana?'), findsOneWidget);
  });

  testWidgets('Peta Kebutuhan filter, detail, dan kembali ke peta', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const LaporBencanaApp());
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    navigator.pushNamed('/needs/map');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('Detail Kebutuhan'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Evakuasi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.text('Belum ada lokasi kebutuhan untuk filter ini.'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Makanan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Padang Utara'), findsWidgets);
    await tester.ensureVisible(find.text('Lihat Detail Lokasi'));
    await tester.tap(find.text('Lihat Detail Lokasi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('80'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
    expect(find.text('Makanan'), findsWidgets);
    await tester.ensureVisible(find.text('Lihat di Peta'));
    await tester.tap(find.text('Lihat di Peta'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Padang Utara'), findsWidgets);
  });

  testWidgets('Riwayat membuka pencarian, filter tanggal, dan status', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const LaporBencanaApp());
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    navigator.pushNamed('/history');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Riwayat Laporan'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Padang');
    await tester.pump();
    expect(find.text('Belum ada laporan pada sesi ini'), findsOneWidget);

    await tester.tap(find.text('Pilih tanggal'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(DateRangePickerDialog), findsOneWidget);
  });
}
