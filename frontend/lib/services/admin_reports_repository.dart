import '../models/admin_dashboard_data.dart';
import '../models/admin_report.dart';
import '../models/admin_report_detail.dart';
import '../models/admin_report_listing.dart';
import 'admin_api_client.dart';

class AdminReportsRepository {
  AdminReportsRepository({AdminApiClient? api})
    : _api = api ?? AdminApiClient();

  final AdminApiClient _api;
  static const _statusKeys = [
    'menunggu',
    'diverifikasi',
    'diproses',
    'selesai',
    'ditolak',
  ];

  Future<AdminDashboardData> fetchDashboardData(String token) async {
    final listing = await fetchAllReports(token);
    final counts = {for (final status in _statusKeys) status: 0};
    for (final report in listing.reports) {
      counts.update(report.status, (count) => count + 1, ifAbsent: () => 1);
    }

    return AdminDashboardData(
      totalReports: listing.total,
      statusCounts: counts,
      reports: listing.reports,
      latestReports: listing.reports.take(5).toList(growable: false),
    );
  }

  Future<AdminReportListing> fetchAllReports(String token) async {
    final firstResponse = await _api.get('/admin/reports?page=1', token: token);
    final firstPage = _parsePage(firstResponse);
    final reports = [...firstPage.reports];

    for (var start = 2; start <= firstPage.lastPage; start += 4) {
      final end = (start + 3).clamp(2, firstPage.lastPage);
      final pages = await Future.wait([
        for (var page = start; page <= end; page++)
          _api.get('/admin/reports?page=$page', token: token),
      ]);
      for (final response in pages) {
        reports.addAll(_parsePage(response).reports);
      }
    }

    return AdminReportListing(
      reports: reports,
      total: firstPage.total,
      perPage: firstPage.perPage,
      lastPage: firstPage.lastPage,
    );
  }

  Future<List<AdminAidNeed>> fetchAllAidNeeds(String token) async {
    final listing = await fetchAllReports(token);
    return listing.reports
        .expand((report) => report.needs)
        .toList(growable: false);
  }

  Future<void> createAidNeed({
    required String token,
    required int reportId,
    required Map<String, dynamic> values,
  }) async {
    await _api.post(
      '/admin/reports/$reportId/aid-needs',
      token: token,
      body: values,
    );
  }

  Future<void> updateAidNeed({
    required String token,
    required int reportId,
    required int aidNeedId,
    required Map<String, dynamic> values,
  }) async {
    await _api.put(
      '/admin/reports/$reportId/aid-needs/$aidNeedId',
      token: token,
      body: values,
    );
  }

  Future<void> updateAidNeedStatus({
    required String token,
    required int reportId,
    required int aidNeedId,
    required String status,
  }) async {
    await _api.patch(
      '/admin/reports/$reportId/aid-needs/$aidNeedId/status',
      token: token,
      body: {'status': status},
    );
  }

  Future<void> deleteAidNeed({
    required String token,
    required int reportId,
    required int aidNeedId,
  }) async {
    await _api.delete(
      '/admin/reports/$reportId/aid-needs/$aidNeedId',
      token: token,
    );
  }

  Future<AdminReportDetail> fetchReportDetail({
    required String token,
    required int reportId,
  }) async {
    final response = await _api.get('/admin/reports/$reportId', token: token);
    final rootData = response['data'];
    final report = rootData is Map<String, dynamic> ? rootData['report'] : null;
    if (report is! Map<String, dynamic>) {
      throw const AdminApiException('Struktur detail laporan tidak valid.');
    }
    return AdminReportDetail.fromJson(report);
  }

  Future<void> updateReportStatus({
    required String token,
    required int reportId,
    required String status,
    String? note,
  }) async {
    await _api.put(
      '/admin/reports/$reportId/status',
      token: token,
      body: {
        'status': status,
        if (note?.trim().isNotEmpty == true) 'note': note!.trim(),
      },
    );
  }

  Future<void> updateReportPriority({
    required String token,
    required int reportId,
    required String priority,
  }) async {
    await _api.patch(
      '/admin/reports/$reportId/priority',
      token: token,
      body: {'priority': priority},
    );
  }

  Future<List<ReportStatusHistory>> fetchReportStatuses({
    required String token,
    required int reportId,
  }) async {
    final response = await _api.get(
      '/admin/reports/$reportId/statuses',
      token: token,
    );
    final rootData = response['data'];
    final rows = rootData is Map<String, dynamic> ? rootData['statuses'] : null;
    if (rows is! List) {
      throw const AdminApiException('Struktur riwayat status tidak valid.');
    }
    final statuses = rows
        .whereType<Map<String, dynamic>>()
        .map(ReportStatusHistory.fromJson)
        .toList();
    statuses.sort((a, b) {
      final left = a.createdAt;
      final right = b.createdAt;
      if (left == null) return right == null ? 0 : -1;
      if (right == null) return 1;
      return left.compareTo(right);
    });
    return statuses;
  }

  _ReportPage _parsePage(Map<String, dynamic> response) {
    final rootData = response['data'];
    final pagination = rootData is Map<String, dynamic>
        ? rootData['reports']
        : null;
    if (pagination is! Map<String, dynamic>) {
      throw const AdminApiException('Struktur pagination laporan tidak valid.');
    }

    final rows = pagination['data'];
    if (rows is! List) {
      throw const AdminApiException('Daftar laporan pada respons tidak valid.');
    }
    final lastPage = _asInt(pagination['last_page']) ?? 1;
    final total = _asInt(pagination['total']) ?? rows.length;
    final perPage = _asInt(pagination['per_page']) ?? rows.length;

    return _ReportPage(
      reports: rows
          .whereType<Map<String, dynamic>>()
          .map(AdminReport.fromJson)
          .toList(growable: false),
      lastPage: lastPage < 1 ? 1 : lastPage,
      total: total,
      perPage: perPage < 1 ? 15 : perPage,
    );
  }

  int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    return null;
  }
}

class _ReportPage {
  const _ReportPage({
    required this.reports,
    required this.lastPage,
    required this.total,
    required this.perPage,
  });

  final List<AdminReport> reports;
  final int lastPage;
  final int total;
  final int perPage;
}
