class AdminAuditLog {
  const AdminAuditLog({
    required this.id,
    required this.action,
    required this.auditableType,
    required this.auditableId,
    required this.description,
    required this.createdAt,
    this.userId,
    this.adminName,
    this.adminEmail,
    this.oldValues,
    this.newValues,
  });

  final int id;
  final String action;
  final String auditableType;
  final String auditableId;
  final String description;
  final DateTime? createdAt;
  final int? userId;
  final String? adminName;
  final String? adminEmail;
  final Map<String, dynamic>? oldValues;
  final Map<String, dynamic>? newValues;

  factory AdminAuditLog.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    final oldValues = json['old_values'];
    final newValues = json['new_values'];
    return AdminAuditLog(
      id: _asInt(json['id']) ?? 0,
      userId: _asInt(json['user_id']),
      adminName: user is Map<String, dynamic> ? user['name'] as String? : null,
      adminEmail: user is Map<String, dynamic>
          ? user['email'] as String?
          : null,
      action: json['action'] as String? ?? '',
      auditableType: json['auditable_type'] as String? ?? '',
      auditableId: json['auditable_id']?.toString() ?? '',
      description: json['description'] as String? ?? '',
      oldValues: oldValues is Map<String, dynamic> ? oldValues : null,
      newValues: newValues is Map<String, dynamic> ? newValues : null,
      createdAt: json['created_at'] is String
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }
}

class AdminAuditLogListing {
  const AdminAuditLogListing({
    required this.logs,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
    required this.from,
    required this.to,
  });

  final List<AdminAuditLog> logs;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;
  final int? from;
  final int? to;
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}
