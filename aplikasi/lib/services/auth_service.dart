import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class AuthException implements Exception {
  const AuthException(this.message, {this.fieldErrors = const {}});

  final String message;
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}

class AuthResponse {
  const AuthResponse({required this.token, required this.user});

  final String token;
  final Map<String, dynamic> user;
}

class AuthService {
  AuthService({FlutterSecureStorage? storage, http.Client? client})
    : _storage = storage ?? const FlutterSecureStorage(),
      _client = client ?? http.Client();

  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';

  final FlutterSecureStorage _storage;
  final http.Client _client;

  Future<AuthResponse> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) => _authenticate('register', {
    'name': name,
    'email': email,
    'phone': phone,
    'password': password,
    'password_confirmation': passwordConfirmation,
  });

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) => _authenticate('login', {'email': email, 'password': password});

  Future<AuthResponse> _authenticate(
    String endpoint,
    Map<String, String> body,
  ) async {
    try {
      final response = await _client.post(
        Uri.parse('$apiBaseUrl/$endpoint'),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      );
      final decoded = jsonDecode(response.body);
      final payload = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{};

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final errors = <String, String>{};
        final rawErrors = payload['errors'];
        if (rawErrors is Map) {
          rawErrors.forEach((key, value) {
            if (value is List && value.isNotEmpty) {
              errors[key.toString()] = value.first.toString();
            } else if (value != null) {
              errors[key.toString()] = value.toString();
            }
          });
        }
        throw AuthException(
          payload['message']?.toString() ?? 'Permintaan autentikasi gagal.',
          fieldErrors: errors,
        );
      }

      final data = payload['data'];
      final user = data is Map ? data['user'] : null;
      final token = data is Map ? data['token']?.toString() : null;
      if (payload['success'] != true || user is! Map || token == null) {
        throw AuthException(
          payload['message']?.toString() ?? 'Respons autentikasi tidak valid.',
        );
      }

      final result = AuthResponse(
        token: token,
        user: Map<String, dynamic>.from(user),
      );
      if (endpoint == 'register') {
        // Discard only this registration token. Never persist it as a session.
        try {
          await _client
              .post(
                Uri.parse('$apiBaseUrl/logout'),
                headers: {
                  'Accept': 'application/json',
                  'Authorization': 'Bearer ${result.token}',
                },
              )
              .timeout(const Duration(seconds: 5));
        } catch (_) {
          // A failed token revocation must not trigger a second registration.
        }
        return result;
      }
      await _storage.write(key: _tokenKey, value: result.token);
      await _storage.write(key: _userKey, value: jsonEncode(result.user));
      return result;
    } on AuthException {
      rethrow;
    } on FormatException {
      throw const AuthException('Respons server tidak dapat dibaca.');
    } catch (_) {
      throw const AuthException(
        'Tidak dapat terhubung ke server. Periksa koneksi dan alamat API.',
      );
    }
  }

  Future<void> logout() async {
    try {
      final token = await getSavedToken();
      if (token != null && token.isNotEmpty) {
        await _client
            .post(
              Uri.parse('$apiBaseUrl/logout'),
              headers: {
                'Accept': 'application/json',
                'Authorization': 'Bearer $token',
              },
            )
            .timeout(const Duration(seconds: 5));
      }
    } catch (_) {
      // Local logout must remain possible offline.
    }
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
  }

  Future<String?> getSavedToken() => _storage.read(key: _tokenKey);

  Future<Map<String, dynamic>?> getSavedUser() async {
    final savedUser = await _storage.read(key: _userKey);
    if (savedUser == null) return null;
    try {
      final decoded = jsonDecode(savedUser);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } on FormatException {
      return null;
    }
  }

  void dispose() => _client.close();
}

class AuthenticatedHttpClient extends http.BaseClient {
  AuthenticatedHttpClient({
    required this._getToken,
    required this._onUnauthorized,
    http.Client? inner,
  }) : _inner = inner ?? http.Client();

  final String? Function() _getToken;
  final Future<void> Function() _onUnauthorized;
  final http.Client _inner;
  bool _handlingUnauthorized = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    request.headers['Accept'] = 'application/json';
    final token = _getToken();
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    final response = await _inner.send(request);
    if (response.statusCode == 401 && !_handlingUnauthorized) {
      _handlingUnauthorized = true;
      try {
        await _onUnauthorized();
      } finally {
        _handlingUnauthorized = false;
      }
    }
    return response;
  }
}

