import 'package:flutter/material.dart';

import '../home_page.dart';
import '../report_flow_page.dart' show ReportNavbar;
import '../repositories/report_repository.dart';
import '../repositories/evacuation_points_repository.dart';
import '../repositories/evacuation_point_candidates_repository.dart';
import '../services/api_client.dart';
import '../services/external_navigation.dart';
import '../data/safety_guides.dart';
import 'evacuation_point.dart';
import 'evacuation_point_candidates_sheet.dart';
import 'map_location_services.dart';
import 'map_models.dart';
import 'safety_map_logic.dart';
import '../widgets/app_asset_icon.dart';
import 'osm_map_view.dart';

const _pageBlue = Color(0xFF1768C1);
const _pageNavy = Color(0xFF17385D);
const _pageMuted = Color(0xFF8193AA);

class DisasterMapPage extends StatefulWidget {
  const DisasterMapPage({this.focus, super.key});

  final DisasterMapFocus? focus;

  @override
  State<DisasterMapPage> createState() => _DisasterMapPageState();
}

class DisasterMapFocus {
  const DisasterMapFocus({required this.coordinate, required this.label});

  final MapCoordinate coordinate;
  final String label;
}

class _DisasterMapPageState extends State<DisasterMapPage> {
  static const _filters = [
    'Semua',
    'Banjir',
    'Gempa Bumi',
    'Kebakaran',
    'Tanah Longsor',
    'Angin Puting Beliung',
  ];

  late final OsmMapController _mapController = OsmMapController(
    initialCenter: widget.focus?.coordinate ?? const MapCoordinate(-3, 118),
    initialZoom: widget.focus == null ? 5 : 11,
  );
  final _searchController = TextEditingController();
  String _filter = 'Semua';
  String? _selectedId;
  String _query = '';
  final ReportRepository _reportRepository = ReportRepository();
  final EvacuationPointsRepository _evacuationPointsRepository =
      EvacuationPointsRepository();
  final EvacuationPointCandidatesRepository _candidateRepository =
      EvacuationPointCandidatesRepository();
  final DeviceLocationService _deviceLocationService = DeviceLocationService();
  List<DisasterMapReport> _serverReports = const [];
  bool _serverReportsLoading = true;
  String? _serverReportsError;
  List<EvacuationPoint> _evacuationPoints = const [];
  bool _evacuationPointsLoading = true;
  String? _evacuationPointsError;
  MapCoordinate? _userLocation;
  bool _locationLoading = false;
  String? _locationError;
  String? _selectedEvacuationPointId;
  bool _loginRedirected = false;

  @override
  void initState() {
    super.initState();
    _loadPublicReports();
    _loadEvacuationPoints();
  }

  Future<void> _loadPublicReports() async {
    try {
      final page = await _reportRepository.fetchPublicReports();
      if (!mounted) return;
      setState(() {
        _serverReports = [
          for (final report in page.items) serverReportToMapReport(report),
        ];
        _serverReportsLoading = false;
        _serverReportsError = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _serverReportsLoading = false;
        _serverReportsError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _serverReportsLoading = false;
        _serverReportsError = 'Laporan publik tidak dapat dimuat.';
      });
    }
  }

  Future<void> _loadEvacuationPoints() async {
    if (mounted) {
      setState(() {
        _evacuationPointsLoading = true;
        _evacuationPointsError = null;
      });
    }
    try {
      final points = await _evacuationPointsRepository.fetchAllPublicPoints();
      if (!mounted) return;
      setState(() {
        _evacuationPoints = points;
        _evacuationPointsLoading = false;
        _evacuationPointsError = null;
        if (!_evacuationPoints.any(
          (point) => point.id == _selectedEvacuationPointId,
        )) {
          _selectedEvacuationPointId = null;
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _evacuationPointsLoading = false;
        _evacuationPointsError = error.message;
      });
      if (error.statusCode == 401 && !_loginRedirected) {
        _loginRedirected = true;
        await Navigator.of(context).pushNamed('/login');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _evacuationPointsLoading = false;
        _evacuationPointsError =
            'Titik evakuasi tidak dapat dimuat. Periksa koneksi internet.';
      });
    }
  }

