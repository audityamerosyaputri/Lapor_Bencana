import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../core/theme/admin_theme.dart';
import '../models/admin_report.dart';
import '../models/admin_report_listing.dart';
import '../services/admin_reports_repository.dart';
import '../services/admin_session.dart';
import '../widgets/admin_sidebar.dart';
import '../widgets/admin_notification_bell.dart';

const _disasterReportStatuses = <(String, String)>[
  ('all', 'Semua status'),
  ('menunggu', 'Menunggu'),
  ('diverifikasi', 'Diverifikasi'),
  ('diproses', 'Diproses'),
  ('selesai', 'Selesai'),
  ('ditolak', 'Ditolak'),
];

class AdminDisasterMapPage extends StatefulWidget {
  const AdminDisasterMapPage({required this.session, super.key});

  final AdminSession session;

  @override
  State<AdminDisasterMapPage> createState() => _AdminDisasterMapPageState();
}

class _AdminDisasterMapPageState extends State<AdminDisasterMapPage> {
  final _repository = AdminReportsRepository();
  final _searchController = TextEditingController();
  late Future<AdminReportListing> _reportsFuture;
  String _search = '';
  String _status = 'all';
  String _category = 'all';
  int? _selectedReportId;

  @override
  void initState() {
    super.initState();
    _reportsFuture = _loadReports();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<AdminReportListing> _loadReports() {
    final token = widget.session.token;
    if (token == null) {
      return Future.error(const FormatException('Sesi Admin tidak tersedia.'));
    }
    return _repository.fetchAllReports(token);
  }

  void _reload() => setState(() => _reportsFuture = _loadReports());

  Future<void> _logout() async {
    await widget.session.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Scaffold(
      body: Row(
        children: [
          AdminSidebar(
            compact: constraints.maxWidth < 1120,
            selectedItem: 'disaster-map',
            onLogout: _logout,
          ),
          Expanded(
            child: Column(
              children: [
                _DisasterMapTopBar(session: widget.session, onLogout: _logout),
                Expanded(
                  child: FutureBuilder<AdminReportListing>(
                    future: _reportsFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 12),
                              Text('Memuat laporan dan lokasi...'),
                            ],
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return _DisasterMapError(
                          message: snapshot.error.toString(),
                          onRetry: _reload,
                        );
                      }
                      final listing = snapshot.data;
                      if (listing == null) {
                        return _DisasterMapError(
                          message: 'Data laporan tidak tersedia.',
                          onRetry: _reload,
                        );
                      }
                      return _DisasterMapContent(
                        reports: listing.reports,
                        searchController: _searchController,
                        search: _search,
                        status: _status,
                        category: _category,
                        selectedReportId: _selectedReportId,
                        onSearch: (value) => setState(() {
                          _search = value.trim().toLowerCase();
                          _selectedReportId = null;
                        }),
                        onStatus: (value) => setState(() {
                          _status = value ?? 'all';
                          _selectedReportId = null;
                        }),
                        onCategory: (value) => setState(() {
                          _category = value ?? 'all';
                          _selectedReportId = null;
                        }),
                        onSelect: (report) =>
                            setState(() => _selectedReportId = report.id),
                        onClearSelection: () =>
                            setState(() => _selectedReportId = null),
                        onReload: _reload,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _DisasterMapTopBar extends StatelessWidget {
  const _DisasterMapTopBar({required this.session, required this.onLogout});

  final AdminSession session;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final user = session.user;
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE6EAF0))),
      ),
      child: Row(
        children: [
          Text('Peta Bencana', style: Theme.of(context).textTheme.titleMedium),
          const Spacer(),
          if (user != null) ...[
            CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFFEAF3FB),
              child: Text(
                user.name.isEmpty
                    ? 'A'
                    : user.name.substring(0, 1).toUpperCase(),
                style: const TextStyle(
                  color: AdminTheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  user.email,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF667085),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
          ],
          AdminNotificationBell(session: session),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Logout',
            onPressed: onLogout,
            icon: const Icon(Icons.logout, size: 20),
          ),
        ],
      ),
    );
  }
}

class _DisasterMapContent extends StatelessWidget {
  const _DisasterMapContent({
    required this.reports,
    required this.searchController,
    required this.search,
    required this.status,
    required this.category,
    required this.selectedReportId,
    required this.onSearch,
    required this.onStatus,
    required this.onCategory,
    required this.onSelect,
    required this.onClearSelection,
    required this.onReload,
  });

  final List<AdminReport> reports;
  final TextEditingController searchController;
  final String search;
  final String status;
  final String category;
  final int? selectedReportId;
  final ValueChanged<String> onSearch;
  final ValueChanged<String?> onStatus;
  final ValueChanged<String?> onCategory;
  final ValueChanged<AdminReport> onSelect;
  final VoidCallback onClearSelection;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    final categories =
        reports
            .map((report) => report.categoryName)
            .where(
              (name) => name.isNotEmpty && name != 'Kategori tidak tersedia',
            )
            .toSet()
            .toList()
          ..sort();
    final filtered = reports
        .where((report) {
          final matchesSearch =
              search.isEmpty ||
              report.reportNumber.toLowerCase().contains(search) ||
              report.categoryName.toLowerCase().contains(search) ||
              report.locationAddress.toLowerCase().contains(search);
          return matchesSearch &&
              (status == 'all' || report.status == status) &&
              (category == 'all' || report.categoryName == category);
        })
        .toList(growable: false);
    final geocoded = filtered.where(_hasCoordinates).toList(growable: false);
    final selected = geocoded
        .where((report) => report.id == selectedReportId)
        .firstOrNull;

    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 22, 26, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Peta Bencana',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Pantau laporan bencana berdasarkan lokasi kejadian.',
                      style: TextStyle(color: Color(0xFF667085)),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: onReload,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Muat ulang'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _MapFilters(
            searchController: searchController,
            status: status,
            category: category,
            categories: categories,
            onSearch: onSearch,
            onStatus: onStatus,
            onCategory: onCategory,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: geocoded.isEmpty
                  ? _NoMapReports(hasAnyReports: reports.isNotEmpty)
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        _OsmReportMap(reports: geocoded, onSelect: onSelect),
                        Positioned(
                          right: 10,
                          bottom: 8,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .92),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 4,
                              ),
                              child: Text(
                                '© OpenStreetMap contributors',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF475467),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (selected != null)
                          Positioned(
                            top: 14,
                            right: 14,
                            child: _SelectedReportCard(
                              report: selected,
                              onClose: onClearSelection,
                            ),
                          ),
                        Positioned(
                          left: 12,
                          bottom: 12,
                          child: _MapCounter(count: geocoded.length),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapFilters extends StatelessWidget {
  const _MapFilters({
    required this.searchController,
    required this.status,
    required this.category,
    required this.categories,
    required this.onSearch,
    required this.onStatus,
    required this.onCategory,
  });

  final TextEditingController searchController;
  final String status;
  final String category;
  final List<String> categories;
  final ValueChanged<String> onSearch;
  final ValueChanged<String?> onStatus;
  final ValueChanged<String?> onCategory;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(13),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final searchField = TextField(
            controller: searchController,
            onChanged: onSearch,
            decoration: const InputDecoration(
              hintText: 'Cari nomor laporan, kategori, atau lokasi',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
          );
          final statusField = DropdownButtonFormField<String>(
            initialValue: status,
            decoration: const InputDecoration(
              labelText: 'Status',
              isDense: true,
            ),
            items: [
              for (final item in _disasterReportStatuses)
                DropdownMenuItem(value: item.$1, child: Text(item.$2)),
            ],
            onChanged: onStatus,
          );
          final categoryField = DropdownButtonFormField<String>(
            initialValue: category,
            decoration: const InputDecoration(
              labelText: 'Kategori bencana',
              isDense: true,
            ),
            items: [
              const DropdownMenuItem(
                value: 'all',
                child: Text('Semua kategori'),
              ),
              for (final item in categories)
                DropdownMenuItem(
                  value: item,
                  child: Text(item, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: onCategory,
          );
          if (constraints.maxWidth < 760) {
            return Column(
              children: [
                searchField,
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: statusField),
                    const SizedBox(width: 10),
                    Expanded(child: categoryField),
                  ],
                ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(flex: 5, child: searchField),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: statusField),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: categoryField),
            ],
          );
        },
      ),
    ),
  );
}

