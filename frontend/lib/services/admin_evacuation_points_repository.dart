import '../models/admin_evacuation_point.dart';
import 'admin_api_client.dart';

class AdminEvacuationPointsRepository {
  AdminEvacuationPointsRepository({AdminApiClient? api})
    : _api = api ?? AdminApiClient();

  final AdminApiClient _api;

  Future<List<AdminEvacuationPoint>> fetchAllPoints(String token) async {
    final firstPage = await fetchPoints(
      token: token,
      page: 1,
      search: '',
      activeFilter: 'all',
    );
    final points = [...firstPage.points];
    for (var page = 2; page <= firstPage.lastPage; page++) {
      final listing = await fetchPoints(
        token: token,
        page: page,
        search: '',
        activeFilter: 'all',
      );
      points.addAll(listing.points);
    }
    return points;
  }

  Future<AdminEvacuationPointListing> fetchPoints({
    required String token,
    required int page,
    required String search,
    required String activeFilter,
  }) async {
    final query = <String, String>{
      'page': '$page',
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (activeFilter != 'all') 'is_active': activeFilter,
    };
    final response = await _api.get(
      '/admin/evacuation-points?${Uri(queryParameters: query).query}',
      token: token,
    );
    final data = response['data'];
    final pagination = data is Map<String, dynamic>
        ? data['evacuation_points']
        : null;
    if (pagination is! Map<String, dynamic>) {
      throw const AdminApiException(
        'Struktur daftar titik evakuasi tidak valid.',
      );
    }
    return AdminEvacuationPointListing.fromJson(pagination);
  }

  Future<AdminEvacuationPoint> fetchPoint({
    required String token,
    required int id,
  }) async {
    final response = await _api.get(
      '/admin/evacuation-points/$id',
      token: token,
    );
    final data = response['data'];
    final point = data is Map<String, dynamic>
        ? data['evacuation_point']
        : null;
    if (point is! Map<String, dynamic>) {
      throw const AdminApiException(
        'Struktur detail titik evakuasi tidak valid.',
      );
    }
    return AdminEvacuationPoint.fromJson(point);
  }

  Future<void> createPoint({
    required String token,
    required Map<String, dynamic> values,
  }) async {
    await _api.post('/admin/evacuation-points', token: token, body: values);
  }

  Future<void> updatePoint({
    required String token,
    required int id,
    required Map<String, dynamic> values,
  }) async {
    await _api.put('/admin/evacuation-points/$id', token: token, body: values);
  }

  Future<void> updateStatus({
    required String token,
    required int id,
    required bool isActive,
  }) async {
    await _api.patch(
      '/admin/evacuation-points/$id/status',
      token: token,
      body: {'is_active': isActive},
    );
  }
}
