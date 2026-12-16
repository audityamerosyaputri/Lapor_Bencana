import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/admin_user.dart';
import 'admin_api_client.dart';
import 'admin_auth_service.dart';

class AdminSession extends ChangeNotifier {
  AdminSession({AdminAuthService? authService})
    : _authService = authService ?? AdminAuthService();

  static const _tokenKey = 'admin_access_token';
  static const _userKey = 'admin_session_user';
  final AdminAuthService _authService;
  bool isChecking = true;
  String? token;
  AdminUser? user;

  bool get isAuthenticated =>
      token != null && user?.roleSlug == 'admin_petugas';

  Future<void> restore() async {
    final preferences = await SharedPreferences.getInstance();
    final savedToken = preferences.getString(_tokenKey);
    if (savedToken == null || savedToken.isEmpty) {
      await preferences.remove(_userKey);
      isChecking = false;
      notifyListeners();
      return;
    }

    try {
      final restoredUser = await _authService.currentUser(savedToken);
      if (restoredUser.roleSlug == 'admin_petugas') {
        token = savedToken;
        user = restoredUser;
        await preferences.setString(
          _userKey,
          jsonEncode(_userToJson(restoredUser)),
        );
      } else {
        await _clearSavedSession(preferences);
      }
    } on AdminApiException catch (error) {
      if (error.statusCode == 401) {
        await _clearSavedSession(preferences);
      } else {
        _restoreCachedAdmin(preferences, savedToken);
      }
    } on Exception {
      _restoreCachedAdmin(preferences, savedToken);
    }
    if (user != null || token == null) isChecking = false;
    notifyListeners();
  }

  Future<AdminUser> signIn({
    required String email,
    required String password,
  }) async {
    final result = await _authService.login(email: email, password: password);
    if (result.user.roleSlug != 'admin_petugas') {
      try {
        await _authService.logout(result.token);
      } on Exception {
        // A rejected account is never persisted locally.
      }
      throw const AdminApiException(
        'Akses ditolak. Akun ini bukan admin_petugas.',
        statusCode: 403,
      );
    }

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_tokenKey, result.token);
    await preferences.setString(_userKey, jsonEncode(_userToJson(result.user)));
    token = result.token;
    user = result.user;
    isChecking = false;
    notifyListeners();
    return result.user;
  }

  Future<void> signOut() async {
    final currentToken = token;
    token = null;
    user = null;
    final preferences = await SharedPreferences.getInstance();
    await _clearSavedSession(preferences);
    notifyListeners();
    if (currentToken != null) {
      try {
        await _authService.logout(currentToken);
      } on Exception {
        // Local session is cleared even if the API cannot be reached.
      }
    }
  }

  Future<void> updateUser(AdminUser updatedUser) async {
    final preferences = await SharedPreferences.getInstance();
    user = updatedUser;
    await preferences.setString(_userKey, jsonEncode(_userToJson(updatedUser)));
    notifyListeners();
  }

  void _restoreCachedAdmin(SharedPreferences preferences, String savedToken) {
    final cachedJson = preferences.getString(_userKey);
    if (cachedJson == null) {
      // Keep checking while retaining the token; routing must not redirect to login.
      token = savedToken;
      isChecking = true;
      return;
    }

    try {
      final decoded = jsonDecode(cachedJson);
      if (decoded is Map<String, dynamic>) {
        final cachedUser = AdminUser.fromJson(decoded);
        if (cachedUser.roleSlug == 'admin_petugas') {
          token = savedToken;
          user = cachedUser;
          isChecking = false;
          return;
        }
      }
    } on FormatException {
      // Invalid cached metadata is ignored; the token remains untouched.
    }

    token = savedToken;
    isChecking = true;
  }

  Map<String, dynamic> _userToJson(AdminUser value) => {
    'id': value.id,
    'name': value.name,
    'email': value.email,
    'phone': value.phone,
    'role': {'slug': value.roleSlug},
  };

  Future<void> _clearSavedSession(SharedPreferences preferences) async {
    await preferences.remove(_tokenKey);
    await preferences.remove(_userKey);
    token = null;
    user = null;
  }
}