class _OsmReportMap extends StatelessWidget {
  const _OsmReportMap({required this.reports, required this.onSelect});

  final List<AdminReport> reports;
  final ValueChanged<AdminReport> onSelect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final points = reports.map(_ProjectedReport.fromReport).toList();
      final width = constraints.maxWidth;
      final height = constraints.maxHeight;
      final zoom = _fitZoom(points, width, height);
      final worldSize = 256 * math.pow(2, zoom).toDouble();
      final projected = points
          .map(
            (point) => _MapPoint(
              report: point.report,
              x: _worldX(point.longitude, worldSize),
              y: _worldY(point.latitude, worldSize),
            ),
          )
          .toList(growable: false);
      final minX = projected.map((point) => point.x).reduce(math.min);
      final maxX = projected.map((point) => point.x).reduce(math.max);
      final minY = projected.map((point) => point.y).reduce(math.min);
      final maxY = projected.map((point) => point.y).reduce(math.max);
      var startTileX = (minX / 256).floor() - 1;
      var endTileX = (maxX / 256).floor() + 1;
      var startTileY = (minY / 256).floor() - 1;
      var endTileY = (maxY / 256).floor() + 1;
      final desiredTilesX = math.max(1, (width / 256).ceil());
      final desiredTilesY = math.max(1, (height / 256).ceil());
      if (endTileX - startTileX + 1 < desiredTilesX) {
        final center = (startTileX + endTileX) / 2;
        startTileX = (center - desiredTilesX / 2).floor();
        endTileX = startTileX + desiredTilesX - 1;
      }
      if (endTileY - startTileY + 1 < desiredTilesY) {
        final center = (startTileY + endTileY) / 2;
        startTileY = (center - desiredTilesY / 2).floor();
        endTileY = startTileY + desiredTilesY - 1;
      }
      final tileCount = 1 << zoom;
      startTileX = startTileX.clamp(0, tileCount - 1);
      endTileX = endTileX.clamp(0, tileCount - 1);
      startTileY = startTileY.clamp(0, tileCount - 1);
      endTileY = endTileY.clamp(0, tileCount - 1);
      final mapWidth = (endTileX - startTileX + 1) * 256.0;
      final mapHeight = (endTileY - startTileY + 1) * 256.0;

