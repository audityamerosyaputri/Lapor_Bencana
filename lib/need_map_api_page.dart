import 'package:flutter/material.dart';

import 'home_page.dart' show HomeFooterScrollView;
import 'map/map_models.dart';
import 'map/osm_map_view.dart';
import 'repositories/report_repository.dart';
import 'report_flow_page.dart' show ReportNavbar;
import 'services/external_navigation.dart';
import 'services/api_client.dart';
import 'widgets/app_asset_icon.dart';

const _needMapBlue = Color(0xFF1768C1);
const _needMapNavy = Color(0xFF17385D);
const _needMapMuted = Color(0xFF8193AA);
const _needMapBorder = Color(0xFFDCE5EF);

class NeedMapApiPage extends StatefulWidget {
  const NeedMapApiPage({this.initialReportId, super.key});

  final String? initialReportId;

  @override
  State<NeedMapApiPage> createState() => _NeedMapApiPageState();
}

class _NeedMapApiPageState extends State<NeedMapApiPage> {
  final _repository = ReportRepository();
  final _mapController = OsmMapController(
    initialCenter: MapCoordinate(-3, 118),
    initialZoom: 5,
  );
  final _searchController = TextEditingController();
  List<DisasterMapReport> _reports = const [];
  bool _loading = true;
  String? _error;
  String _filter = 'Semua Kebutuhan';
  String _query = '';
  String? _selectedId;

