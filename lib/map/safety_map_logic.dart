import 'dart:math' as math;

import 'evacuation_point.dart';
import 'map_models.dart';

const double _earthRadiusMeters = 6371000;

double distanceMeters(MapCoordinate from, MapCoordinate to) {
  final latitudeDelta = _radians(to.latitude - from.latitude);
  final longitudeDelta = _radians(to.longitude - from.longitude);
  final fromLatitude = _radians(from.latitude);
  final toLatitude = _radians(to.latitude);
  final haversine =
      math.pow(math.sin(latitudeDelta / 2), 2) +
      math.cos(fromLatitude) *
          math.cos(toLatitude) *
          math.pow(math.sin(longitudeDelta / 2), 2);
  final bounded = haversine.clamp(0.0, 1.0);
  return 2 * _earthRadiusMeters * math.asin(math.sqrt(bounded));
}

List<EvacuationPoint> sortEvacuationPointsByDistance(
  Iterable<EvacuationPoint> points,
  MapCoordinate from, {
  int limit = 5,
}) {
  final sorted =
      points
          .where((point) => point.isActive)
          .map(
            (point) => (
              point: point,
              distance: distanceMeters(from, point.coordinate),
            ),
          )
          .toList()
        ..sort((a, b) {
          final distanceOrder = a.distance.compareTo(b.distance);
          return distanceOrder != 0
              ? distanceOrder
              : a.point.name.toLowerCase().compareTo(
                  b.point.name.toLowerCase(),
                );
        });
  return sorted.take(limit).map((entry) => entry.point).toList(growable: false);
}

int? remainingCapacity(EvacuationPoint point) {
  final capacity = point.capacity;
  final occupancy = point.currentOccupancy;
  if (capacity == null || occupancy == null) return null;
  return math.max(0, capacity - occupancy);
}

bool? isEvacuationPointFull(EvacuationPoint point) {
  final capacity = point.capacity;
  final occupancy = point.currentOccupancy;
  if (capacity == null || occupancy == null) return null;
  return occupancy >= capacity;
}

String formatDistance(double meters) {
  if (meters < 1000) return '${meters.round()} meter';
  final kilometers = meters / 1000;
  return '${kilometers.toStringAsFixed(kilometers < 10 ? 1 : 0)} km';
}

double _radians(double degrees) => degrees * math.pi / 180;