      return ClipRect(
        child: InteractiveViewer(
          constrained: false,
          alignment: Alignment.center,
          minScale: .65,
          maxScale: 4,
          boundaryMargin: const EdgeInsets.all(180),
          child: SizedBox(
            width: mapWidth,
            height: mapHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var tileY = startTileY; tileY <= endTileY; tileY++)
                  for (var tileX = startTileX; tileX <= endTileX; tileX++)
                    Positioned(
                      left: (tileX - startTileX) * 256,
                      top: (tileY - startTileY) * 256,
                      width: 256,
                      height: 256,
                      child: Image.network(
                        'https://tile.openstreetmap.org/$zoom/$tileX/$tileY.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const ColoredBox(
                          color: Color(0xFFE8EDF1),
                          child: Center(
                            child: Icon(
                              Icons.map_outlined,
                              color: Color(0xFF98A2B3),
                            ),
                          ),
                        ),
                      ),
                    ),
                for (final point in projected)
                  Positioned(
                    left: point.x - startTileX * 256 - 20,
                    top: point.y - startTileY * 256 - 40,
                    child: _ReportMarker(
                      report: point.report,
                      onTap: () => onSelect(point.report),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ReportMarker extends StatelessWidget {
  const _ReportMarker({required this.report, required this.onTap});
  final AdminReport report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = _categoryColor(report.categoryName);
    return Tooltip(
      message: '${report.reportNumber} · ${report.categoryName}',
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 40,
          height: 44,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                bottom: 2,
                child: Transform.rotate(
                  angle: math.pi / 4,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  size: 19,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectedReportCard extends StatelessWidget {
  const _SelectedReportCard({required this.report, required this.onClose});
  final AdminReport report;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 350,
    child: Card(
      margin: EdgeInsets.zero,
      elevation: 5,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    report.reportNumber,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                _ReportStatusBadge(status: report.status),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Tutup',
                  onPressed: onClose,
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
            const Divider(height: 12),
            _SelectedValue(label: 'Kategori', value: report.categoryName),
            _SelectedValue(label: 'Lokasi', value: report.locationAddress),
            _SelectedValue(
              label: 'Terdampak',
              value: report.victimCount == null
                  ? '-'
                  : '${report.victimCount} orang',
            ),
            _SelectedValue(
              label: 'Tanggal',
              value: _formatDate(report.createdAt),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.of(context)
                            .pushNamed('/reports/${report.id}'),
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('Lihat Detail'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _hasCoordinates(report)
                        ? () {
                            final url = Uri.https(
                              'www.google.com',
                              '/maps/dir/',
                              {
                                'api': '1',
                                'destination':
                                    '${report.latitude},${report.longitude}',
                              },
                            );
                            web.window.open(url.toString(), '_blank');
                          }
                        : null,
                    icon: const Icon(Icons.directions_outlined, size: 17),
                    label: const Text('Gunakan Lokasi'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _SelectedValue extends StatelessWidget {
  const _SelectedValue({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, color: Color(0xFF667085)),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: Color(0xFF344054)),
          ),
        ),
      ],
    ),
  );
}

class _ReportStatusBadge extends StatelessWidget {
  const _ReportStatusBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'menunggu' => const Color(0xFFB54708),
      'diverifikasi' => const Color(0xFF175CD3),
      'diproses' => const Color(0xFF6941C6),
      'selesai' => const Color(0xFF067647),
      'ditolak' => const Color(0xFFB42318),
      _ => const Color(0xFF667085),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MapCounter extends StatelessWidget {
  const _MapCounter({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .94),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: const Color(0xFFE5EAF0)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Text(
        '$count lokasi laporan',
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
      ),
    ),
  );
}

class _NoMapReports extends StatelessWidget {
  const _NoMapReports({required this.hasAnyReports});
  final bool hasAnyReports;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.location_off_outlined,
            size: 42,
            color: Color(0xFF98A2B3),
          ),
          const SizedBox(height: 12),
          Text(
            hasAnyReports
                ? 'Tidak ada laporan dengan koordinat valid pada hasil filter.'
                : 'Belum ada laporan untuk ditampilkan di peta.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          const Text(
            'Laporan tanpa latitude dan longitude tidak dapat ditandai di peta.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF667085)),
          ),
        ],
      ),
    ),
  );
}

class _DisasterMapError extends StatelessWidget {
  const _DisasterMapError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 500),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_outlined,
                  color: Color(0xFFB42318),
                  size: 34,
                ),
                const SizedBox(height: 12),
                Text(
                  'Peta bencana gagal dimuat',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF667085)),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _ProjectedReport {
  const _ProjectedReport({
    required this.report,
    required this.latitude,
    required this.longitude,
  });
  final AdminReport report;
  final double latitude;
  final double longitude;

  factory _ProjectedReport.fromReport(AdminReport report) => _ProjectedReport(
    report: report,
    latitude: report.latitude!,
    longitude: report.longitude!,
  );
}

