import 'map_models.dart';

/// Public evacuation point returned by GET /api/evacuation-points.
class EvacuationPoint {
  const EvacuationPoint({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.isActive,
    this.description,
    this.capacity,
    this.currentOccupancy,
    this.contactPerson,
  });

  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final bool isActive;
  final String? description;
  final int? capacity;
  final int? currentOccupancy;
  final String? contactPerson;

  MapCoordinate get coordinate => MapCoordinate(latitude, longitude);

  static EvacuationPoint? tryParse(Object? value) {
    if (value is! Map) return null;
    final json = Map<String, dynamic>.from(value);
    final id = json['id'];
    final name = json['name'];
    final address = json['address'];
    final isActive = json['is_active'];
    final latitude = parseCoordinate(json['latitude']);
    final longitude = parseCoordinate(json['longitude']);
    if (id == null ||
        name is! String ||
        address is! String ||
        isActive is! bool ||
        !hasValidCoordinates(latitude, longitude)) {
      return null;
    }
    return EvacuationPoint(
      id: id.toString(),
      name: name,
      address: address,
      latitude: latitude!,
      longitude: longitude!,
      isActive: isActive,
      description: _nullableString(json['description']),
      capacity: _nullableInt(json['capacity']),
      currentOccupancy: _nullableInt(json['current_occupancy']),
      contactPerson: _nullableString(json['contact_person']),
    );
  }
}

double? parseCoordinate(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

bool hasValidCoordinates(double? latitude, double? longitude) =>
    latitude != null &&
    longitude != null &&
    latitude.isFinite &&
    longitude.isFinite &&
    latitude >= -90 &&
    latitude <= 90 &&
    longitude >= -180 &&
    longitude <= 180;

String? _nullableString(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

int? _nullableInt(Object? value) {
  if (value is int) return value;
  if (value is num && value.isFinite && value == value.roundToDouble()) {
    return value.toInt();
  }
  if (value is String) return int.tryParse(value.trim());
  return null;
}
