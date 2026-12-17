import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lapor_bencana_app/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Aplikasi Lapor Bencana berhasil ditampilkan', (
    WidgetTester tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async => null,
        );
    await tester.pumpWidget(const LaporBencanaApp());
    for (var attempt = 0; attempt < 6; attempt++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(find.text('Lapor Bencana'), findsWidgets);
  });
}
