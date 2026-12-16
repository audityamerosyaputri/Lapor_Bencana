import 'package:flutter_test/flutter_test.dart';
import 'package:lapor_bencana/map/evacuation_point.dart';
import 'package:lapor_bencana/map/map_models.dart';
import 'package:lapor_bencana/map/safety_map_logic.dart';

EvacuationPoint _point({
  required String id,
  required String name,
  required double latitude,
  int? capacity,
  int? occupancy,
}) => EvacuationPoint(
  id: id,
  name: name,
  address: 'Alamat $name',
  latitude: latitude,
  longitude: 100,
  isActive: true,
  capacity: capacity,
  currentOccupancy: occupancy,
);

void main() {
  test('titik evakuasi diurutkan berdasarkan jarak', () {
    final points = [
      _point(id: 'far', name: 'Jauh', latitude: 1),
      _point(id: 'near', name: 'Dekat', latitude: 0.1),
      _point(id: 'middle', name: 'Sedang', latitude: 0.5),
    ];

    final sorted = sortEvacuationPointsByDistance(
      points,
      const MapCoordinate(0, 100),
    );

    expect(sorted.map((point) => point.id), ['near', 'middle', 'far']);
  });

  test('capacity null tidak menghasilkan sisa kapasitas atau status penuh', () {
    final point = _point(
      id: 'unknown-capacity',
      name: 'Posko',
      latitude: 0,
      occupancy: 5,
    );

    expect(remainingCapacity(point), isNull);
    expect(isEvacuationPointFull(point), isNull);
  });

  test('hunian di atas kapasitas tidak menghasilkan sisa negatif', () {
    final point = _point(
      id: 'over-capacity',
      name: 'Posko Penuh',
      latitude: 0,
      capacity: 10,
      occupancy: 12,
    );

    expect(remainingCapacity(point), 0);
    expect(isEvacuationPointFull(point), isTrue);
  });

  test('titik tanpa koordinat dibuang', () {
    expect(
      EvacuationPoint.tryParse({
        'id': 1,
        'name': 'Posko',
        'address': 'Alamat',
        'latitude': null,
        'longitude': '100.0',
        'is_active': true,
      }),
      isNull,
    );
  });

  test('koordinat string tidak valid dibuang', () {
    expect(
      EvacuationPoint.tryParse({
        'id': 1,
        'name': 'Posko',
        'address': 'Alamat',
        'latitude': 'bukan koordinat',
        'longitude': '100.0',
        'is_active': true,
      }),
      isNull,
    );
  });
}
