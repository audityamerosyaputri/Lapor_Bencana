class AdminEvacuationPoint {
  const AdminEvacuationPoint({
    required this.id,
    required this.name,
    required this.description,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.capacity,
    required this.currentOccupancy,
    required this.contactPerson,
    required this.contactPhone,
    required this.isActive,
  });

  final int id;
  final String name;
  final String? description;
  final String address;
  final double? latitude;
  final double? longitude;
  final int? capacity;
  final int? currentOccupancy;
  final String? contactPerson;
  final String? contactPhone;
  final bool isActive;

  factory AdminEvacuationPoint.fromJson(Map<String, dynamic> json) {
    return AdminEvacuationPoint(
      id: _asInt(json['id']) ?? 0,
      name: _asString(json['name']) ?? '-',
      description: _asString(json['description']),
      address: _asString(json['address']) ?? '-',
      latitude: _asDouble(json['latitude']),
      longitude: _asDouble(json['longitude']),
      capacity: _asInt(json['capacity']),
      currentOccupancy: _asInt(json['current_occupancy']),
      contactPerson: _asString(json['contact_person']),
      contactPhone: _asString(json['contact_phone']),
      isActive: _asBool(json['is_active']),
    );
  }
}

class AdminEvacuationPointListing {
  const AdminEvacuationPointListing({
    required this.points,
    required this.currentPage,
    required this.lastPage,
    required this.from,
    required this.to,
    required this.total,
    required this.perPage,
  });

  final List<AdminEvacuationPoint> points;
  final int currentPage;
  final int lastPage;
  final int? from;
  final int? to;
  final int total;
  final int perPage;

  factory AdminEvacuationPointListing.fromJson(Map<String, dynamic> json) {
    final rawPoints = json['data'];
    if (rawPoints is! List) {
      throw const FormatException('Daftar titik evakuasi tidak valid.');
    }
    return AdminEvacuationPointListing(
      points: rawPoints
          .whereType<Map<String, dynamic>>()
          .map(AdminEvacuationPoint.fromJson)
          .toList(growable: false),
      currentPage: _asInt(json['current_page']) ?? 1,
      lastPage: _asInt(json['last_page']) ?? 1,
      from: _asInt(json['from']),
      to: _asInt(json['to']),
      total: _asInt(json['total']) ?? rawPoints.length,
      perPage: _asInt(json['per_page']) ?? 15,
    );
  }
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

double? _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '');
}

String? _asString(dynamic value) => value is String ? value : null;

bool _asBool(dynamic value) {
  if (value is bool) return value;
  return value == 1 || value == '1' || value == 'true';
}
