// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;

import 'package:flutter/material.dart';

import 'home_page.dart' show HomeFooterScrollView;
import 'map_navigation_utils.dart';
import 'map/map_location_services.dart'
    show DeviceLocationPermissionDenied, DeviceLocationService;
import 'map/map_models.dart';
import 'map/osm_map_view.dart';
import 'widgets/app_asset_icon.dart';
import 'report_flow_page.dart' show ReportDraft, ReportNavbar, ReportStore;

const _needBlue = Color(0xFF1768C1);
const _needNavy = Color(0xFF17385D);
const _needMuted = Color(0xFF8193AA);
const _needBorder = Color(0xFFDCE5EF);

enum NeedCategory { water, food, medicine, evacuation, clothing }

extension NeedCategoryLabel on NeedCategory {
  String get label => switch (this) {
    NeedCategory.water => 'Air Bersih',
    NeedCategory.food => 'Makanan',
    NeedCategory.medicine => 'Obat-obatan',
    NeedCategory.evacuation => 'Evakuasi',
    NeedCategory.clothing => 'Pakaian',
  };

  String get iconAsset => switch (this) {
    NeedCategory.water => 'needs/air',
    NeedCategory.food => 'needs/makanan',
    NeedCategory.medicine => 'needs/obat',
    NeedCategory.evacuation => 'needs/pengungsian',
    NeedCategory.clothing => 'needs/pakaian',
  };
}

@immutable
class NeedItem {
  const NeedItem({
    required this.category,
    required this.people,
    required this.fulfilledPercent,
    required this.urgency,
  });

  final NeedCategory category;
  final int people;
  final int fulfilledPercent;
  final String urgency;

  int get remainingPercent => 100 - fulfilledPercent;
}

@immutable
class NeedRegion {
  const NeedRegion({
    required this.id,
    required this.name,
    required this.address,
    required this.coordinate,
    required this.affectedPeople,
    required this.displacedPeople,
    required this.emergencyCases,
    required this.needs,
    required this.updatedAt,
    required this.officer,
    this.isSimulation = true,
  });

  final String id;
  final String name;
  final String address;
  final MapCoordinate coordinate;
  final int affectedPeople;
  final int displacedPeople;
  final int emergencyCases;
  final List<NeedItem> needs;
  final String updatedAt;
  final String officer;
  final bool isSimulation;

  DisasterMapReport get mapMarker => DisasterMapReport(
    id: id,
    hazard: 'Banjir',
    location: '$name · titik representatif${isSimulation ? ' · SIMULASI' : ''}',
    coordinate: coordinate,
    isSimulation: isSimulation,
    victimCount: affectedPeople,
    date: updatedAt,
    status: 'Kebutuhan',
    imageAsset: 'assets/home_flood.png',
  );
}

/// Data angka menyalin contoh yang tampak di desain dan koordinatnya memakai
/// titik contoh yang sudah ada di proyek. Ini bukan laporan atau pusat wilayah
/// terverifikasi; ganti dengan API Laravel sebelum dipakai sebagai data nyata.
abstract final class NeedRegionStore {
  static const regions = <NeedRegion>[];

  static NeedRegion? byId(String? id) {
    for (final region in regions) {
      if (region.id == id) return region;
    }
    return null;
  }

  static NeedRegion? forReport(DisasterMapReport? report) {
    final coordinate = report?.coordinate;
    if (report == null) return null;
    for (final region in regions) {
      final latitudeMatches =
          coordinate != null &&
          (region.coordinate.latitude - coordinate.latitude).abs() < 0.01;
      final longitudeMatches =
          coordinate != null &&
          (region.coordinate.longitude - coordinate.longitude).abs() < 0.01;
      final city = region.address.split(',').first.trim().toLowerCase();
      final locationMatches =
          city.isNotEmpty && report.location.toLowerCase().contains(city);
      if ((latitudeMatches && longitudeMatches) || locationMatches) {
        return region;
      }
    }
    return null;
  }
}

class NeedMapArguments {
  const NeedMapArguments({required this.report});

  final DisasterMapReport report;
}

class NeedDetailArguments {
  const NeedDetailArguments({required this.report, this.regionId});

  final DisasterMapReport report;
  final String? regionId;
}

class NeedMapPage extends StatefulWidget {
  const NeedMapPage({this.initialRegionId, this.initialReport, super.key});

  final String? initialRegionId;
  final DisasterMapReport? initialReport;

  @override
  State<NeedMapPage> createState() => _NeedMapPageState();
}

class _NeedMapPageState extends State<NeedMapPage> {
  final _deviceLocationService = DeviceLocationService();
  final _mapController = OsmMapController(
    initialCenter: const MapCoordinate(-3, 118),
    initialZoom: 5,
  );
  DisasterMapReport? _selectedReport;
  String _filter = 'Semua';
  String? _selectedFacility = 'Posko GOR Padang';
  final _facilitiesKey = GlobalKey();

