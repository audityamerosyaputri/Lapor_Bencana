import '../models/admin_audit_log.dart';
import 'admin_api_client.dart';

class AdminAuditLogsRepository {
  AdminAuditLogsRepository({AdminApiClient? api})
    : _api = api ?? AdminApiClient();

  final AdminApiClient _api;

  Future<AdminAuditLogListing> fetchAuditLogs({
    required String token,
    required int page,
    String? action,
    int? userId,
    String? auditableType,
    int perPage = 20,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (action != null && action.isNotEmpty) 'action': action,
      if (userId != null) 'user_id': '$userId',
      if (auditableType != null && auditableType.isNotEmpty)
        'auditable_type': auditableType,
    };
    final response = await _api.get(
      '/admin/audit-logs?${Uri(queryParameters: query).query}',
      token: token,
    );
    final data = response['data'];
    final paginator = data is Map<String, dynamic> ? data['audit_logs'] : null;
    if (paginator is! Map<String, dynamic> || paginator['data'] is! List) {
      throw const AdminApiException('Struktur response audit log tidak valid.');
    }
    final logs = (paginator['data'] as List)
        .whereType<Map<String, dynamic>>()
        .map(AdminAuditLog.fromJson)
        .toList(growable: false);
    return AdminAuditLogListing(
      logs: logs,
      currentPage: _asInt(paginator['current_page']) ?? page,
      lastPage: _asInt(paginator['last_page']) ?? 1,
      perPage: _asInt(paginator['per_page']) ?? perPage,
      total: _asInt(paginator['total']) ?? logs.length,
      from: _asInt(paginator['from']),
      to: _asInt(paginator['to']),
    );
  }

  int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}
