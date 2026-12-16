class AdminNotification {
  const AdminNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.readAt,
    required this.createdAt,
    this.reportId,
    this.reportNumber,
  });

  final String id;
  final String type;
  final String title;
  final String message;
  final String? reportId;
  final String? reportNumber;
  final DateTime? readAt;
  final DateTime? createdAt;

  bool get isRead => readAt != null;

  factory AdminNotification.fromJson(Map<String, dynamic> json) {
    return AdminNotification(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      reportId: json['report_id']?.toString(),
      reportNumber: json['report_number']?.toString(),
      readAt: _parseDate(json['read_at']),
      createdAt: _parseDate(json['created_at']),
    );
  }

  AdminNotification copyWith({DateTime? readAt}) => AdminNotification(
    id: id,
    type: type,
    title: title,
    message: message,
    reportId: reportId,
    reportNumber: reportNumber,
    readAt: readAt ?? this.readAt,
    createdAt: createdAt,
  );

  static DateTime? _parseDate(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
}
