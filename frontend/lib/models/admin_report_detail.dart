import 'admin_report.dart';

typedef ReportAidNeed = AdminAidNeed;

class AdminReportDetail {
  const AdminReportDetail({
    required this.report,
    required this.title,
    required this.description,
    required this.additionalNotes,
    required this.legacyVictimCondition,
    required this.incidentDate,
    required this.latitude,
    required this.longitude,
    required this.victimConditions,
    required this.vulnerableGroups,
    required this.needs,
    required this.photos,
    required this.owner,
    required this.statusHistory,
  });

  final AdminReport report;
  final String? title;
  final String? description;
  final String? additionalNotes;
  final String? legacyVictimCondition;
  final DateTime? incidentDate;
  final double? latitude;
  final double? longitude;
  final List<ReportVictimCondition> victimConditions;
  final List<ReportVulnerableGroup> vulnerableGroups;
  final List<ReportAidNeed> needs;
  final List<ReportPhoto> photos;
  final ReportOwner? owner;
  final List<ReportStatusHistory> statusHistory;

  factory AdminReportDetail.fromJson(Map<String, dynamic> json) {
    final category = json['category'];
    final normalized = Map<String, dynamic>.from(json);
    if (category is Map) {
      normalized['category'] = Map<String, dynamic>.from(category);
    }
    final owner = _asMap(json['owner']);
    final reportModel = AdminReport.fromJson(normalized);
    return AdminReportDetail(
      report: reportModel,
      title: _asString(json['title']),
      description: _asString(json['description']),
      additionalNotes: _asString(json['additional_notes']),
      legacyVictimCondition: _asString(json['victim_condition']),
      incidentDate: _asDate(json['incident_date']),
      latitude: _asDouble(json['latitude']),
      longitude: _asDouble(json['longitude']),
      victimConditions: _asList(json['victim_conditions'])
          .map(ReportVictimCondition.fromJson)
          .toList(growable: false),
      vulnerableGroups: _asList(json['vulnerable_groups'])
          .map(ReportVulnerableGroup.fromJson)
          .toList(growable: false),
      needs: reportModel.needs,
      photos: _asList(json['photos'])
          .map(ReportPhoto.fromJson)
          .toList(growable: false),
      owner: owner == null ? null : ReportOwner.fromJson(owner),
      statusHistory: _asList(json['status_history'])
          .map(ReportStatusHistory.fromJson)
          .toList(growable: false),
    );
  }
}

class ReportVictimCondition {
  const ReportVictimCondition({required this.condition, required this.count});

  final String condition;
  final int? count;

  factory ReportVictimCondition.fromJson(Map<String, dynamic> json) =>
      ReportVictimCondition(
        condition: _asString(json['condition']) ?? '-',
        count: _asInt(json['count']),
      );
}

class ReportVulnerableGroup {
  const ReportVulnerableGroup({required this.group, required this.count});

  final String group;
  final int? count;

  factory ReportVulnerableGroup.fromJson(Map<String, dynamic> json) =>
      ReportVulnerableGroup(
        group: _asString(json['group']) ?? '-',
        count: _asInt(json['count']),
      );
}

class ReportPhoto {
  const ReportPhoto({required this.url, required this.originalName});

  final String? url;
  final String? originalName;

  factory ReportPhoto.fromJson(Map<String, dynamic> json) => ReportPhoto(
    url: _asString(json['url']),
    originalName: _asString(json['original_name']),
  );
}

class ReportOwner {
  const ReportOwner({
    required this.name,
    required this.email,
    required this.phone,
  });

  final String? name;
  final String? email;
  final String? phone;

  factory ReportOwner.fromJson(Map<String, dynamic> json) => ReportOwner(
    name: _asString(json['name']),
    email: _asString(json['email']),
    phone: _asString(json['phone']),
  );
}

class ReportStatusHistory {
  const ReportStatusHistory({
    required this.status,
    required this.note,
    required this.createdAt,
    required this.changedByName,
  });

  final String? status;
  final String? note;
  final DateTime? createdAt;
  final String? changedByName;

  factory ReportStatusHistory.fromJson(Map<String, dynamic> json) {
    final changedBy = _asMap(json['changed_by']);
    return ReportStatusHistory(
      status: _asString(json['status']),
      note: _asString(json['note']),
      createdAt: _asDate(json['created_at']),
      changedByName: _asString(changedBy?['name']),
    );
  }
}

Map<String, dynamic>? _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

List<Map<String, dynamic>> _asList(dynamic value) {
  if (value is! List) return const [];
  return value.map(_asMap).whereType<Map<String, dynamic>>().toList();
}

String? _asString(dynamic value) => value is String ? value : null;

int? _asInt(dynamic value) => value is int ? value : int.tryParse('$value');

num? _asNum(dynamic value) => value is num ? value : num.tryParse('$value');

double? _asDouble(dynamic value) => _asNum(value)?.toDouble();

DateTime? _asDate(dynamic value) =>
    value is String ? DateTime.tryParse(value) : null;
