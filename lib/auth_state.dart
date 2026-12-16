import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/auth_user.dart';
import 'services/api_client.dart';
import 'app_navigator.dart';

export 'models/auth_user.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AuthState extends ChangeNotifier {
  AuthState._();
  static final AuthState instance = AuthState._();
  late final ApiClient _client = ApiClient(onUnauthorized: _handleUnauthorized);
  bool _isLoggedIn = false;
  bool get isLoggedIn => _isLoggedIn;
  String? _token;
  String? get token => _token;
  AuthUser? _user;
  AuthUser? get user => _user;

  Future<void> updateUser(AuthUser user) async {
    _user = user;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('auth_user', jsonEncode(user.toJson()));
    notifyListeners();
  }

  Future<void> clearLocalSession() async {
    await _clearStoredSession();
    _token = null;
    _user = null;
    _isLoggedIn = false;
    notifyListeners();
  }

  Future<void> login({required String login, required String password}) async {
    final response = await _client.post(
      '/login',
      body: {'email': login, 'password': password},
    );
    final body = _body(response, 'Login gagal.');
    if (response.statusCode != 200) {
      throw AuthException(ApiClient.messageFrom(body, 'Login gagal.'));
    }
    await _applySession(body);
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String confirmation,
  }) async {
    final response = await _client.post(
      '/register',
      body: {
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'password_confirmation': confirmation,
      },
    );
    final body = _body(response, 'Registrasi gagal.');
    if (response.statusCode != 201) {
      throw AuthException(ApiClient.messageFrom(body, 'Registrasi gagal.'));
    }
    final data = body['data'];
    if (data is Map && data['token'] is String && data['user'] is Map) {
      await _applySession(body);
    }
  }

  Future<bool> restoreSession() async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString('auth_token');
    if (token == null || token.isEmpty) return false;
    late final dynamic response;
    try {
      response = await _client.get('/user', token: token);
    } on ApiException {
      return false;
    }
    if (response.statusCode == 401) {
      await _clearStoredSession();
      return false;
    }
    if (response.statusCode != 200) return false;
    final body = _body(response, 'Sesi tidak dapat dipulihkan.');
    final data = body['data'];
    final user = data is Map ? data['user'] : null;
    if (user is! Map) return false;
    _token = token;
    _user = AuthUser.fromJson(Map<String, dynamic>.from(user));
    if (_user!.roleSlug != 'masyarakat') {
      await _clearStoredSession();
      _token = null;
      _user = null;
      return false;
    }
    _isLoggedIn = true;
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    final token = _token;
    if (token != null && token.isNotEmpty) {
      try {
        await _client.post('/logout', token: token);
      } on ApiException catch (error) {
        debugPrint('Logout API failed; clearing local session: $error');
      }
    }
    await _clearStoredSession();
    _token = null;
    _user = null;
    _isLoggedIn = false;
    notifyListeners();
  }

  Future<void> _handleUnauthorized() async {
    await _clearStoredSession();
    _token = null;
    _user = null;
    if (_isLoggedIn) {
      _isLoggedIn = false;
      notifyListeners();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigator = appNavigatorKey.currentState;
      if (navigator == null || !navigator.mounted) return;
      if (ModalRoute.of(navigator.context)?.settings.name == '/login') return;
      navigator.pushNamedAndRemoveUntil('/login', (route) => false);
    });
  }

  Future<void> _applySession(Map<String, dynamic> body) async {
    final data = body['data'];
    if (data is! Map || data['token'] is! String || data['user'] is! Map) {
      throw const AuthException('Data autentikasi dari server tidak valid.');
    }
    final token = data['token'] as String;
    final user = AuthUser.fromJson(
      Map<String, dynamic>.from(data['user'] as Map),
    );
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setString('auth_token', token) ||
        !await preferences.setString('auth_user', jsonEncode(user.toJson()))) {
      throw const AuthException('Sesi login tidak dapat disimpan.');
    }
    _token = token;
    _user = user;
    _isLoggedIn = true;
    notifyListeners();
  }

  Map<String, dynamic> _body(dynamic response, String fallback) {
    try {
      return ApiClient.decodeObject(response);
    } on ApiException {
      throw AuthException(fallback);
    }
  }

  Future<void> _clearStoredSession() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('auth_token');
    await preferences.remove('auth_user');
  }
}
