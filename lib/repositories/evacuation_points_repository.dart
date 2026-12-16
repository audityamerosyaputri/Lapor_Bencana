import '../api_config.dart';
import '../map/evacuation_point.dart';
import '../services/api_client.dart';

class EvacuationPointsRepository {
  EvacuationPointsRepository({ApiClient? client})
    : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<EvacuationPoint>> fetchAllPublicPoints() async {
    final points = <EvacuationPoint>[];
    var path = '/evacuation-points?per_page=100';

    for (var page = 0; page < 10; page++) {
      final response = await _client.get(path);
      Map<String, dynamic> body;
      try {
        body = ApiClient.decodeObject(response);
      } on ApiException {
        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw ApiException(
            'Titik evakuasi tidak dapat dimuat.',
            statusCode: response.statusCode,
          );
        }
        rethrow;
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          ApiClient.messageFrom(body, 'Titik evakuasi tidak dapat dimuat.'),
          statusCode: response.statusCode,
          body: body,
        );
      }
      final rootData = body['data'];
      final pageData = rootData is Map ? rootData['evacuation_points'] : null;
      if (pageData is! Map || pageData['data'] is! List) {
        throw const ApiException(
          'Format response titik evakuasi tidak sesuai dengan API.',
        );
      }
      for (final rawPoint in pageData['data'] as List) {
        final point = EvacuationPoint.tryParse(rawPoint);
        if (point != null && point.isActive) points.add(point);
      }

      final nextPageUrl = pageData['next_page_url'];
      if (nextPageUrl == null ||
          nextPageUrl is String && nextPageUrl.trim().isEmpty) {
        return List.unmodifiable(points);
      }
      if (nextPageUrl is! String) {
        throw const ApiException(
          'Format pagination titik evakuasi tidak valid.',
        );
      }
      path = _relativeNextPagePath(nextPageUrl);
    }
    return List.unmodifiable(points);
  }

  String _relativeNextPagePath(String value) {
    final next = Uri.tryParse(value);
    final base = Uri.tryParse(ApiConfig.baseUrl);
    if (next == null || base == null || !next.hasScheme) {
      throw const ApiException('URL pagination titik evakuasi tidak valid.');
    }
    final expectedPath = '${base.path}/evacuation-points'.replaceAll('//', '/');
    if (next.origin != base.origin || next.path != expectedPath) {
      throw const ApiException(
        'URL pagination titik evakuasi tidak sesuai dengan API.',
      );
    }
    final query = next.hasQuery ? '?${next.query}' : '';
    return '/evacuation-points$query';
  }
}