  static const _filters = [
    'Semua',
    'Posko',
    'Rumah Sakit',
    'BPBD',
    'Damkar',
    'Polisi',
  ];

  static const _facilitySamples = <({String category, String name})>[
    (category: 'Posko', name: 'Posko GOR Padang'),
    (category: 'Rumah Sakit', name: 'RSUD Padang'),
    (category: 'BPBD', name: 'BPBD Kota'),
    (category: 'Damkar', name: 'Pos Damkar Selatan'),
    (category: 'Rumah Sakit', name: 'Puskesmas Lapai'),
    (category: 'Posko', name: 'Basarnas Sumbar'),
  ];

  List<({String category, String name})> get _visibleFacilities =>
      _filter == 'Semua'
      ? _facilitySamples
      : _facilitySamples
            .where((facility) => facility.category == _filter)
            .toList(growable: false);

  ReportDraft? get _selectedDraft {
    final id = _selectedReport?.id;
    return id == null ? null : ReportStore.find(id);
  }

  List<String> get _selectedNeeds =>
      _selectedDraft?.needs.toList() ?? const <String>[];

  List<String> get _visibleNeeds => _selectedNeeds;

  static NeedCategory? _categoryFor(String value) =>
      switch (value.trim().toLowerCase()) {
        'air' || 'air bersih' => NeedCategory.water,
        'makanan' => NeedCategory.food,
        'obat-obatan' || 'obat obatan' => NeedCategory.medicine,
        'evakuasi' => NeedCategory.evacuation,
        'pakaian' => NeedCategory.clothing,
        _ => null,
      };

  String _updatedLabel(DateTime? timestamp) {
    if (timestamp == null) return 'Waktu pembaruan belum tersedia';
    final elapsed = DateTime.now().difference(timestamp.toLocal());
    if (elapsed.inMinutes < 1) return 'Diperbarui baru saja';
    if (elapsed.inHours < 1) return 'Diperbarui ${elapsed.inMinutes} menit';
    if (elapsed.inDays < 1) return 'Diperbarui ${elapsed.inHours} jam';
    return 'Diperbarui ${elapsed.inDays} hari';
  }

  List<ReportDraft> get _availableDrafts => ReportStore.reports
      .where((draft) {
        final id = draft.submissionResult?.reportId;
        return id != null &&
            !id.startsWith('sample-') &&
            draft.coordinates != null;
      })
      .toList(growable: false);

  List<ReportDraft> get _otherDrafts => _availableDrafts
      .where((draft) => draft.submissionResult?.reportId != _selectedReport?.id)
      .toList(growable: false);

  DisasterMapReport _reportMapModel(ReportDraft draft) {
    final result = draft.submissionResult!;
    final coordinates = draft.coordinates!;
    return DisasterMapReport(
      id: result.reportId,
      hazard: draft.hazard ?? 'Bencana',
      location: draft.location ?? 'Lokasi belum tersedia',
      coordinate: MapCoordinate(coordinates.latitude, coordinates.longitude),
      isSimulation: result.isSimulation,
      victimCount: int.tryParse(draft.victimCount ?? '') ?? 0,
      date: result.submittedAt?.toLocal().toIso8601String() ?? '',
      status: result.status ?? 'Dikirim',
      imageAsset: 'assets/home_flood.png',
    );
  }

  List<DisasterMapReport> get _visibleMarkers => [
    ?_selectedReport,
    for (final draft in _otherDrafts) _reportMapModel(draft),
  ];