  Future<void> _refreshPage() async {
    await Future.wait([_loadPublicReports(), _loadEvacuationPoints()]);
  }

  Future<void> _useMyLocation() async {
    if (_locationLoading) return;
    setState(() {
      _locationLoading = true;
      _locationError = null;
    });
    try {
      final location = await _deviceLocationService.currentLocation();
      if (!hasValidCoordinates(location.latitude, location.longitude)) {
        throw StateError('Koordinat browser tidak valid.');
      }
      if (!mounted) return;
      setState(() {
        _userLocation = location;
        _locationLoading = false;
        _locationError = null;
        _selectedId = null;
      });
      _mapController.moveTo(location, zoom: 13);
    } on DeviceLocationPermissionDenied {
      if (!mounted) return;
      setState(() {
        _locationLoading = false;
        _locationError = 'Izin lokasi ditolak. Ubah izin lokasi untuk situs ini di browser, lalu coba lagi.';
      });
    } on DeviceLocationUnavailable {
      if (!mounted) return;
      setState(() {
        _locationLoading = false;
        _locationError = 'Browser tidak dapat menentukan lokasi. Pastikan layanan lokasi aktif, lalu coba lagi.';
      });
    } on DeviceLocationTimeout {
      if (!mounted) return;
      setState(() {
        _locationLoading = false;
        _locationError = 'Waktu pencarian lokasi habis. Periksa izin dan layanan lokasi, lalu coba lagi.';
      });
    } catch (error) {
      if (!mounted) return;
      final details = error.toString().toLowerCase();
      final message =
          details.contains('notsupported') ||
              details.contains('not supported') ||
              details.contains('nosuchmethod')
          ? 'Browser ini tidak mendukung lokasi. Coba browser lain yang mendukung geolocation.'
          : 'Lokasi tidak dapat diakses. Pastikan layanan lokasi aktif dan halaman dibuka melalui HTTPS atau localhost.';
      setState(() {
        _locationLoading = false;
        _locationError = message;
      });
    }
  }

  List<DisasterMapReport> get _visibleReports => _serverReports
      .where((report) => _matchesHazardFilter(report.hazard))
      .where((report) {
        final query = _query.trim().toLowerCase();
        return query.isEmpty ||
            report.hazard.toLowerCase().contains(query) ||
            report.location.toLowerCase().contains(query);
      })
      .toList(growable: false);

  bool _matchesHazardFilter(String hazard) {
    if (_filter == 'Semua') return true;
    final normalized = hazard.trim().toLowerCase();
    return switch (_filter) {
      'Gempa Bumi' => normalized == 'gempa bumi' || normalized == 'gempa',
      'Angin Puting Beliung' =>
        normalized == 'angin puting beliung' || normalized == 'angin kencang',
      'Kebakaran' => normalized.startsWith('kebakaran'),
      _ => normalized == _filter.toLowerCase(),
    };
  }

  List<EvacuationPoint> get _nearbyEvacuationPoints {
    final location = _userLocation;
    if (location == null) {
      final points = [..._evacuationPoints]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return points.take(5).toList(growable: false);
    }
    return sortEvacuationPointsByDistance(
      _evacuationPoints,
      location,
      limit: 5,
    );
  }

  double? _distanceTo(EvacuationPoint point) {
    final location = _userLocation;
    return location == null ? null : distanceMeters(location, point.coordinate);
  }

  void _selectEvacuationPoint(EvacuationPoint point) {
    setState(() {
      _selectedEvacuationPointId = point.id;
      _selectedId = null;
    });
    _mapController.moveTo(point.coordinate, zoom: 14);
  }

