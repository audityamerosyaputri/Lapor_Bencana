class AdminReport {
  const AdminReport({
    required this.id,
    required this.reportNumber,
    required this.categoryName,
    required this.locationAddress,
    required this.victimCount,
    required this.createdAt,
    required this.status,
    this.priority,
    this.latitude,
    this.longitude,
    this.needs = const [],
    this.victimConditions = const [],
  });

  final int id;
  final String reportNumber;
  final String categoryName;
  final String locationAddress;
  final int? victimCount;
  final DateTime? createdAt;
  final String status;
  final String? priority;
  final double? latitude;
  final double? longitude;
  final List<AdminAidNeed> needs;
  final List<AdminVictimCondition> victimConditions;

  factory AdminReport.fromJson(Map<String, dynamic> json) {
    final category = json['category'];
    final createdAtValue = json['created_at'];
    final rawVictimCount = json['victim_count'];
    final id = _asInt(json['id']) ?? 0;
    final reportNumber =
        _asString(json['report_number']) ?? 'Laporan #${json['id']}';
    final locationAddress =
        _asString(json['location_address']) ?? 'Lokasi tidak tersedia';
    final rawNeeds = json['needs'];
    final rawVictimConditions = json['victim_conditions'];
    return AdminReport(
      id: id,
      reportNumber: reportNumber,
      categoryName: category is Map<String, dynamic>
          ? category['name'] as String? ?? 'Kategori tidak tersedia'
          : 'Kategori tidak tersedia',
      locationAddress: locationAddress,
      victimCount: rawVictimCount is int
          ? rawVictimCount
          : int.tryParse(rawVictimCount?.toString() ?? ''),
      createdAt: createdAtValue is String
          ? DateTime.tryParse(createdAtValue)
          : null,
      status: json['status'] as String? ?? 'unknown',
      priority: _asString(json['priority']),
      latitude: _asDouble(json['latitude']),
      longitude: _asDouble(json['longitude']),
      needs: rawNeeds is List
          ? rawNeeds
                .whereType<Map<String, dynamic>>()
                .map(
                  (need) => AdminAidNeed.fromJson(
                    need,
                    fallbackReportId: id,
                    reportNumber: reportNumber,
                    locationAddress: locationAddress,
                  ),
                )
                .toList(growable: false)
          : const [],
      victimConditions: rawVictimConditions is List
          ? rawVictimConditions
                .whereType<Map<String, dynamic>>()
                .map(AdminVictimCondition.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}

class AdminVictimCondition {
  const AdminVictimCondition({required this.condition, required this.count});

  final String? condition;
  final int? count;

  factory AdminVictimCondition.fromJson(Map<String, dynamic> json) =>
      AdminVictimCondition(
        condition: _asString(json['condition']),
        count: _asInt(json['count']),
      );
}

class AdminAidNeed {
  const AdminAidNeed({
    required this.id,
    required this.reportId,
    required this.reportNumber,
    required this.locationAddress,
    required this.itemName,
    required this.description,
    required this.quantity,
    required this.unit,
    required this.status,
  });

  final int? id;
  final int? reportId;
  final String? reportNumber;
  final String? locationAddress;
  final String? itemName;
  final String? description;
  final num? quantity;
  final String? unit;
  final String? status;

  factory AdminAidNeed.fromJson(
    Map<String, dynamic> json, {
    int? fallbackReportId,
    String? reportNumber,
    String? locationAddress,
  }) => AdminAidNeed(
    id: _asInt(json['id']),
    reportId: _asInt(json['report_id']) ?? fallbackReportId,
    reportNumber: reportNumber,
    locationAddress: locationAddress,
    itemName: _asString(json['item_name']),
    description: _asString(json['description']),
    quantity: _asNum(json['quantity']),
    unit: _asString(json['unit']),
    status: _asString(json['status']),
  );
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

num? _asNum(dynamic value) {
  if (value is num) return value;
  return num.tryParse(value?.toString() ?? '');
}

double? _asDouble(dynamic value) => _asNum(value)?.toDouble();

String? _asString(dynamic value) => value is String ? value : null;
