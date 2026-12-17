import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lapor_bencana_app/services/auth_service.dart';

class _MemoryStore implements FlutterSecureStorage {
  final values = <String, String>{
    'auth_token': 'dummy',
    'auth_user': '{"id":7}',
  };
  @override
  dynamic noSuchMethod(Invocation call) {
    final key = call.namedArguments[#key] as String;
    if (call.memberName == #read) return Future<String?>.value(values[key]);
    if (call.memberName == #delete) {
      values.remove(key);
      return Future<void>.value();
    }
    if (call.memberName == #write) {
      values[key] = call.namedArguments[#value] as String;
      return Future<void>.value();
    }
    return super.noSuchMethod(call);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AuthSession session;
  late AuthService service;
  void prepare(Future<http.Response> Function(http.Request) handler) {
    service = AuthService(storage: _MemoryStore(), client: MockClient(handler));
    session = AuthSession(authService: service)
      ..token = 'dummy'
      ..isAuthenticated = true
      ..user = {'id': 7};
    addTearDown(session.dispose);
  }

  test('Baca, simpan dan pulihkan profil', () async {
    prepare((request) async {
      expect(request.headers['Authorization'], 'Bearer dummy');
      final get = request.method == 'GET';
      expect(request.url.path.endsWith(get ? '/user' : '/profile'), isTrue);
      if (!get) {
        expect(request.method, 'PUT');
        expect(jsonDecode(request.body)['address'], isNull);
      }
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'user': {'id': 7, 'name': get ? 'Awal' : 'Baru'},
          },
        }),
        200,
      );
    });
    await session.refreshProfile();
    expect(session.user?['name'], 'Awal');
    await session.saveProfile({
      'name': 'Baru',
      'email': 'uji@example.com',
      'phone': '08123456789',
      'address': null,
      'date_of_birth': null,
    });
    expect(session.user?['name'], 'Baru');
    expect((await service.getSavedUser())?['name'], 'Baru');
  });
  test('Validasi gagal mempertahankan sesi dan data', () async {
    prepare(
      (_) async =>
          http.Response('{"errors":{"phone":["Nomor sudah digunakan"]}}', 422),
    );
    await expectLater(session.saveProfile({}), throwsA(isA<AuthException>()));
    expect(session.isAuthenticated, isTrue);
    expect(session.user, {'id': 7});
  });
  test('Identitas berbeda ditolak', () async {
    prepare(
      (_) async =>
          http.Response('{"success":true,"data":{"user":{"id":8}}}', 200),
    );
    await expectLater(session.refreshProfile(), throwsA(isA<AuthException>()));
    expect(session.user?['id'], 7);
  });
  test('Ubah sandi menghapus sesi lokal', () async {
    prepare((r) async {
      expect(r.url.path.endsWith('/profile/password'), isTrue);
      expect(r.method, 'PUT');
      expect(jsonDecode(r.body)['password_confirmation'], 'baru-12345');
      return http.Response('{"success":true}', 200);
    });
    await session.changeProfilePassword(
      'lama-12345',
      'baru-12345',
      'baru-12345',
    );
    expect(session.isAuthenticated, isFalse);
    expect(await service.getSavedToken(), isNull);
    expect(await service.getSavedUser(), isNull);
  });
  test('Sesi berakhir saat API mengembalikan 401', () async {
    prepare((_) async => http.Response('{}', 401));
    await expectLater(session.refreshProfile(), throwsA(isA<AuthException>()));
    expect(session.token, isNull);
    expect(await service.getSavedToken(), isNull);
  });
}
