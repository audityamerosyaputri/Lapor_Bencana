import '../map/evacuation_point_candidate.dart';
import '../services/api_client.dart';

class EvacuationPointCandidatesRepository {
  EvacuationPointCandidatesRepository({ApiClient? client})
    : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<EvacuationPointCandidatePage> fetchCandidates({
    int page = 1,
    int perPage = 20,
    String? type,
    String? sector,
    String? zone,
    String? coordinateStatus,
    String? dataStatus,
    String? operationalStatus,
  }) async {
    if (page < 1 || perPage < 1 || perPage > 100) {
      throw const ApiException('Parameter halaman kandidat tidak valid.');
    }

    final parameters = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (_hasValue(type)) 'type': type!.trim(),
      if (_hasValue(sector)) 'sector': sector!.trim(),
      if (_hasValue(zone)) 'zone': zone!.trim(),
      if (_hasValue(coordinateStatus))
        'coordinate_status': coordinateStatus!.trim(),
      if (_hasValue(dataStatus)) 'data_status': dataStatus!.trim(),
      if (_hasValue(operationalStatus))
        'operational_status': operationalStatus!.trim(),
    };
    final path =
        '/evacuation-point-candidates?${Uri(queryParameters: parameters).query}';
    final response = await _client.get(path);
    final body = _decodeResponse(
      response,
      'Daftar kandidat tidak dapat dimuat.',
    );
    final rootData = body['data'];
    final pageData = rootData is Map ? rootData['candidates'] : null;
    if (pageData is! Map) {
      throw const ApiException(
        'Format daftar kandidat tidak sesuai dengan API.',
      );
    }

    try {
      return EvacuationPointCandidatePage.fromJson(
        Map<String, dynamic>.from(pageData),
      );
    } on FormatException {
      throw const ApiException('Format pagination kandidat tidak valid.');
    }
  }

  Future<EvacuationPointCandidate> fetchCandidate(int id) async {
    if (id < 1) throw const ApiException('ID kandidat tidak valid.');

    final response = await _client.get('/evacuation-point-candidates/$id');
    final body = _decodeResponse(
      response,
      'Detail kandidat tidak dapat dimuat.',
    );
    final rootData = body['data'];
    final candidate = rootData is Map ? rootData['candidate'] : null;
    if (candidate is! Map) {
      throw const ApiException(
        'Format detail kandidat tidak sesuai dengan API.',
      );
    }

    try {
      return EvacuationPointCandidate.fromJson(
        Map<String, dynamic>.from(candidate),
      );
    } on FormatException {
      throw const ApiException('Format detail kandidat tidak valid.');
    }
  }

  Map<String, dynamic> _decodeResponse(dynamic response, String fallback) {
    final body = ApiClient.decodeObject(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        ApiClient.messageFrom(body, fallback),
        statusCode: response.statusCode,
        body: body,
      );
    }
    if (body['success'] != true) {
      throw ApiException(ApiClient.messageFrom(body, fallback));
    }
    return body;
  }

  bool _hasValue(String? value) => value != null && value.trim().isNotEmpty;
}
