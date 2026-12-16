/// Kandidat lokasi TES/TEA dari GET /api/evacuation-point-candidates.
/// Kandidat tetap terpisah dari EvacuationPoint operasional.
class EvacuationPointCandidate {
  const EvacuationPointCandidate({
    required this.id,
    required this.name,
    required this.locationType,
    required this.coordinateVerificationStatus,
    required this.dataVerificationStatus,
    required this.operationalStatus,
    this.sourceCode,
    this.sector,
    this.zone,
    this.sourceStatus,
    this.address,
    this.latitude,
    this.longitude,
    this.recommendedCapacity,
    this.actualCapacity,
    this.sourceDocument,
    this.sourcePage,
    this.notes,
  });

  final int id;
  final String? sourceCode;
  final String name;
  final String locationType;
  final String? sector;
  final String? zone;
  final String? sourceStatus;
  final String? address;
  final double? latitude;
  final double? longitude;
  final int? recommendedCapacity;
  final int? actualCapacity;
  final String coordinateVerificationStatus;
  final String dataVerificationStatus;
  final String operationalStatus;
  final String? sourceDocument;
  final String? sourcePage;
  final String? notes;

  factory EvacuationPointCandidate.fromJson(Map<String, dynamic> json) {
    final id = _integer(json['id']);
    final name = json['name'];
    final locationType = json['location_type'];
    final coordinateStatus = json['coordinate_verification_status'];
    final dataStatus = json['data_verification_status'];
    final operationalStatus = json['operational_status'];

    if (id == null ||
        name is! String ||
        locationType is! String ||
        !const {'TES', 'TEA'}.contains(locationType) ||
        coordinateStatus is! String ||
        dataStatus is! String ||
        operationalStatus is! String) {
      throw const FormatException('Format data kandidat evakuasi tidak valid.');
    }

    return EvacuationPointCandidate(
      id: id,
      sourceCode: _string(json['source_code']),
      name: name,
      locationType: locationType,
      sector: _string(json['sector']),
      zone: _string(json['zone']),
      sourceStatus: _string(json['source_status']),
      address: _string(json['address']),
      latitude: _decimal(json['latitude']),
      longitude: _decimal(json['longitude']),
      recommendedCapacity: _integer(json['recommended_capacity']),
      actualCapacity: _integer(json['actual_capacity']),
      coordinateVerificationStatus: coordinateStatus,
      dataVerificationStatus: dataStatus,
      operationalStatus: operationalStatus,
      sourceDocument: _string(json['source_document']),
      sourcePage: _string(json['source_page']),
      notes: _string(json['notes']),
    );
  }
}

class EvacuationPointCandidatePage {
  const EvacuationPointCandidatePage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  final List<EvacuationPointCandidate> items;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  factory EvacuationPointCandidatePage.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final currentPage = _integer(json['current_page']);
    final lastPage = _integer(json['last_page']);
    final perPage = _integer(json['per_page']);
    final total = _integer(json['total']);

    if (data is! List ||
        currentPage == null ||
        lastPage == null ||
        perPage == null ||
        total == null) {
      throw const FormatException(
        'Format pagination kandidat evakuasi tidak valid.',
      );
    }

    return EvacuationPointCandidatePage(
      items: data
          .map((item) {
            if (item is! Map) {
              throw const FormatException(
                'Item kandidat evakuasi tidak valid.',
              );
            }
            return EvacuationPointCandidate.fromJson(
              Map<String, dynamic>.from(item),
            );
          })
          .toList(growable: false),
      currentPage: currentPage,
      lastPage: lastPage,
      perPage: perPage,
      total: total,
    );
  }
}

String? _string(Object? value) => value is String ? value : null;

double? _decimal(Object? value) {
  if (value is num && value.isFinite) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

int? _integer(Object? value) {
  if (value is int) return value;
  if (value is num && value.isFinite && value == value.roundToDouble()) {
    return value.toInt();
  }
  if (value is String) return int.tryParse(value.trim());
  return null;
}
