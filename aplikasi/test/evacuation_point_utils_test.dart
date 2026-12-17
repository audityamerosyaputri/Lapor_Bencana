import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:lapor_bencana_app/main.dart';

EvacuationPoint _point(
  String name, {
  double? latitude,
  double? longitude,
  int? capacity,
  int? occupancy,
  bool active = true,
}) => EvacuationPoint(
  id: name,
  name: name,
  address: '',
  latitude: latitude,
  longitude: longitude,
  capacity: capacity,
  currentOccupancy: occupancy,
  isActive: active,
);

void main() {
  test('titik diurutkan dari jarak terdekat dan dibatasi lima', () {
    final points = [
      _point('Jauh', latitude: 0, longitude: .05),
      _point('Dekat', latitude: 0, longitude: .01),
      _point('Sedang', latitude: 0, longitude: .02),
      _point('P4', latitude: 0, longitude: .03),
      _point('P5', latitude: 0, longitude: .04),
      _point('P6', latitude: 0, longitude: .06),
    ];

    final nearest = nearestEvacuationPoints(points, const LatLng(0, 0));

    expect(nearest.map((item) => item.point.name).toList(), [
      'Dekat',
      'Sedang',
      'P4',
      'P5',
      'Jauh',
    ]);
  });

  test('sisa kapasitas tidak ditampilkan jika salah satu nilai kosong', () {
    final missingCapacity = _point(
      'Tanpa kapasitas',
      capacity: null,
      occupancy: 3,
    );
    final missingOccupancy = _point(
      'Tanpa hunian',
      capacity: 10,
      occupancy: null,
    );

    expect(missingCapacity.remainingCapacity, isNull);
    expect(missingCapacity.capacityStatus, 'Kapasitas belum diketahui');
    expect(missingOccupancy.remainingCapacity, isNull);
    expect(missingOccupancy.capacityStatus, 'Hunian belum diperbarui');
  });

  test('hunian melebihi kapasitas menjadi penuh tanpa sisa negatif', () {
    final point = _point('Melebihi kapasitas', capacity: 10, occupancy: 12);

    expect(point.remainingCapacity, 0);
    expect(point.capacityStatus, 'Penuh');
  });

  test('titik tanpa koordinat atau tidak aktif dibuang', () {
    final points = [
      _point('Valid', latitude: 0, longitude: .01),
      _point('Tanpa latitude', latitude: null, longitude: .02),
      _point('Tanpa longitude', latitude: .02, longitude: null),
      _point('Nonaktif', latitude: 0, longitude: .03, active: false),
    ];

    final nearest = nearestEvacuationPoints(points, const LatLng(0, 0));

    expect(nearest.map((item) => item.point.name), ['Valid']);
  });

  test(
    'API coordinates sebagai string diparse dan koordinat salah dibuang',
    () {
      final valid = EvacuationPoint.fromApiJson({
        'id': 1,
        'name': 'Posko',
        'address': 'Alamat',
        'latitude': '-0.8970000',
        'longitude': '100.1230000',
        'is_active': true,
      });
      final invalid = EvacuationPoint.fromApiJson({
        'name': 'Tidak valid',
        'latitude': 'bukan angka',
        'longitude': '100.123',
        'is_active': true,
      });

      expect(valid?.latitude, -0.897);
      expect(valid?.longitude, 100.123);
      expect(invalid, isNull);
    },
  );
}