  Future<void> _openEvacuationRoute(EvacuationPoint point) async {
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${point.latitude},${point.longitude}',
    });
    final opened = await openExternalUrl(uri.toString());
    if (!opened && mounted) {
      _showMessage('Rute tidak dapat dibuka di browser ini.');
    }
  }

  void _showEvacuationPoints() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final points = _nearbyEvacuationPoints;
          return SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.78,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Titik Evakuasi',
                            style: TextStyle(
                              color: _pageNavy,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Tutup',
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                  if (_userLocation == null)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Text(
                        'Gunakan Lokasi Saya untuk mengurutkan berdasarkan jarak. Jarak tidak ditampilkan sebelum lokasi tersedia.',
                        style: TextStyle(color: _pageMuted, fontSize: 13),
                      ),
                    ),
                  if (_evacuationPointsLoading)
                    const Expanded(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_evacuationPointsError != null)
                    Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.cloud_off, color: _pageMuted),
                              const SizedBox(height: 8),
                              Text(
                                _evacuationPointsError!,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final pending = _loadEvacuationPoints();
                                  setSheetState(() {});
                                  await pending;
                                  if (sheetContext.mounted) {
                                    setSheetState(() {});
                                  }
                                },
                                icon: const Icon(Icons.refresh),
                                label: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else if (_evacuationPoints.isEmpty)
                    const Expanded(
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Data titik evakuasi operasional belum tersedia. '
                            'Kandidat TES/TEA dan lokasi referensi belum '
                            'terverifikasi sebagai tujuan evakuasi.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                        itemCount: points.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, indent: 60),
                        itemBuilder: (context, index) =>
                            _evacuationPointListItem(
                              points[index],
                              sheetContext,
                            ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showCandidatePoints() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (_) =>
          EvacuationPointCandidatesSheet(repository: _candidateRepository),
    );
  }

  Widget _evacuationPointListItem(
    EvacuationPoint point,
    BuildContext sheetContext,
  ) {
    final distance = _distanceTo(point);
    final distanceLabel = distance == null ? null : formatDistance(distance);
    final full = isEvacuationPointFull(point);
    final capacityText = _capacityText(point);
    final availability = full == null
        ? 'Kapasitas belum tersedia'
        : full
        ? 'Penuh'
        : 'Masih tersedia';
    final spoken = [
      point.name,
      if (distance != null) formatDistance(distance),
      availability,
    ].join(', ');
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: spoken,
      child: InkWell(
        onTap: () {
          Navigator.pop(sheetContext);
          _selectEvacuationPoint(point);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                const ExcludeSemantics(
                  child: Icon(
                    Icons.home_work_outlined,
                    color: Color(0xFF16866B),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        point.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        [
                          ?distanceLabel,
                          availability,
                          ?capacityText,
                        ].join(' Â· '),
                        style: const TextStyle(color: _pageMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: _pageMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _capacityText(EvacuationPoint point) {
    final remaining = remainingCapacity(point);
    if (remaining == null) return null;
    return 'Sisa kapasitas $remaining';
  }

  Widget _reportThumbnail(
    DisasterMapReport report, {
    required double width,
    required double height,
  }) {
    if (report.imageUrl != null && report.imageUrl!.isNotEmpty) {
      return Image.network(
        report.imageUrl!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Image.asset(
          report.imageAsset,
          width: width,
          height: height,
          fit: BoxFit.cover,
        ),
      );
    }
    return Image.asset(
      report.imageAsset,
      width: width,
      height: height,
      fit: BoxFit.cover,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _goHome() =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const HomePage()));

  void _goLanding() => Navigator.of(context).popUntil((route) => route.isFirst);

  void _selectReport(DisasterMapReport report) {
    setState(() {
      _selectedId = report.id;
      _selectedEvacuationPointId = null;
    });
    final coordinate = report.coordinate;
    if (coordinate != null) {
      _mapController.moveTo(coordinate, zoom: 12);
    }
  }

  void _openNeedsMap(DisasterMapReport report) {
    Navigator.of(context).pushNamed('/needs/map', arguments: report.id);
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: Column(
      children: [
        ReportNavbar(
          activeMenu: 'Peta Bencana',
          onLogoTap: _goLanding,
          onHomeTap: _goHome,
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 900;
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  compact ? 18 : 40,
                  20,
                  compact ? 18 : 40,
                  compact ? 22 : 45,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Peta Bencana',
                            style: TextStyle(
                              color: _pageBlue,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _refreshPage,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Muat ulang'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 9,
                      runSpacing: 8,
                      children: [
                        for (final filter in _filters)
                          ChoiceChip(
                            label: Text(filter),
                            selected: _filter == filter,
                            onSelected: (_) => setState(() {
                              _filter = filter;
                              _selectedId = null;
                            }),
                            selectedColor: _pageBlue,
                            showCheckmark: false,
                            visualDensity: const VisualDensity(
                              horizontal: -1,
                              vertical: -1,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            labelStyle: TextStyle(
                              color: _filter == filter
                                  ? Colors.white
                                  : _pageNavy,
                              fontWeight: FontWeight.w600,
                            ),
                            side: BorderSide(
                              color: _filter == filter
                                  ? _pageBlue
                                  : const Color(0xFFD2DEEA),
                            ),
                            backgroundColor: Colors.white,
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Expanded(
                      child: Column(
                        children: [
                          if (_serverReportsLoading ||
                              _serverReportsError != null)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  _serverReportsLoading
                                      ? 'Memuat laporan dari server...'
                                      : _serverReportsError!,
                                  style: const TextStyle(
                                    color: _pageMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          Expanded(
                            child: compact
                                ? _compactContent()
                                : _desktopContent(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const HomeFooter(),
      ],
    ),
  );

  Widget _desktopContent() => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(width: 381, child: _reportList()),
      const SizedBox(width: 33),
      Expanded(child: _mapPanel()),
    ],
  );

  Widget _compactContent() => RefreshIndicator(
    onRefresh: _refreshPage,
    child: SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        children: [
          SizedBox(height: 390, child: _mapPanel()),
          const SizedBox(height: 16),
          SizedBox(height: 460, child: _reportList()),
        ],
      ),
    ),
  );

  Widget _reportList() => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFDCE5EF)),
      borderRadius: BorderRadius.zero,
    ),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 19, 20, 0),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() {
              _query = value;
              if (!_visibleReports.any((report) => report.id == _selectedId)) {
                _selectedId = null;
              }
            }),
            decoration: InputDecoration(
              hintText: 'Cari lokasi kejadian...',
              prefixIcon: const Icon(Icons.search, color: _pageMuted),
              filled: true,
              fillColor: const Color(0xFFF3F6FA),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
        Expanded(
          child: _serverReportsLoading
              ? const Center(child: CircularProgressIndicator())
              : _serverReportsError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      _serverReportsError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _pageMuted),
                    ),
                  ),
                )
              : _visibleReports.isEmpty
              ? const Center(
                  child: Text(
                    'Tidak ada laporan sesuai filter.',
                    style: TextStyle(color: _pageMuted),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: _visibleReports.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final report = _visibleReports[index];
                    final selected = report.id == _selectedId;
                    return InkWell(
                      onTap: () {
                        _selectReport(report);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 18,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? const Color(0xFFEFF6FF)
                              : Colors.white,
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF9FC7FF)
                                : const Color(0xFFE1E8F0),
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: _reportThumbnail(
                                report,
                                width: 64,
                                height: 64,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    report.hazard,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _pageNavy,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    report.location,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _pageNavy,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '${report.victimCount} orang terdampak Â· '
                                    '${_displayDate(report.date)}',
                                    style: const TextStyle(
                                      color: _pageMuted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _StatusBadge(report: report),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    ),
  );

  Widget _mapPanel() => LayoutBuilder(
    builder: (context, constraints) => Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: OsmMapView(
            controller: _mapController,
            height: constraints.maxHeight,
            reportMarkers: _visibleReports,
            evacuationMarkers: _evacuationPoints,
            selectedEvacuationPointId: _selectedEvacuationPointId,
            onEvacuationPointSelected: _selectEvacuationPoint,
            clusterReports: false,
            figmaMarkerStyle: true,
            borderRadius: 0,
            onReportSelected: _selectReport,
            userLocation: _userLocation,
            selectedLocation: widget.focus?.coordinate,
            selectedLocationLabel: widget.focus?.label,
            onSelectedLocationTap: widget.focus == null
                ? null
                : () => _showMessage(
                    '${widget.focus!.label} Ã‚Â· '
                    '${widget.focus!.coordinate.latitude}, '
                    '${widget.focus!.coordinate.longitude}',
                  ),
          ),
        ),
        Positioned(
          top: 12,
          left: 12,
          right: 68,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _locationLoading ? null : _useMyLocation,
                    icon: _locationLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                    label: const Text('Gunakan Lokasi Saya'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      minimumSize: const Size(48, 48),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _showEvacuationPoints,
                    icon: const Icon(Icons.home_work_outlined),
                    label: Text('Titik Evakuasi (${_evacuationPoints.length})'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      minimumSize: const Size(48, 48),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _showCandidatePoints,
                    icon: const Icon(Icons.location_searching),
                    label: const Text('Kandidat TES/TEA'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      minimumSize: const Size(48, 48),
                    ),
                  ),
                ],
              ),
              if (_locationError != null)
                Container(
                  constraints: const BoxConstraints(maxWidth: 340),
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE1E8F0)),
                  ),
                  child: Text(
                    _locationError!,
                    style: const TextStyle(color: _pageNavy, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
        Positioned(
          top: 26,
          right: 28,
          child: Column(
            children: [
              _zoomButton(Icons.add, () => _mapController.zoomBy(1)),
              const SizedBox(height: 4),
              _zoomButton(Icons.remove, () => _mapController.zoomBy(-1)),
            ],
          ),
        ),
        if (_selectedId != null)
          Positioned(
            left: 16,
            right: 14,
            bottom: 33,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: _selectedReportCard(),
              ),
            ),
          ),
        if (_selectedEvacuationPointId != null)
          Positioned(
            left: 16,
            right: 14,
            bottom: 33,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 390),
                child: _selectedEvacuationPointCard(),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _selectedReportCard() {
    DisasterMapReport? selected;
    for (final report in _visibleReports) {
      if (report.id == _selectedId) selected = report;
    }
    final incident = selected;
    if (incident == null) return const SizedBox.shrink();
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: _reportThumbnail(incident, width: 70, height: 72),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppAssetIcon(
                        disasterIconAsset(incident.hazard),
                        size: 24,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              incident.hazard,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _pageNavy,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StatusBadge(report: incident),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        incident.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _pageNavy, fontSize: 14),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${incident.victimCount} orang terdampak Â· '
                        '${_displayDate(incident.date)}',
                        style: const TextStyle(color: _pageMuted, fontSize: 13),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => _openNeedsMap(incident),
                          child: const Text('Lihat Kebutuhan'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _safetyGuideCard(safetyGuideForHazard(incident.hazard)),
          ],
        ),
      ),
    );
  }

  Widget _safetyGuideCard(SafetyGuide? guide) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: const Color(0xFFF4F8FC),
      borderRadius: BorderRadius.circular(9),
    ),
    child: guide == null
        ? const Text(
            'Panduan belum tersedia',
            style: TextStyle(color: _pageMuted, fontSize: 12),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lakukan ini sekarang',
                style: TextStyle(
                  color: _pageNavy,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              for (
                var sectionIndex = 0;
                sectionIndex < guide.sections.length;
                sectionIndex++
              ) ...[
                if (guide.sections.length > 1) ...[
                  if (sectionIndex > 0) const SizedBox(height: 7),
                  Text(
                    guide.sections[sectionIndex].title,
                    style: const TextStyle(
                      color: _pageNavy,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                for (final step in guide.sections[sectionIndex].steps)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• ', style: TextStyle(color: _pageBlue)),
                        Expanded(
                          child: Text(
                            step,
                            style: const TextStyle(
                              color: _pageNavy,
                              fontSize: 11,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 3),
                Text(
                  guide.sections[sectionIndex].sourceLabel,
                  style: const TextStyle(
                    color: _pageMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (guide.sections[sectionIndex].sourceReference.isNotEmpty)
                  Text(
                    guide.sections[sectionIndex].sourceReference,
                    style: const TextStyle(color: _pageMuted, fontSize: 10),
                  ),
              ],
            ],
          ),
  );
  Widget _selectedEvacuationPointCard() {
    EvacuationPoint? selected;
    for (final point in _evacuationPoints) {
      if (point.id == _selectedEvacuationPointId) selected = point;
    }
    final point = selected;
    if (point == null) return const SizedBox.shrink();
    final full = isEvacuationPointFull(point);
    final distance = _distanceTo(point);
    final capacity = _capacityText(point);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const ExcludeSemantics(
                  child: Icon(
                    Icons.home_work_outlined,
                    color: Color(0xFF16866B),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    point.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _pageNavy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup detail titik evakuasi',
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: () =>
                      setState(() => _selectedEvacuationPointId = null),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Text(point.address, style: const TextStyle(fontSize: 12)),
            if (point.description != null) ...[
              const SizedBox(height: 4),
              Text(point.description!, style: const TextStyle(fontSize: 12)),
            ],
            if (point.contactPerson != null) ...[
              const SizedBox(height: 4),
              Text(
                'Kontak: ${point.contactPerson}',
                style: const TextStyle(fontSize: 12),
              ),
            ],
            if (distance != null) ...[
              const SizedBox(height: 4),
              Text('Jarak: ${formatDistance(distance)}'),
            ],
            const SizedBox(height: 4),
            Text(capacity ?? 'Sisa kapasitas belum tersedia'),
            Text(
              full == null
                  ? 'Kapasitas belum tersedia'
                  : full
                  ? 'Penuh'
                  : 'Masih tersedia',
              style: TextStyle(
                color: full == true ? const Color(0xFFC53D4B) : _pageBlue,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _openEvacuationRoute(point),
                icon: const Icon(Icons.directions),
                label: const Text('Rute di Google Maps'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _displayDate(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value.isEmpty ? 'Tanggal belum tersedia' : value;
    final local = parsed.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${local.day.toString().padLeft(2, '0')} '
        '${months[local.month - 1]} ${local.year}';
  }

  Widget _zoomButton(IconData icon, VoidCallback action) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(9),
    elevation: 2,
    child: InkWell(
      onTap: action,
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(
        width: 42,
        height: 42,
        child: Icon(icon, color: _pageNavy),
      ),
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.report});

  final DisasterMapReport report;

  @override
  Widget build(BuildContext context) {
    final label = switch (report.status.trim().toLowerCase()) {
      'menunggu' || 'dikirim' => 'Menunggu',
      'diverifikasi' => 'Diverifikasi',
      'diproses' => 'Diproses',
      'selesai' => 'Selesai',
      'ditolak' => 'Ditolak',
      _ => report.status,
    };
    final done = label == 'Selesai';
    final rejected = label == 'Ditolak';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: done
            ? const Color(0xFFE2F5E9)
            : rejected
            ? const Color(0xFFFCE8EA)
            : const Color(0xFFE8F1FB),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: done
              ? const Color(0xFF168341)
              : rejected
              ? const Color(0xFFC53D4B)
              : _pageBlue,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
