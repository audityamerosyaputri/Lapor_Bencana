import '../models/admin_user.dart';
import 'admin_api_client.dart';

class AdminAuthResult {
  const AdminAuthResult({required this.token, required this.user});

  final String token;
  final AdminUser user;
}

class AdminAuthService {
  AdminAuthService({AdminApiClient? api}) : _api = api ?? AdminApiClient();

  final AdminApiClient _api;

  Future<AdminAuthResult> login({
    required String email,
    required String password,
  }) async {
    final response = await _api.post(
      '/login',
      body: {'email': email, 'password': password},
    );
    final data = response['data'];
    if (data is! Map<String, dynamic> ||
        data['token'] is! String ||
        data['user'] is! Map<String, dynamic>) {
      throw const AdminApiException('Respons login tidak memiliki data sesi.');
    }
    return AdminAuthResult(
      token: data['token'] as String,
      user: AdminUser.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  Future<AdminUser> currentUser(String token) async {
    final response = await _api.get('/user', token: token);
    final data = response['data'];
    if (data is! Map<String, dynamic> ||
        data['user'] is! Map<String, dynamic>) {
      throw const AdminApiException('Respons profil tidak valid.');
    }
    return AdminUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<void> logout(String token) async {
    await _api.post('/logout', token: token);
  }

  Future<AdminUser> updateProfile({
    required String token,
    required String name,
    required String email,
    required String phone,
  }) async {
    final response = await _api.put(
      '/profile',
      token: token,
      body: {'name': name, 'email': email, 'phone': phone},
    );
    final data = response['data'];
    if (data is! Map<String, dynamic> ||
        data['user'] is! Map<String, dynamic>) {
      throw const AdminApiException('Respons perubahan profil tidak valid.');
    }
    return AdminUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<void> updatePassword({
    required String token,
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _api.put(
      '/profile/password',
      token: token,
      body: {
        'current_password': currentPassword,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
  }
}