class _MapPoint {
  const _MapPoint({required this.report, required this.x, required this.y});
  final AdminReport report;
  final double x;
  final double y;
  double get latitude => report.latitude!;
  double get longitude => report.longitude!;
}

int _fitZoom(List<_ProjectedReport> points, double width, double height) {
  if (points.length == 1) return 14;
  for (var zoom = 17; zoom >= 3; zoom--) {
    final worldSize = 256 * math.pow(2, zoom).toDouble();
    final xs = points.map((point) => _worldX(point.longitude, worldSize));
    final ys = points.map((point) => _worldY(point.latitude, worldSize));
    final spanX = xs.reduce(math.max) - xs.reduce(math.min);
    final spanY = ys.reduce(math.max) - ys.reduce(math.min);
    if (spanX + 180 <= width && spanY + 180 <= height) return zoom;
  }
  return 3;
}

double _worldX(double longitude, double worldSize) =>
    (longitude + 180) / 360 * worldSize;

double _worldY(double latitude, double worldSize) {
  final limited = latitude.clamp(-85.05112878, 85.05112878);
  final radians = limited * math.pi / 180;
  final mercator = math.log(math.tan(math.pi / 4 + radians / 2));
  return (1 - mercator / math.pi) / 2 * worldSize;
}

bool _hasCoordinates(AdminReport report) =>
    report.latitude != null &&
    report.longitude != null &&
    report.latitude!.isFinite &&
    report.longitude!.isFinite &&
    report.latitude! >= -90 &&
    report.latitude! <= 90 &&
    report.longitude! >= -180 &&
    report.longitude! <= 180;

Color _categoryColor(String category) {
  final name = category.toLowerCase();
  if (name.contains('banjir') || name.contains('tsunami')) {
    return const Color(0xFF1570EF);
  }
  if (name.contains('gempa')) return const Color(0xFFB54708);
  if (name.contains('longsor')) return const Color(0xFF7A5AF8);
  if (name.contains('kebakaran') || name.contains('erupsi')) {
    return const Color(0xFFD92D20);
  }
  if (name.contains('angin')) return const Color(0xFF039855);
  final palette = <Color>[
    const Color(0xFF1769AA),
    const Color(0xFF6941C6),
    const Color(0xFFB54708),
    const Color(0xFF067647),
  ];
  return palette[category.hashCode.abs() % palette.length];
}

String _statusLabel(String status) => switch (status) {
  'menunggu' => 'Menunggu',
  'diverifikasi' => 'Diverifikasi',
  'diproses' => 'Diproses',
  'selesai' => 'Selesai',
  'ditolak' => 'Ditolak',
  _ => status,
};

String _formatDate(DateTime? date) {
  if (date == null) return '-';
  final local = date.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  return '$day/$month/${local.year}';
}
