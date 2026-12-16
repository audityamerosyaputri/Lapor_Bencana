class ReportVictimCondition {
  const ReportVictimCondition({required this.condition, required this.count});

  final String condition;
  final int count;

  factory ReportVictimCondition.fromJson(Map<String, dynamic> json) {
    return ReportVictimCondition(
      condition: _asString(json['condition']) ?? '',
      count: _asInt(json['count']) ?? 0,
    );
  }
}

class ReportVulnerableGroup {
  const ReportVulnerableGroup({required this.group, required this.count});

  final String group;
  final int count;

  factory ReportVulnerableGroup.fromJson(Map<String, dynamic> json) {
    return ReportVulnerableGroup(
      group: _asString(json['group']) ?? '',
      count: _asInt(json['count']) ?? 0,
    );
  }
}

class ReportNeed {
  const ReportNeed({
    this.id,
    required this.itemName,
    this.description,
    this.quantity,
    this.unit,
    this.status,
  });

  final int? id;
  final String itemName;
  final String? description;
  final int? quantity;
  final String? unit;
  final String? status;

  factory ReportNeed.fromJson(Map<String, dynamic> json) => ReportNeed(
    id: _asInt(json['id']),
    itemName: _asString(json['item_name']) ?? '',
    description: _asString(json['description']),
    quantity: _asInt(json['quantity']),
    unit: _asString(json['unit']),
    status: _asString(json['status']),
  );
}

class Report {
  const Report({
    this.id,
    this.reportNumber,
    this.title,
    this.description,
    this.additionalNotes,
    this.victimCount,
    this.victimCondition,
    this.victimConditions = const [],
    this.vulnerableGroups = const [],
    this.needs = const [],
    this.needDetails = const [],
    this.locationAddress,
    this.latitude,
    this.longitude,
    this.incidentDate,
    this.status,
    this.category,
    this.photos = const [],
    this.latestStatus,
    this.statusHistory = const [],
    this.createdAt,
  });

  final int? id;
  final String? reportNumber;
  final String? title;
  final String? description;
  final String? additionalNotes;
  final int? victimCount;
  final String? victimCondition;
  final List<ReportVictimCondition> victimConditions;
  final List<ReportVulnerableGroup> vulnerableGroups;
  final List<String> needs;
  final List<ReportNeed> needDetails;
  final String? locationAddress;
  final double? latitude;
  final double? longitude;
  final DateTime? incidentDate;
  final String? status;
  final ReportCategory? category;
  final List<ReportPhoto> photos;
  final ReportStatus? latestStatus;
  final List<ReportStatus> statusHistory;
  final DateTime? createdAt;

  factory Report.fromJson(Map<String, dynamic> json) => Report(
    id: _asInt(json['id']),
    reportNumber: _asString(json['report_number']),
    title: _asString(json['title']),
    description: _asString(json['description']),
    additionalNotes: _asString(json['additional_notes']),
    victimCount: _asInt(json['victim_count']),
    victimCondition: _asString(json['victim_condition']),
    victimConditions: _asList(json['victim_conditions'])
        .map(ReportVictimCondition.fromJson)
        .toList(growable: false),
    vulnerableGroups: _asList(json['vulnerable_groups'])
        .map(ReportVulnerableGroup.fromJson)
        .toList(growable: false),
    needs: _asNeedNames(json['needs']),
    needDetails: _asNeedDetails(json['needs']),
    locationAddress: _asString(json['location_address']),
    latitude: _asDouble(json['latitude']),
    longitude: _asDouble(json['longitude']),
    incidentDate: _asDateTime(json['incident_date']),
    status: _asString(json['status']),
    category: _asMap(json['category']) == null
        ? null
        : ReportCategory.fromJson(_asMap(json['category'])!),
    photos: _asList(json['photos'])
        .map((value) => ReportPhoto.fromJson(value))
        .toList(growable: false),
    latestStatus: _asMap(json['latest_status']) == null
        ? null
        : ReportStatus.fromJson(_asMap(json['latest_status'])!),
    statusHistory: _asList(json['status_history'])
        .map(ReportStatus.fromJson)
        .toList(growable: false),
    createdAt: _asDateTime(json['created_at']),
  );
}

class ReportCategory {
  const ReportCategory({
    this.id,
    this.name,
    this.slug,
    this.description,
    this.isActive,
  });

  final int? id;
  final String? name;
  final String? slug;
  final String? description;
  final bool? isActive;

  factory ReportCategory.fromJson(Map<String, dynamic> json) => ReportCategory(
    id: _asInt(json['id']),
    name: _asString(json['name']),
    slug: _asString(json['slug']),
    description: _asString(json['description']),
    isActive: json['is_active'] as bool?,
  );
}

class ReportPhoto {
  const ReportPhoto({this.id, this.originalName, this.path, this.url});

  final int? id;
  final String? originalName;
  final String? path;
  final String? url;

  factory ReportPhoto.fromJson(Map<String, dynamic> json) => ReportPhoto(
    id: _asInt(json['id']),
    originalName: _asString(json['original_name']),
    path: _asString(json['path']),
    url: _asString(json['url']),
  );
}

class ReportStatus {
  const ReportStatus({
    this.id,
    this.reportId,
    this.changedBy,
    this.status,
    this.note,
    this.createdAt,
  });

  final int? id;
  final int? reportId;
  final int? changedBy;
  final String? status;
  final String? note;
  final DateTime? createdAt;

  factory ReportStatus.fromJson(Map<String, dynamic> json) => ReportStatus(
    id: _asInt(json['id']),
    reportId: _asInt(json['report_id']),
    changedBy: _asInt(json['changed_by']),
    status: _asString(json['status']),
    note: _asString(json['note']),
    createdAt: _asDateTime(json['created_at']),
  );
}

String? _asString(Object? value) => value is String ? value : value?.toString();

int? _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

double? _asDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '');
}

DateTime? _asDateTime(Object? value) {
  if (value is DateTime) return value;
  return DateTime.tryParse(value?.toString() ?? '');
}

Map<String, dynamic>? _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

List<Map<String, dynamic>> _asList(Object? value) {
  if (value is! List) return const [];
  return value.map(_asMap).whereType<Map<String, dynamic>>().toList();
}

List<String> _asNeedNames(Object? value) {
  if (value is! List) return const [];
  return value
      .map((item) {
        if (item is String) return item;
        final map = _asMap(item);
        return _asString(map?['item_name']);
      })
      .whereType<String>()
      .where((name) => name.trim().isNotEmpty)
      .toList(growable: false);
}

List<ReportNeed> _asNeedDetails(Object? value) => _asList(value)
    .map(ReportNeed.fromJson)
    .where((need) => need.itemName.trim().isNotEmpty)
    .toList(growable: false);
