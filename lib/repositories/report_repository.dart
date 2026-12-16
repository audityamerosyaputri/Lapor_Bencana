import '../auth_state.dart';
import '../map/map_models.dart';
import '../models/report.dart';
import '../services/api_client.dart';

class ReportRepository {
  ReportRepository({ApiClient? client})
    : _client = client ?? ApiClient(onUnauthorized: AuthState.instance.clearLocalSession);

  final ApiClient _client;

  String _token() {
    final token = AuthState.instance.token;
    if (token == null || token.isEmpty) {
      throw const ApiException('Sesi login tidak tersedia.');
    }
    return token;
  }

  Future<ReportPage> fetchReports({int page = 1}) async {
    final response = await _client.get('/reports?page=$page', token: _token());
    final body = _body(response, 'Daftar laporan tidak dapat dimuat.');
    final data = body['data'];
    final pageData = data is Map ? data['reports'] : null;
    if (pageData is! Map) throw const ApiException('Format daftar laporan tidak valid.');
    return ReportPage.fromJson(Map<String, dynamic>.from(pageData));
  }

  Future<ReportPage> fetchPublicReports({int page = 1}) async {
    final response = await _client.get(
      '/public-reports?page=$page',
      token: _token(),
    );
    final body = _body(response, 'Laporan publik tidak dapat dimuat.');
    final data = body['data'];
    final pageData = data is Map ? data['reports'] : null;
    if (pageData is! Map) {
      throw const ApiException('Format laporan publik tidak valid.');
    }

    final pageResult = ReportPage.fromJson(Map<String, dynamic>.from(pageData));
    final visibleReports = pageResult.items
        .where(
          (report) => const {
            'menunggu',
            'diverifikasi',
            'diproses',
            'selesai',
          }.contains(
            report.status,
          ),
        )
        .toList()
      ..sort((first, second) {
        final firstDate = first.createdAt;
        final secondDate = second.createdAt;
        if (firstDate == null && secondDate == null) return 0;
        if (firstDate == null) return 1;
        if (secondDate == null) return -1;
        return secondDate.compareTo(firstDate);
      });

    return ReportPage(
      items: visibleReports,
      currentPage: pageResult.currentPage,
      lastPage: pageResult.lastPage,
      total: pageResult.total,
    );
  }

  Future<Report> fetchReport(int reportId) async {
    final response = await _client.get('/reports/$reportId', token: _token());
    final body = _body(response, 'Detail laporan tidak dapat dimuat.');
    final data = body['data'];
    final report = data is Map ? data['report'] : null;
    if (report is! Map) throw const ApiException('Format detail laporan tidak valid.');
    return Report.fromJson(Map<String, dynamic>.from(report));
  }

  Future<AidNeedsPage> fetchAidNeeds(int reportId, {int page = 1}) async {
    final response = await _client.get(
      '/reports/$reportId/aid-needs?page=$page',
      token: _token(),
    );
    final body = _body(response, 'Kebutuhan laporan tidak dapat dimuat.');
    final data = body['data'];
    final pageData = data is Map ? data['aid_needs'] : null;
    if (pageData is! Map) throw const ApiException('Format kebutuhan laporan tidak valid.');
    return AidNeedsPage.fromJson(Map<String, dynamic>.from(pageData));
  }

  Future<EvacuationPointsPage> fetchEvacuationPoints({String? search}) async {
    final query = search == null || search.trim().isEmpty
        ? ''
        : '?search=${Uri.encodeQueryComponent(search.trim())}';
    final response = await _client.get('/evacuation-points$query', token: _token());
    final body = _body(response, 'Titik evakuasi tidak dapat dimuat.');
    final data = body['data'];
    final pageData = data is Map ? data['evacuation_points'] : null;
    if (pageData is! Map) throw const ApiException('Format titik evakuasi tidak valid.');
    return EvacuationPointsPage.fromJson(Map<String, dynamic>.from(pageData));
  }

  Map<String, dynamic> _body(dynamic response, String fallback) {
    final body = ApiClient.decodeObject(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        ApiClient.messageFrom(body, fallback),
        statusCode: response.statusCode,
        body: body,
      );
    }
    return body;
  }
}

class ReportPage {
  const ReportPage({required this.items, this.currentPage, this.lastPage, this.total});
  final List<Report> items;
  final int? currentPage;
  final int? lastPage;
  final int? total;

  factory ReportPage.fromJson(Map<String, dynamic> json) => ReportPage(
    items: _maps(json['data']).map(Report.fromJson).toList(growable: false),
    currentPage: _int(json['current_page']),
    lastPage: _int(json['last_page']),
    total: _int(json['total']),
  );
}

class AidNeedsPage {
  const AidNeedsPage({required this.items, this.currentPage, this.lastPage, this.total});
  final List<Map<String, dynamic>> items;
  final int? currentPage;
  final int? lastPage;
  final int? total;

  factory AidNeedsPage.fromJson(Map<String, dynamic> json) => AidNeedsPage(
    items: _maps(json['data']),
    currentPage: _int(json['current_page']),
    lastPage: _int(json['last_page']),
    total: _int(json['total']),
  );
}

class EvacuationPointsPage {
  const EvacuationPointsPage({required this.items, this.currentPage, this.lastPage, this.total});
  final List<Map<String, dynamic>> items;
  final int? currentPage;
  final int? lastPage;
  final int? total;

  factory EvacuationPointsPage.fromJson(Map<String, dynamic> json) => EvacuationPointsPage(
    items: _maps(json['data']),
    currentPage: _int(json['current_page']),
    lastPage: _int(json['last_page']),
    total: _int(json['total']),
  );
}

DisasterMapReport serverReportToMapReport(Report report) {
  final imageUrl = report.photos.isEmpty ? null : report.photos.first.url;
  return DisasterMapReport(
  id: '${report.id ?? report.reportNumber ?? ''}',
  hazard: report.category?.name ?? 'Bencana',
  location: report.locationAddress ?? 'Lokasi tidak tersedia',
  coordinate: report.latitude != null && report.longitude != null
      ? MapCoordinate(report.latitude!, report.longitude!)
      : null,
  isSimulation: false,
  victimCount: report.victimCount ?? 0,
  date: report.createdAt?.toIso8601String() ?? '',
  status: report.status ?? 'menunggu',
    imageAsset: '',
    imageUrl: imageUrl,
    needs: [
      for (final need in report.needDetails)
        MapAidNeed(
          id: need.id,
          itemName: need.itemName,
          description: need.description,
          quantity: need.quantity,
          unit: need.unit,
          status: need.status,
        ),
    ],
  );
}

List<Map<String, dynamic>> _maps(Object? value) => value is List
    ? value.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList()
    : const [];

int? _int(Object? value) => value is num ? value.toInt() : int.tryParse('$value');
