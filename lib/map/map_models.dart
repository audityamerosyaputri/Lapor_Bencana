import 'package:flutter/material.dart';

@immutable
class MapCoordinate {
  const MapCoordinate(this.latitude, this.longitude);

  final double latitude;
  final double longitude;
}

@immutable
class MapAidNeed {
  const MapAidNeed({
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
}

@immutable
class DisasterMapReport {
  const DisasterMapReport({
    required this.id,
    required this.hazard,
    required this.location,
    this.coordinate,
    this.isSimulation = true,
    required this.victimCount,
    required this.date,
    required this.status,
    required this.imageAsset,
    this.imageUrl,
    this.needs = const [],
    this.markerIconOverride,
  });

  final String id;
  final String hazard;
  final String location;
  final MapCoordinate? coordinate;
  final bool isSimulation;
  final int victimCount;
  final String date;
  final String status;
  final String imageAsset;
  final String? imageUrl;
  final List<MapAidNeed> needs;
  final IconData? markerIconOverride;

  Color get markerColor => switch (hazard) {
    'Banjir' => const Color(0xFF1768C1),
    'Tanah Longsor' => const Color(0xFFB76A13),
    'Gempa' => const Color(0xFF7D4BA5),
    'Kebakaran' => const Color(0xFFD84B36),
    'Angin Kencang' => const Color(0xFF168341),
    _ => const Color(0xFF52677F),
  };

  IconData get markerIcon => markerIconOverride ?? switch (hazard) {
    'Banjir' => Icons.water,
    'Tanah Longsor' => Icons.terrain,
    'Gempa' => Icons.vibration,
    'Kebakaran' => Icons.local_fire_department,
    'Angin Kencang' => Icons.air,
    _ => Icons.warning_amber,
  };
}

/// Contoh lokal yang jelas ditandai sebagai simulasi sampai API Laravel tersedia.
abstract final class ReportMapDataSource {
  static const isSimulation = true;

  static const reports = <DisasterMapReport>[
    DisasterMapReport(
      id: 'sample-flood-01',
      hazard: 'Banjir',
      location: 'Contoh lokasi, Kota Padang',
      coordinate: MapCoordinate(-0.9471, 100.4172),
      victimCount: 5,
      date: '08 Sep 2026',
      status: 'Diproses',
      imageAsset: 'assets/home_flood.png',
    ),
    DisasterMapReport(
      id: 'sample-landslide-02',
      hazard: 'Tanah Longsor',
      location: 'Contoh lokasi, Kota Padang',
      coordinate: MapCoordinate(-0.9234, 100.3618),
      victimCount: 3,
      date: '02 Sep 2026',
      status: 'Selesai',
      imageAsset: 'assets/home_landslide.png',
    ),
  ];
}
