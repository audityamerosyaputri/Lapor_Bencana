import '../models/admin_managed_user.dart';
import '../models/admin_managed_user_listing.dart';
import 'admin_api_client.dart';

class AdminUsersRepository {
  AdminUsersRepository({AdminApiClient? api}) : _api = api ?? AdminApiClient();

  final AdminApiClient _api;

  Future<AdminManagedUserListing> fetchUsers({
    required String token,
    required int page,
    required String search,
    String? roleId,
    String? activeFilter,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'per_page': '15',
      if (search.trim().isNotEmpty) ...{'search': search.trim()},
      if (roleId != null) ...{'role_id': roleId},
      if (activeFilter != null) ...{'is_active': activeFilter},
    };
    final response = await _api.get(
      '/admin/users?${Uri(queryParameters: query).query}',
      token: token,
    );
    final data = response['data'];
    final paginator = data is Map<String, dynamic> ? data['users'] : null;
    if (paginator is! Map<String, dynamic>) {
      throw const AdminApiException('Struktur daftar pengguna tidak valid.');
    }
    return AdminManagedUserListing.fromJson(paginator);
  }

  Future<List<AdminManagedUser>> fetchAllUsers(String token) async {
    const perPage = 100;
    final first = await _fetchPage(token, 1, perPage);
    final users = [...first.users];
    for (var page = 2; page <= first.lastPage; page++) {
      final listing = await _fetchPage(token, page, perPage);
      users.addAll(listing.users);
    }
    return users;
  }

  Future<AdminManagedUserListing> _fetchPage(
    String token,
    int page,
    int perPage,
  ) async {
    final response = await _api.get(
      '/admin/users?${Uri(queryParameters: {'page': '$page', 'per_page': '$perPage'}).query}',
      token: token,
    );
    final data = response['data'];
    final paginator = data is Map<String, dynamic> ? data['users'] : null;
    if (paginator is! Map<String, dynamic>) {
      throw const AdminApiException('Struktur daftar pengguna tidak valid.');
    }
    return AdminManagedUserListing.fromJson(paginator);
  }

  Future<AdminManagedUser> fetchUser({
    required String token,
    required int id,
  }) async {
    final response = await _api.get('/admin/users/$id', token: token);
    final data = response['data'];
    final user = data is Map<String, dynamic> ? data['user'] : null;
    if (user is! Map<String, dynamic>) {
      throw const AdminApiException('Struktur detail pengguna tidak valid.');
    }
    return AdminManagedUser.fromJson(user);
  }

  Future<AdminManagedUser> updateUser({
    required String token,
    required int id,
    required Map<String, dynamic> values,
  }) async {
    final response = await _api.put(
      '/admin/users/$id',
      token: token,
      body: values,
    );
    return _userFromResponse(response);
  }

  Future<AdminManagedUser> updateStatus({
    required String token,
    required int id,
    required bool isActive,
  }) async {
    final response = await _api.patch(
      '/admin/users/$id/status',
      token: token,
      body: {'is_active': isActive},
    );
    return _userFromResponse(response);
  }

  Future<void> resetPassword({
    required String token,
    required int id,
    required String password,
    required String confirmation,
  }) async {
    await _api.put(
      '/admin/users/$id/password',
      token: token,
      body: {'password': password, 'password_confirmation': confirmation},
    );
  }

  AdminManagedUser _userFromResponse(Map<String, dynamic> response) {
    final data = response['data'];
    final user = data is Map<String, dynamic> ? data['user'] : null;
    if (user is! Map<String, dynamic>) {
      throw const AdminApiException('Struktur respons pengguna tidak valid.');
    }
    return AdminManagedUser.fromJson(user);
  }
}
