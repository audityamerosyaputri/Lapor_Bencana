import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lapor_bencana_app/services/auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Daftar tidak membuat sesi meskipun Laravel mengirim token', () async {
    final calls = <String>[];
    String? bearer;
    final client = MockClient((req) async {
      calls.add(req.url.pathSegments.last);
      if (calls.last == 'logout') {
        bearer = req.headers['Authorization'];
        return http.Response('{"success":true}', 200);
      }
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'token': 'contoh',
            'user': {'id': 1},
          },
        }),
        201,
      );
    });
    final session = AuthSession(authService: AuthService(client: client));
    addTearDown(session.dispose);
    await session.register(
      name: 'Contoh',
      email: 'tes@example.com',
      phone: '08123456789',
      password: 'Contoh123',
      passwordConfirmation: 'Contoh123',
    );
    expect(calls, ['register', 'logout']);
    expect(bearer, 'Bearer contoh');
    expect(session.isAuthenticated, isFalse);
    expect(session.token, isNull);
    expect(session.user, isNull);
  });
  test('Email terpakai tetap menghasilkan error validasi', () async {
    final client = MockClient(
      (req) async => http.Response(
        '{"message":"Email terpakai","errors":{"email":["Email terpakai"]}}',
        422,
      ),
    );
    final session = AuthSession(authService: AuthService(client: client));
    addTearDown(session.dispose);
    await expectLater(
      session.register(
        name: 'Contoh',
        email: 'tes@example.com',
        phone: '08123456789',
        password: 'Contoh123',
        passwordConfirmation: 'Contoh123',
      ),
      throwsA(isA<AuthException>()),
    );
    expect(session.isAuthenticated, isFalse);
  });
}