class AuthSession extends ChangeNotifier {
  AuthSession({AuthService? authService})
    : _authService = authService ?? AuthService() {
    authenticatedClient = AuthenticatedHttpClient(
      getToken: () => token,
      onUnauthorized: logout,
    );
  }

  final AuthService _authService;
  late final AuthenticatedHttpClient authenticatedClient;

  bool isLoading = true;
  bool isAuthenticated = false;
  String? token;
  Map<String, dynamic>? user;

  Future<void> _clearProfileSession() async {
    token = null;
    user = null;
    isAuthenticated = false;
    notifyListeners();
    await Future.wait([
      _authService._storage.delete(key: AuthService._tokenKey),
      _authService._storage.delete(key: AuthService._userKey),
    ]);
  }

  Future<void> refreshProfile() => _profileRequest('user');

  Future<void> saveProfile(Map<String, String?> fields) =>
      _profileRequest('profile', body: fields);

  Future<void> changeProfilePassword(
    String current,
    String next,
    String confirm,
  ) => _profileRequest(
    'profile/password',
    body: {
      'current_password': current,
      'password': next,
      'password_confirmation': confirm,
    },
  );

  Future<void> _profileRequest(
    String path, {
    Map<String, String?>? body,
  }) async {
    final startToken = token;
    if (startToken == null || startToken.isEmpty)
      throw const AuthException('Silakan masuk kembali.');
    final url = Uri.parse('$apiBaseUrl/$path');
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $startToken',
    };
    final http.Response response;
    try {
      response =
          await (body == null
                  ? _authService._client.get(url, headers: headers)
                  : _authService._client.put(
                      url,
                      headers: headers,
                      body: jsonEncode(body),
                    ))
              .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const AuthException(
        'Koneksi terputus. Periksa hasil perubahan sebelum mencoba lagi.',
      );
    }
    if (startToken != token) throw const AuthException('Sesi telah berubah.');
    if (response.statusCode == 401) {
      await _clearProfileSession();
      throw const AuthException('Sesi berakhir. Silakan masuk kembali.');
    }
    final value = jsonDecode(utf8.decode(response.bodyBytes));
    if (value is! Map)
      throw const AuthException('Respons profil tidak dikenali.');
    if (response.statusCode != 200 || value['success'] != true) {
      final errors = value['errors'];
      if (response.statusCode == 422 && errors is Map && errors.isNotEmpty) {
        final key = errors.keys.first;
        final msg = errors[key];
        throw AuthException(
          msg is List && msg.isNotEmpty
              ? msg.first.toString()
              : 'Periksa isian profil.',
        );
      }
      throw const AuthException('Permintaan profil gagal. Coba lagi.');
    }
    if (path == 'profile/password') {
      await _clearProfileSession();
      return;
    }
    final data = value['data'];
    final raw = data is Map ? data['user'] : null;
    if (raw is! Map ||
        raw['id'] == null ||
        (user?['id'] != null &&
            user?['id'].toString() != raw['id'].toString())) {
      throw const AuthException(
        'Identitas profil tidak sesuai. Silakan masuk kembali.',
      );
    }
    final fresh = Map<String, dynamic>.from(raw);
    user = fresh;
    notifyListeners();
    try {
      await _authService._storage.write(
        key: AuthService._userKey,
        value: jsonEncode(fresh),
      );
    } catch (_) {
      throw const AuthException(
        'Data server diterima, tetapi salinan di perangkat gagal disimpan.',
      );
    }
  }

  Future<void> restore() async {
    try {
      token = await _authService.getSavedToken();
      user = await _authService.getSavedUser();
      isAuthenticated = token != null && token!.isNotEmpty;
    } catch (_) {
      token = null;
      user = null;
      isAuthenticated = false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> login({required String email, required String password}) async {
    final result = await _authService.login(email: email, password: password);
    _setAuthenticated(result);
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _authService.register(
      name: name,
      email: email,
      phone: phone,
      password: password,
      passwordConfirmation: passwordConfirmation,
    );
    // Registration does not start a login session.
  }

  void _setAuthenticated(AuthResponse result) {
    token = result.token;
    user = result.user;
    isAuthenticated = true;
    isLoading = false;
    notifyListeners();
  }

  Future<void> logout() async {
    await _authService.logout();
    token = null;
    user = null;
    isAuthenticated = false;
    notifyListeners();
  }

  @override
  void dispose() {
    authenticatedClient.close();
    _authService.dispose();
    super.dispose();
  }
}