  @override
  void initState() {
    super.initState();
    _selectedReport = widget.initialReport;
    if (widget.initialReport?.coordinate case final point?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _mapController.moveTo(point, zoom: 5);
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _selectMarker(DisasterMapReport marker) {
    setState(() => _selectedReport = marker);
    final point = marker.coordinate;
    if (point != null) _mapController.moveTo(point, zoom: 5);
  }

  Future<void> _openSelectedRoute() async {
    final coordinate = _selectedReport?.coordinate;
    if (coordinate == null ||
        !hasValidMapCoordinates(coordinate.latitude, coordinate.longitude)) {
      _message('Koordinat wilayah belum tersedia.');
      return;
    }
    final opened = await openGoogleMapsDirections(
      latitude: coordinate.latitude,
      longitude: coordinate.longitude,
    );
    if (!mounted) return;
    _message(
      opened
          ? 'Google Maps dibuka menggunakan koordinat laporan terpilih.'
          : 'Google Maps gagal dibuka. Izinkan pop-up lalu coba lagi.',
    );
  }

  Future<void> _useMyLocation() async {
    try {
      final location = await _deviceLocationService.currentLocation();
      if (!mounted) return;
      _mapController.moveTo(location, zoom: 14);
      _message('Peta dipusatkan ke lokasi Anda.');
    } on DeviceLocationPermissionDenied {
      _message(
        'Izinkan akses lokasi pada browser untuk menggunakan fitur ini.',
      );
    } catch (_) {
      _message('Lokasi Anda tidak dapat ditemukan saat ini.');
    }
  }

  void _showNearestFacilities() {
    setState(() => _filter = 'Semua');
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final target = _facilitiesKey.currentContext;
      if (!mounted || target == null) return;
      await Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 250),
        alignment: 1,
      );
    });
  }

  void _message(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  void _callEmergency(String number) {
    final dialNumber = number.replaceAll(RegExp(r'[^+0-9]'), '');
    html.window.open('tel:$dialNumber', '_self');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF3F6FA),
    body: Column(
      children: [
        ReportNavbar(
          activeMenu: 'Peta Bencana',
          onLogoTap: _goHome,
          onHomeTap: _goHome,
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final mobile = constraints.maxWidth < 1200;
              return HomeFooterScrollView(
                padding: EdgeInsets.fromLTRB(
                  mobile ? 18 : 44,
                  26,
                  mobile ? 18 : 44,
                  56,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _breadcrumb(),
                    const SizedBox(height: 8),
                    const Text(
                      'Peta Kebutuhan — Detail Kebutuhan',
                      style: TextStyle(
                        color: _needBlue,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Temukan posko, rumah sakit, dan petugas terdekat dari lokasi bencana.',
                      style: TextStyle(color: _needMuted),
                    ),
                    const SizedBox(height: 16),
                    if (mobile)
                      Column(
                        children: [
                          SizedBox(height: 480, child: _mapPanel()),
                          const SizedBox(height: 22),
                          _sidePanel(),
                        ],
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 43),
                        child: SizedBox(
                          height: 716,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(flex: 4, child: _mapPanel()),
                              const SizedBox(width: 82),
                              Expanded(flex: 3, child: _sidePanel()),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _breadcrumb() => Row(
    children: [
      InkWell(
        onTap: _goHome,
        child: const Text('Beranda', style: TextStyle(color: _needMuted)),
      ),
      const Text(' / ', style: TextStyle(color: _needMuted)),
      InkWell(
        onTap: () => Navigator.of(context).pushNamed('/map'),
        child: const Text('Peta Bencana', style: TextStyle(color: _needMuted)),
      ),
      const Text(' / ', style: TextStyle(color: _needMuted)),
      const Text(
        'Peta Kebutuhan',
        style: TextStyle(color: _needNavy, fontWeight: FontWeight.bold),
      ),
    ],
  );

  Widget _mapPanel() => ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: Stack(
      children: [
        Positioned.fill(
          child: OsmMapView(
            controller: _mapController,
            reportMarkers: _visibleMarkers,
            clusterReports: true,
            figmaMarkerStyle: true,
            onReportSelected: _selectMarker,
          ),
        ),
        if (_selectedReport != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 70,
            child: _selectedReportCard(_selectedReport!, _visibleNeeds),
          ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _useMyLocation,
                  icon: const Icon(Icons.my_location, size: 17),
                  label: const Text('Gunakan Lokasi Saya'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _needNavy,
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Buka di Google Maps',
                onPressed: _selectedReport?.coordinate == null
                    ? null
                    : _openSelectedRoute,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: _needNavy,
                ),
                icon: const Icon(Icons.map_outlined),
              ),
            ],
          ),
        ),
        Positioned(
          top: 14,
          right: 14,
          child: Column(
            children: [
              _zoomButton(Icons.add, () => _mapController.zoomBy(1)),
              const SizedBox(height: 6),
              _zoomButton(Icons.remove, () => _mapController.zoomBy(-1)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _filterPanel() => LayoutBuilder(
    builder: (context, constraints) {
      final itemWidth = (constraints.maxWidth - 28) / 3;
      return Wrap(
        spacing: 14,
        runSpacing: 14,
        children: [
          for (final filter in _filters)
            SizedBox(
              width: itemWidth,
              child: Material(
                color: _filter == filter
                    ? const Color(0xFFE7F0FE)
                    : Colors.white,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: () => setState(() => _filter = filter),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    height: 86,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: _filter == filter ? _needBlue : _needBorder,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(switch (filter) {
                          'Posko' => Icons.warning_amber_outlined,
                          'Rumah Sakit' => Icons.add_box_outlined,
                          'BPBD' => Icons.home_outlined,
                          'Damkar' => Icons.water_drop_outlined,
                          'Polisi' => Icons.shield_outlined,
                          _ => Icons.grid_view_rounded,
                        }, size: 22),
                        const SizedBox(height: 7),
                        Text(
                          filter,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: _filter == filter ? _needBlue : _needNavy,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget _sidePanel() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Filter Fasilitas',
            style: TextStyle(color: _needNavy, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          _filterPanel(),
          const SizedBox(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kontak Darurat',
                style: TextStyle(color: _needNavy, fontWeight: FontWeight.w800),
              ),
              Text(
                _selectedReport == null ? 'Aktif 24 jam' : '4 kontak',
                style: const TextStyle(color: _needMuted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _emergencyContactsCard(),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton(
              onPressed: _showNearestFacilities,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF123E78),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Lihat Fasilitas Terdekat'),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Lokasi laporan',
                style: TextStyle(color: _needNavy, fontWeight: FontWeight.w800),
              ),
              Flexible(
                child: Text(
                  _updatedLabel(_selectedDraft?.submissionResult?.submittedAt),
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: _needMuted, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_selectedReport == null)
            _emptyCard('Pilih laporan pada peta untuk melihat lokasinya.'),
          const SizedBox(height: 20),
          Text(
            'Fasilitas terdekat lainnya',
            key: _facilitiesKey,
            style: const TextStyle(
              color: _needNavy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          if (_visibleFacilities.isEmpty)
            _emptyCard('Belum ada fasilitas $_filter pada data lokal.')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final facility in _visibleFacilities)
                  ActionChip(
                    label: Text(facility.name),
                    backgroundColor: facility.name == _selectedFacility
                        ? const Color(0xFF123E78)
                        : Colors.white,
                    labelStyle: TextStyle(
                      color: facility.name == _selectedFacility
                          ? Colors.white
                          : _needNavy,
                      fontWeight: FontWeight.w600,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onPressed: () => setState(() {
                      _selectedFacility = facility.name;
                      _filter = facility.category;
                    }),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _emergencyContactsCard() => Container(
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _needBorder),
    ),
    child: Column(
      children: [
        Row(
          children: [
            const AppAssetIcon('common/location', size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _selectedDraft?.location ??
                    _selectedReport?.location ??
                    'Lokasi bencana',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _needNavy,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Text(
              '4 kontak',
              style: TextStyle(color: _needNavy, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final contact in const [
          ('Darurat Nasional', '112', true),
          ('Basarnas (SAR)', '115', true),
          ('Ambulans', '119', false),
          ('BNPB', '117', false),
        ]) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    contact.$1,
                    style: const TextStyle(color: _needNavy, fontSize: 12),
                  ),
                ),
                SizedBox(
                  width: 146,
                  height: 32,
                  child: FilledButton.icon(
                    onPressed: () => _callEmergency(contact.$2),
                    icon: const Icon(Icons.circle, size: 8),
                    label: Text('Telepon ${contact.$2}'),
                    style: FilledButton.styleFrom(
                      backgroundColor: contact.$3
                          ? const Color(0xFFF00000)
                          : const Color(0xFF123E78),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );

  Widget _selectedReportCard(DisasterMapReport report, List<String> needs) {
    final draft = _selectedDraft;
    final victimCount = draft == null
        ? '${report.victimCount}'
        : (draft.victimCount?.trim().isNotEmpty == true
              ? draft.victimCount!.trim()
              : '—');
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 212),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _needBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppAssetIcon(disasterIconAsset(report.hazard), size: 24),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  draft?.location ?? report.location,
                  style: const TextStyle(
                    color: _needNavy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '$victimCount korban',
                style: const TextStyle(
                  color: _needNavy,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            report.hazard,
            style: const TextStyle(color: _needMuted, fontSize: 11),
          ),
          const SizedBox(height: 12),
          if (needs.isEmpty)
            const Text(
              'Belum ada kebutuhan yang tercatat dalam laporan ini.',
              style: TextStyle(color: _needMuted),
            )
          else
            for (final need in needs) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: Text(_categoryFor(need)?.label ?? need)),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F4F8),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Text(
                      'Status belum tersedia',
                      style: TextStyle(color: _needMuted, fontSize: 10),
                    ),
                  ),
                ],
              ),
            ],
          if (draft?.victimCondition?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Text(
              'Kondisi korban: ${draft!.victimCondition}',
              style: const TextStyle(color: _needMuted, fontSize: 11),
            ),
          ],
          if (draft != null && draft.additionalNotes.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              draft.additionalNotes,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _needMuted, fontSize: 11),
            ),
          ],
          if (draft?.photos.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '${draft!.photos.length} foto laporan',
                style: const TextStyle(color: _needMuted, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }

  Widget _zoomButton(IconData icon, VoidCallback onPressed) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(9),
    elevation: 2,
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(
        width: 40,
        height: 40,
        child: Icon(icon, color: _needNavy),
      ),
    ),
  );

  Widget _emptyCard(String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _needBorder),
    ),
    child: Text(text, style: const TextStyle(color: _needMuted)),
  );

  void _goHome() =>
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/home', (route) => route.isFirst);
}
