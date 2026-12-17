part of '../main.dart';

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
    this.contactPhone,
  });

  final String id;
  final String name;
  final String address;
  final double? latitude;
  final double? longitude;
  final bool isActive;
  final String? description;
  final int? capacity;
  final int? currentOccupancy;
  final String? contactPerson;
  final String? contactPhone;

  LatLng? get point {
    final lat = latitude;
    final lng = longitude;
    if (lat == null ||
        lng == null ||
        !lat.isFinite ||
        !lng.isFinite ||
        lat < -90 ||
        lat > 90 ||
        lng < -180 ||
        lng > 180) {
      return null;
    }
    return LatLng(lat, lng);
  }

  int? get remainingCapacity {
    final total = capacity;
    final occupied = currentOccupancy;
    if (total == null || occupied == null) return null;
    final remaining = total - occupied;
    return remaining < 0 ? 0 : remaining;
  }

  String get capacityStatus {
    final remaining = remainingCapacity;
    if (capacity == null) return 'Kapasitas belum diketahui';
    if (currentOccupancy == null) return 'Hunian belum diperbarui';
    if (remaining == null) return 'Kapasitas belum diketahui';
    return remaining > 0 ? 'Masih tersedia' : 'Penuh';
  }

  static EvacuationPoint? fromApiJson(Map<String, dynamic> json) {
    final latitude = double.tryParse('${json['latitude'] ?? ''}');
    final longitude = double.tryParse('${json['longitude'] ?? ''}');
    final isActive = json['is_active'] == true;
    if (!isActive ||
        latitude == null ||
        longitude == null ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return null;
    }

    int? parseInt(dynamic value) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '');
    }

    String? optionalText(dynamic value) {
      final text = value?.toString().trim();
      return text == null || text.isEmpty ? null : text;
    }

    return EvacuationPoint(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString().trim() ?? '',
      address: json['address']?.toString().trim() ?? '',
      latitude: latitude,
      longitude: longitude,
      isActive: isActive,
      description: optionalText(json['description']),
      capacity: parseInt(json['capacity']),
      currentOccupancy: parseInt(json['current_occupancy']),
      contactPerson: optionalText(json['contact_person']),
      contactPhone: optionalText(json['contact_phone']),
    );
  }
}

class EvacuationPointDistance {
  const EvacuationPointDistance({
    required this.point,
    required this.distanceMeters,
  });

  final EvacuationPoint point;
  final double distanceMeters;
}

List<EvacuationPointDistance> nearestEvacuationPoints(
  Iterable<EvacuationPoint> points,
  LatLng origin, {
  int limit = 5,
}) {
  if (limit <= 0) return const [];
  const distance = Distance(roundResult: false, calculator: Haversine());
  final results = <EvacuationPointDistance>[];
  for (final point in points) {
    final destination = point.point;
    if (!point.isActive || destination == null) continue;
    results.add(
      EvacuationPointDistance(
        point: point,
        distanceMeters: distance.as(LengthUnit.Meter, origin, destination),
      ),
    );
  }
  results.sort(
    (left, right) => left.distanceMeters.compareTo(right.distanceMeters),
  );
  return results.take(limit).toList(growable: false);
}

String formatEvacuationDistance(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
}