  static const _filters = [
    'Semua Kebutuhan',
    'Air',
    'Makanan',
    'Obat-obatan',
    'Pakaian',
    'Selimut',
    'Tempat Pengungsian',
    'Kebutuhan Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    try {
      final page = await _repository.fetchPublicReports();
      final reports = page.items
          .map(serverReportToMapReport)
          .where(
            (report) =>
                report.coordinate != null && report.needs.any(_isActiveNeed),
          )
          .toList(growable: false);
      if (!mounted) return;
      setState(() {
        final selected = widget.initialReportId;
        _reports = selected == null
            ? reports
            : [
                ...reports.where((report) => report.id == selected),
                ...reports.where((report) => report.id != selected),
              ];
        _loading = false;
        _error = null;
        _selectedId =
            selected != null && reports.any((report) => report.id == selected)
            ? selected
            : (reports.isEmpty ? null : reports.first.id);
      });
      DisasterMapReport? initialReport;
      for (final report in reports) {
        if (report.id == widget.initialReportId) initialReport = report;
      }
      if (initialReport == null &&
          widget.initialReportId == null &&
          reports.isNotEmpty) {
        initialReport = reports.first;
      }
      if (initialReport?.coordinate != null) {
        _mapController.moveTo(initialReport!.coordinate!, zoom: 12);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Kebutuhan bantuan tidak dapat dimuat.';
      });
    }
  }

  bool _isActiveNeed(MapAidNeed need) {
    final status = need.status?.trim().toLowerCase();
    return status == 'dibutuhkan' || status == 'diproses';
  }

  List<DisasterMapReport> get _visibleReports => _reports
      .where((report) {
        final needs = report.needs.where(_isActiveNeed);
        final matchesNeed =
            _filter == 'Semua Kebutuhan' ||
            needs.any((need) => _needCategory(need.itemName) == _filter);
        final query = _query.trim().toLowerCase();
        return matchesNeed &&
            (query.isEmpty ||
                report.location.toLowerCase().contains(query) ||
                report.hazard.toLowerCase().contains(query) ||
                needs.any(
                  (need) => need.itemName.toLowerCase().contains(query),
                ));
      })
      .toList(growable: false);

  String _needCategory(String name) {
    final value = name.trim().toLowerCase();
    if (value.contains('air') || value.contains('minum')) return 'Air';
    if (value.contains('makan') || value.contains('beras')) return 'Makanan';
    if (value.contains('obat') || value.contains('medis')) return 'Obat-obatan';
    if (value.contains('pakaian') || value.contains('baju')) return 'Pakaian';
    if (value.contains('selimut')) return 'Selimut';
    if (value.contains('pengungsian') || value.contains('tenda')) {
      return 'Tempat Pengungsian';
    }
    return 'Kebutuhan Lainnya';
  }

  String _needIcon(String name) => needIconAsset(name);

  Color _needColor(String name) => switch (_needCategory(name)) {
    'Air' => const Color(0xFF1768C1),
    'Makanan' => const Color(0xFFC47716),
    'Obat-obatan' => const Color(0xFFC43D4F),
    'Pakaian' => const Color(0xFF25835A),
    'Selimut' => const Color(0xFF6654A3),
    'Tempat Pengungsian' => const Color(0xFF315B82),
    _ => const Color(0xFF52677F),
  };

  Future<void> _openDirections(DisasterMapReport report) async {
    final coordinate = report.coordinate;
    if (coordinate == null) return;
    final destination = '${coordinate.latitude},${coordinate.longitude}';
    final url = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': destination,
    });
    final opened = await openExternalUrl(url.toString());
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka Google Maps.')),
      );
    }
  }

  void _select(DisasterMapReport report) {
    setState(() => _selectedId = report.id);
    final point = report.coordinate;
    if (point != null) _mapController.moveTo(point, zoom: 12);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF3F6FA),
    body: Column(
      children: [
        ReportNavbar(
          activeMenu: 'Peta Kebutuhan',
          onLogoTap: () => Navigator.of(context).pushNamed('/home'),
          onHomeTap: () => Navigator.of(context).pushNamed('/home'),
        ),
        Expanded(
          child: HomeFooterScrollView(
            padding: const EdgeInsets.fromLTRB(40, 26, 40, 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextButton.icon(
                  onPressed: () => Navigator.of(context).pushNamed('/map'),
                  icon: const Icon(Icons.arrow_back, size: 17),
                  label: const Text('Kembali ke Peta Bencana'),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Peta Kebutuhan',
                  style: TextStyle(
                    color: _needMapBlue,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Pantau lokasi bencana yang membutuhkan bantuan dan jenis kebutuhan yang tersedia.',
                  style: TextStyle(color: _needMapMuted, fontSize: 13),
                ),
                const SizedBox(height: 15),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final filter in _filters)
                      ChoiceChip(
                        label: Text(filter),
                        avatar: AppAssetIcon(_filterIcon(filter), size: 16),
                        selected: _filter == filter,
                        onSelected: (_) => setState(() => _filter = filter),
                        selectedColor: _needMapBlue,
                        showCheckmark: false,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: _filter == filter
                              ? _needMapBlue
                              : _needMapBorder,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        labelStyle: TextStyle(
                          color: _filter == filter
                              ? Colors.white
                              : _needMapNavy,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: 'Cari lokasi, jenis bencana, atau kebutuhan...',
                      prefixIcon: const Icon(
                        Icons.search,
                        color: _needMapMuted,
                        size: 19,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _needMapBorder),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 1120) {
                      return SizedBox(
                        height: 660,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 24, child: _locationsPanel()),
                            const SizedBox(width: 16),
                            Expanded(flex: 52, child: _mapPanel()),
                            const SizedBox(width: 16),
                            Expanded(flex: 26, child: _listPanel()),
                          ],
                        ),
                      );
                    }
                    if (constraints.maxWidth >= 760) {
                      return Column(
                        children: [
                          SizedBox(
                            height: 620,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(flex: 6, child: _mapPanel()),
                                const SizedBox(width: 14),
                                Expanded(flex: 4, child: _listPanel()),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(height: 320, child: _locationsPanel()),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        SizedBox(height: 390, child: _mapPanel()),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 480,
                          child: _listPanel(showContact: false),
                        ),
                        const SizedBox(height: 12),
                        _emergencyCard(),
                        const SizedBox(height: 12),
                        SizedBox(height: 360, child: _locationsPanel()),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  String _filterIcon(String filter) => needIconAsset(filter);

  String _disasterIcon(String hazard) => disasterIconAsset(hazard);

  String _dateLabel(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) {
      return value.isEmpty ? 'Tanggal tidak tersedia' : value.split('T').first;
    }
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Widget _locationsPanel() {
    final reports = _visibleReports;
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Daftar Lokasi Kebutuhan',
                  style: TextStyle(
                    color: _needMapNavy,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${reports.length} ${reports.length == 1 ? 'laporan' : 'laporan'} dengan kebutuhan aktif',
                  style: const TextStyle(color: _needMapMuted, fontSize: 11),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(_error!, textAlign: TextAlign.center),
                    ),
                  )
                : reports.isEmpty
                ? const Center(
                    child: Text(
                      'Tidak ada lokasi sesuai filter.',
                      style: TextStyle(color: _needMapMuted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                    itemCount: reports.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 7),
                    itemBuilder: (context, index) =>
                        _locationTile(reports[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _locationTile(DisasterMapReport report) {
    final selected = report.id == _selectedId;
    final needCount = report.needs.where(_isActiveNeed).length;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _select(report),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFEAF3FE) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? _needMapBlue : _needMapBorder,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              AppAssetIcon(_disasterIcon(report.hazard), size: 21),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            report.hazard,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _needMapNavy,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '$needCount kebutuhan',
                          style: const TextStyle(
                            color: _needMapBlue,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      report.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _needMapMuted,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const AppAssetIcon('common/calendar', size: 12),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            _dateLabel(report.date),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _needMapMuted,
                              fontSize: 10,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: _needMapMuted,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  DisasterMapReport? _selectedReport() {
    for (final report in _visibleReports) {
      if (report.id == _selectedId) return report;
    }
    return null;
  }

  Widget _listPanel({bool showContact = true}) {
    if (_loading) {
      return _panel(const Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return _panel(Center(child: Text(_error!, textAlign: TextAlign.center)));
    }
    final selected = _selectedReport();
    final needs =
        selected?.needs
            .where(_isActiveNeed)
            .where(
              (need) =>
                  _filter == 'Semua Kebutuhan' ||
                  _needCategory(need.itemName) == _filter,
            )
            .toList(growable: false) ??
        const <MapAidNeed>[];
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 17, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Kebutuhan Aktif (${needs.length})',
                    style: const TextStyle(
                      color: _needMapNavy,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              children: [
                if (selected == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      'Pilih lokasi untuk melihat kebutuhan aktif.',
                      style: TextStyle(color: _needMapMuted),
                    ),
                  )
                else if (needs.isEmpty)
                  _emptyNeedsState()
                else
                  for (final need in needs) _needCard(need),
                if (showContact) ...[
                  const SizedBox(height: 16),
                  _emergencyCard(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      title,
      style: const TextStyle(
        color: _needMapNavy,
        fontSize: 13,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _emptyNeedsState() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 18, 12, 22),
    child: Column(
      children: [
        Icon(Icons.inventory_2_outlined, size: 30, color: _needMapMuted),
        const SizedBox(height: 9),
        const Text(
          'Tidak ada kebutuhan aktif',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _needMapNavy,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Laporan ini belum memiliki kebutuhan bantuan yang sedang dibutuhkan.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _needMapMuted, fontSize: 11, height: 1.35),
        ),
      ],
    ),
  );

  Widget _needCard(MapAidNeed need) => Container(
    margin: const EdgeInsets.only(bottom: 7),
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: _needMapBorder),
    ),
    child: Row(
      children: [
        AppAssetIcon(_needIcon(need.itemName), size: 19),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                need.itemName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _needMapNavy,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                _quantityText(need),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _needMapMuted, fontSize: 11),
              ),
              const SizedBox(height: 5),
              _needStatusBadge(_needStatus(need.status)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _needStatusBadge(String status) {
    final processing = status == 'Diproses';
    final color = processing
        ? const Color(0xFF8A5A00)
        : const Color(0xFF1768C1);
    final background = processing
        ? const Color(0xFFFFF3D6)
        : const Color(0xFFEAF3FE);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _emergencyCard() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _sectionTitle('Kontak Darurat'),
      LayoutBuilder(
        builder: (context, constraints) {
          final cardWidth = (constraints.maxWidth - 8) / 2;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _emergencyNumber(
                Icons.phone_in_talk_outlined,
                '112',
                'Darurat Nasional',
                width: cardWidth,
              ),
              _emergencyNumber(
                Icons.radar_outlined,
                '115',
                'Basarnas / SAR',
                width: cardWidth,
              ),
              _emergencyNumber(
                Icons.medical_services_outlined,
                '119',
                'Ambulans',
                width: cardWidth,
              ),
              _emergencyNumber(
                Icons.warning_amber_outlined,
                '117',
                'BNPB',
                width: cardWidth,
              ),
              _emergencyNumber(
                Icons.home_work_outlined,
                '(0751) 890721',
                'BPBD Sumatera Barat',
                width: cardWidth,
              ),
              _emergencyNumber(
                Icons.local_fire_department_outlined,
                '0811 6606 113',
                'Damkar Kota Padang',
                width: cardWidth,
              ),
            ],
          );
        },
      ),
      const SizedBox(height: 4),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          onPressed: () => Navigator.of(context).pushNamed('/help'),
          icon: const Icon(Icons.arrow_forward, size: 15),
          label: const Text('Lihat Semua Kontak'),
          style: TextButton.styleFrom(
            foregroundColor: _needMapBlue,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            textStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    ],
  );

  Widget _emergencyNumber(
    IconData icon,
    String number,
    String label, {
    required double width,
  }) => Container(
    width: width,
    constraints: const BoxConstraints(minHeight: 78),
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: const Color(0xFFF4F8FD),
      border: Border.all(color: _needMapBorder),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _needMapBlue, size: 17),
        const SizedBox(height: 3),
        Text(
          number,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: _needMapNavy,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _needMapMuted, fontSize: 10),
        ),
      ],
    ),
  );
  String _quantityText(MapAidNeed need) {
    final quantity = need.quantity;
    final unit = need.unit?.trim();
    if (quantity == null || quantity <= 0) {
      return 'Jumlah belum ditentukan';
    }
    return ['$quantity', if (unit != null && unit.isNotEmpty) unit].join(' ');
  }

  String _needStatus(String? status) => _statusLabel(status);

  String _statusLabel(String? status) => switch (status?.trim().toLowerCase()) {
    'diproses' => 'Diproses',
    'terpenuhi' => 'Terpenuhi',
    'dibatalkan' => 'Dibatalkan',
    _ => 'Dibutuhkan',
  };

  Widget _mapPanel() => LayoutBuilder(
    builder: (context, constraints) => ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: OsmMapView(
              controller: _mapController,
              reportMarkers: [
                for (final report in _visibleReports)
                  DisasterMapReport(
                    id: report.id,
                    hazard: report.hazard,
                    location: report.location,
                    coordinate: report.coordinate,
                    isSimulation: false,
                    victimCount: report.victimCount,
                    date: report.date,
                    status: report.status,
                    imageAsset: report.imageAsset,
                    imageUrl: report.imageUrl,
                    needs: report.needs,
                  ),
              ],
              markerAssetsByReportId: {
                for (final report in _visibleReports)
                  report.id: report.needs
                      .where(_isActiveNeed)
                      .map((need) => _needIcon(need.itemName))
                      .toList(growable: false),
              },
              markerColorsByReportId: {
                for (final report in _visibleReports)
                  report.id: _needColor(
                    report.needs.firstWhere(_isActiveNeed).itemName,
                  ),
              },
              selectedReportId: _selectedId,
              clusterReports: false,
              showReportTooltips: false,
              onReportSelected: _select,
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: Column(
              children: [
                _mapZoomButton(Icons.add, () => _mapController.zoomBy(1)),
                const SizedBox(height: 4),
                _mapZoomButton(Icons.remove, () => _mapController.zoomBy(-1)),
              ],
            ),
          ),
          if (_selectedReport() != null)
            Positioned(
              left: constraints.maxWidth >= 620 ? null : 12,
              right: 12,
              bottom: 12,
              child: Align(
                alignment: Alignment.bottomRight,
                child: SizedBox(
                  width: constraints.maxWidth >= 620
                      ? constraints.maxWidth * 0.46
                      : constraints.maxWidth - 24,
                  child: _selectedInfoCard(_selectedReport()!),
                ),
              ),
            ),
        ],
      ),
    ),
  );
  Widget _mapZoomButton(IconData icon, VoidCallback onPressed) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(9),
    elevation: 2,
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(
        width: 38,
        height: 38,
        child: Icon(icon, color: _needMapNavy, size: 20),
      ),
    ),
  );

  Widget _selectedInfoCard(DisasterMapReport report) {
    final needs = report.needs
        .where(_isActiveNeed)
        .where(
          (need) =>
              _filter == 'Semua Kebutuhan' ||
              _needCategory(need.itemName) == _filter,
        )
        .toList(growable: false);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                AppAssetIcon(_disasterIcon(report.hazard), size: 19),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    report.hazard,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _needMapNavy,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              report.location,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _needMapMuted, fontSize: 11),
            ),
            const SizedBox(height: 3),
            Text(
              'Dilaporkan: ${_dateLabel(report.date)}',
              style: const TextStyle(color: _needMapMuted, fontSize: 10),
            ),
            const Divider(height: 13),
            Text(
              'Kebutuhan Aktif (${needs.length})',
              style: const TextStyle(
                color: _needMapNavy,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            for (final need in needs.take(3))
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Row(
                  children: [
                    AppAssetIcon(_needIcon(need.itemName), size: 14),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${need.itemName} — ${_quantityText(need)} — ${_needStatus(need.status)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _needMapNavy,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: report.coordinate == null
                    ? null
                    : () => _openDirections(report),
                icon: const AppAssetIcon('common/location', size: 16),
                label: const Text('Gunakan Lokasi'),
                style: FilledButton.styleFrom(
                  backgroundColor: _needMapBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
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
    );
  }

  Widget _panel(Widget child) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _needMapBorder),
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );
}
