import 'reporter_bell.dart';
import 'api_config.dart' as inboxConfig;
import 'report_detail_page.dart' as inboxDetail;
import 'package:flutter/material.dart';

import 'widgets/app_asset_icon.dart';

import 'auth_state.dart';
import 'local_profile_state.dart';
import 'map_navigation_utils.dart';
import 'map/map_models.dart';
import 'map/osm_map_view.dart';
import 'repositories/report_repository.dart';
import 'services/api_client.dart';
import 'report_flow_page.dart' show ReportStore;
import 'report_presentation_utils.dart' show formatReportDate;

const _homeBlue = Color(0xFF1967C5);
const _homeNavy = Color(0xFF1B2B44);
const _homeMuted = Color(0xFF69778C);
const _homeCanvas = Color(0xFFF4F7FA);
const _homeSosRed = Color(0xFFB71C1C);

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? _selectedMapReportId;
  final ReportRepository _reportRepository = ReportRepository();
  List<DisasterMapReport> _ownedReports = const [];
  int? _ownedReportTotal;
  int _ownedProcessingCount = 0;
  bool _ownedReportsLoading = true;
  String? _ownedReportsError;

  @override
  void initState() {
    super.initState();
    _loadPublicReports();
    _loadOwnedReports();
  }

  Future<void> _loadPublicReports() async {
    try {
      await _reportRepository.fetchPublicReports();
    } catch (_) {
      // The public response has no consumer on this page.
    }
  }

  Future<void> _loadOwnedReports() async {
    final token = AuthState.instance.token;
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      setState(() => _ownedReportsLoading = false);
      return;
    }
    try {
      final reports = <DisasterMapReport>[];
      var page = 1;
      ReportPage? pageData;
      do {
        pageData = await _reportRepository.fetchReports(page: page);
        reports.addAll(pageData.items.map(serverReportToMapReport));
        final lastPage = pageData.lastPage ?? page;
        if (page >= lastPage) break;
        page++;
      } while (true);
      if (!mounted) return;
      setState(() {
        _ownedReports = reports;
        _ownedReportTotal = pageData?.total ?? reports.length;
        _ownedProcessingCount = reports
            .where((report) => report.status.toLowerCase() == 'diproses')
            .length;
        _ownedReportsLoading = false;
        _ownedReportsError = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _ownedReportsLoading = false;
        _ownedReportsError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _ownedReportsLoading = false;
        _ownedReportsError = 'Ringkasan laporan tidak dapat dimuat.';
      });
    }
  }

  DisasterMapReport? get _selectedMapReport {
    for (final report in _homeMapReports) {
      if (report.id == _selectedMapReportId) return report;
    }
    return null;
  }

  List<DisasterMapReport> get _homeMapReports => [
    ..._ownedReports.where(
      (report) => hasValidMapCoordinates(
        report.coordinate?.latitude,
        report.coordinate?.longitude,
      ),
    ),
  ];

  List<DisasterMapReport> get _homeLatestReports => [..._ownedReports];

  void _message(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _goToLanding(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _openHome(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
  }

  void _selectNavigationMenu(BuildContext context, String label) {
    switch (label) {
      case 'Beranda':
        _openHome(context);
      case 'Peta Bencana':
        _openMap(context);
      case 'Riwayat':
        Navigator.of(context).pushNamed('/history');
      case 'Bantuan':
        Navigator.of(context).pushNamed('/help');
      case 'Profil':
        Navigator.of(context).pushNamed('/profile');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _homeCanvas,
    body: Column(
      children: [
        _navbar(context),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        constraints.maxWidth < 600
                            ? 16
                            : constraints.maxWidth < 1120
                            ? 28
                            : 60,
                        constraints.maxWidth < 600 ? 24 : 30,
                        constraints.maxWidth < 600
                            ? 16
                            : constraints.maxWidth < 1120
                            ? 28
                            : 60,
                        16,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedBuilder(
                              animation: AuthState.instance,
                              builder: (context, _) => Text(
                                'Halo, ${_firstName(AuthState.instance.user?.name)}',
                                style: const TextStyle(
                                  color: _homeNavy,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Semoga harimu tetap baik.',
                              style: TextStyle(color: _homeMuted, fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                    ),
                    LayoutBuilder(
                      builder: (context, box) {
                        final padding = EdgeInsets.fromLTRB(
                          box.maxWidth < 600
                              ? 16
                              : box.maxWidth < 1120
                              ? 28
                              : 60,
                          0,
                          box.maxWidth < 600
                              ? 16
                              : box.maxWidth < 1120
                              ? 28
                              : 60,
                          40,
                        );
                        final stacked = box.maxWidth < 1080;
                        final compactBanner = box.maxWidth < 620;
                        final sidebarWidth = (box.maxWidth * 0.31)
                            .clamp(320.0, 380.0)
                            .toDouble();
                        return Padding(
                          padding: padding,
                          child: stacked
                              ? Column(
                                  children: [
                                    _mainColumn(context, compactBanner),
                                    const SizedBox(height: 22),
                                    _sideColumn(context),
                                  ],
                                )
                              : Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: _mainColumn(
                                        context,
                                        compactBanner,
                                      ),
                                    ),
                                    const SizedBox(width: 28),
                                    SizedBox(
                                      width: sidebarWidth,
                                      child: _sideColumn(context),
                                    ),
                                  ],
                                ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    const HomeFooter(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _navbar(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 1120;
        final horizontalPadding = compact
            ? (constraints.maxWidth < 400 ? 8.0 : 20.0)
            : 36.0;
        final logoWidth = compact
            ? (constraints.maxWidth - horizontalPadding * 2 - 148)
                  .clamp(0.0, 190.0)
                  .toDouble()
            : 205.0;
        final roomForUserName =
            constraints.maxWidth - horizontalPadding * 2 - logoWidth - 148;
        return Container(
          height: 74,
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Color(0xFFE4EAF1))),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => _goToLanding(context),
                child: Image.asset(
                  'assets/lapor_bencana_logo.png',
                  width: logoWidth,
                  height: 42,
                  fit: BoxFit.contain,
                ),
              ),
              const Spacer(),
              if (!compact) ...[
                _navItem(context, 'Beranda', active: true),
                _navItem(
                  context,
                  'Peta Bencana',
                  onPressed: () => _openMap(context),
                ),
                _navItem(
                  context,
                  'Riwayat',
                  onPressed: () => Navigator.of(context).pushNamed('/history'),
                ),
                _navItem(
                  context,
                  'Bantuan',
                  onPressed: () => Navigator.of(context).pushNamed('/help'),
                ),
                _navItem(
                  context,
                  'Profil',
                  onPressed: () => Navigator.of(context).pushNamed('/profile'),
                ),
                const SizedBox(width: 26),
                ReporterBell(
                  base: inboxConfig.ApiConfig.baseUrl,
                  token: () async => AuthState.instance.token,
                  detail: (id) async => inboxDetail.ReportDetailPage(reportId: id),
                ),
                const SizedBox(width: 8),
                _userMenu(compact: false),
              ] else ...[
                PopupMenuButton<String>(
                  tooltip: 'Menu navigasi',
                  icon: const Icon(Icons.menu, color: _homeNavy),
                  onSelected: (label) => _selectNavigationMenu(context, label),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'Beranda', child: Text('Beranda')),
                    PopupMenuItem(
                      value: 'Peta Bencana',
                      child: Text('Peta Bencana'),
                    ),
                    PopupMenuItem(value: 'Riwayat', child: Text('Riwayat')),
                    PopupMenuItem(value: 'Bantuan', child: Text('Bantuan')),
                    PopupMenuItem(value: 'Profil', child: Text('Profil')),
                  ],
                ),
                ReporterBell(
                  base: inboxConfig.ApiConfig.baseUrl,
                  token: () async => AuthState.instance.token,
                  detail: (id) async => inboxDetail.ReportDetailPage(reportId: id),
                ),
                _userMenu(compact: roomForUserName < 36),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _userMenu({required bool compact}) => AnimatedBuilder(
    animation: Listenable.merge([
      AuthState.instance,
      LocalProfileState.instance,
    ]),
    builder: (context, _) {
      final profile = LocalProfileState.instance;
      final userName = AuthState.instance.user?.name.trim() ?? '';
      final displayName = userName.isEmpty ? profile.navigationName : userName;
      final initial = displayName.isEmpty ? 'A' : displayName[0].toUpperCase();
      final ImageProvider<Object>? image = profile.photoBytes != null
          ? MemoryImage(profile.photoBytes!)
          : profile.photoUrl == null || profile.photoUrl!.isEmpty
          ? null
          : NetworkImage(profile.photoUrl!);
      return PopupMenuButton<String>(
        tooltip: 'Menu akun',
        onSelected: (value) async {
          if (value != 'logout') return;
          await AuthState.instance.logout();
          if (!context.mounted) return;
          Navigator.of(context)
              .pushNamedAndRemoveUntil('/landing', (route) => false);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Anda telah keluar.')));
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'logout', child: Text('Logout')),
        ],
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: compact ? 18 : 20,
              backgroundColor: _homeNavy,
              backgroundImage: image,
              child: image == null
                  ? Text(initial, style: const TextStyle(color: Colors.white))
                  : null,
            ),
            if (!compact) ...[
              const SizedBox(width: 8),
              Text(
                displayName,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  color: _homeNavy,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      );
    },
  );

  void _openMap(BuildContext context) =>
      Navigator.of(context).pushNamed('/map');

  String _firstName(String? name) {
    final value = name?.trim() ?? '';
    if (value.isEmpty) return 'Pengguna';
    return value.split(RegExp(r'\s+')).first;
  }

  Future<void> _openSelectedMapReport() async {
    final report = _selectedMapReport;
    if (report == null) {
      _message(context, 'Pilih marker laporan untuk melihat lokasinya.');
      return;
    }
    if (!mounted) return;
    _openMap(context);
  }

  void _selectMapReport(DisasterMapReport report) {
    setState(() => _selectedMapReportId = report.id);
  }

  Future<void> _openReportInGoogleMaps(DisasterMapReport report) async {
    await _openCoordinatesInGoogleMaps(report.coordinate);
  }

  Future<void> _openCoordinatesInGoogleMaps(MapCoordinate? coordinate) async {
    if (coordinate == null ||
        !hasValidMapCoordinates(coordinate.latitude, coordinate.longitude)) {
      _message(context, 'Lokasi laporan belum tersedia.');
      return;
    }
    final opened = await openGoogleMapsDirections(
      latitude: coordinate.latitude,
      longitude: coordinate.longitude,
    );
    if (!mounted) return;
    _message(
      context,
      opened
          ? 'Verifikasi kondisi jalan dan keamanan rute dengan petugas.'
          : 'Google Maps gagal dibuka. Izinkan pop-up lalu coba lagi.',
    );
  }

  void _openReportStatus(DisasterMapReport report) {
    Navigator.of(context).pushNamed('/report/status', arguments: report);
  }

  Widget _navItem(
    BuildContext context,
    String label, {
    bool active = false,
    VoidCallback? onPressed,
  }) => TextButton(
    onPressed:
        onPressed ??
        (active
            ? null
            : () => _message(context, 'Menu $label belum tersedia.')),
    style: TextButton.styleFrom(
      foregroundColor: active ? _homeBlue : _homeMuted,
      textStyle: TextStyle(
        fontFamily: 'Poppins',
        fontWeight: active ? FontWeight.bold : FontWeight.normal,
        fontSize: 15,
      ),
    ),
    child: Text(label),
  );

  Widget _mainColumn(BuildContext context, bool mobile) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _reportBanner(context, mobile),
      const SizedBox(height: 20),
      _shortcuts(context, mobile),
      const SizedBox(height: 28),
      _recentReports(context),
    ],
  );

  Widget _reportBanner(BuildContext context, bool mobile) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: mobile ? 20 : 30,
      vertical: mobile ? 18 : 20,
    ),
    decoration: BoxDecoration(
      color: const Color(0xFFE4F1FD),
      borderRadius: BorderRadius.circular(16),
    ),
    child: mobile
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _bannerCopy(),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [_reportButton(context), _sosButton(context)],
              ),
            ],
          )
        : Row(
            children: [
              const AppAssetIcon('home/reporting', size: 44),
              const SizedBox(width: 16),
              Expanded(child: _bannerCopy()),
              const SizedBox(width: 16),
              _reportButton(context),
              const SizedBox(width: 10),
              _sosButton(context),
            ],
          ),
  );

  Widget _bannerCopy() => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Laporkan Korban Bencana',
        style: TextStyle(
          color: Color(0xFF173D63),
          fontSize: 19,
          fontWeight: FontWeight.w800,
        ),
      ),
      SizedBox(height: 5),
      Text(
        'Bantu kami dengan informasi korban dan kondisi bencana di sekitar Anda',
        style: TextStyle(color: _homeMuted, fontSize: 13.5),
      ),
    ],
  );

  Widget _reportButton(BuildContext context) => FilledButton(
    onPressed: () => Navigator.of(context).pushNamed('/report/location'),
    style: FilledButton.styleFrom(
      backgroundColor: _homeBlue,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      shape: const StadiumBorder(),
    ),
    child: const Text(
      'Buat laporan →',
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
    ),
  );

  Widget _sosButton(BuildContext context) => FilledButton(
    onPressed: () => Navigator.of(context).pushNamed('/sos'),
    style: FilledButton.styleFrom(
      backgroundColor: _homeSosRed,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.sos, size: 24),
        SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'SOS SAYA BUTUH BANTUAN',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 2),
            Text(
              'Kirim laporan darurat beserta lokasi',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500),
            ),
          ],
          ),
      ],
    ),
  );

  Widget _shortcuts(BuildContext context, bool mobile) {
    const shortcuts = [
      (asset: 'home/realtime_map', icon: null, label: 'Peta Bencana'),
      (asset: 'common/report', icon: null, label: 'Riwayat'),
      (asset: 'home/targeted_aid', icon: null, label: 'Bantuan'),
      (asset: null, icon: Icons.person_outline, label: 'Profil'),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 520 ? 2 : 4;
        final gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: 14,
          children: [
            for (final shortcut in shortcuts)
              SizedBox(
                width: width,
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      if (shortcut.label == 'Peta Bencana') {
                        _openMap(context);
                      } else if (shortcut.label == 'Riwayat') {
                        Navigator.of(context).pushNamed('/history');
                      } else if (shortcut.label == 'Bantuan') {
                        Navigator.of(context).pushNamed('/help');
                      } else if (shortcut.label == 'Profil') {
                        Navigator.of(context).pushNamed('/profile');
                      } else {
                        _message(
                          context,
                          'Halaman ${shortcut.label} belum tersedia.',
                        );
                      }
                    },
                    child: Container(
                      height: 88,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFDCE5EF)),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: const Color(0xFF073C78),
                            child: shortcut.asset != null
                                ? AppAssetIcon(shortcut.asset!, size: 23)
                                : Icon(
                                    shortcut.icon!,
                                    color: Colors.white,
                                    size: 23,
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              shortcut.label,
                              style: const TextStyle(
                                color: _homeNavy,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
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
  }

  Widget _recentReports(BuildContext context) => AnimatedBuilder(
    animation: ReportStore.revision,
    builder: (context, _) {
      final reports = _homeLatestReports;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Laporan Terbaru',
                  style: TextStyle(
                    color: _homeNavy,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pushNamed('/history'),
                child: const Text('Lihat Semua →'),
              ),
            ],
          ),
          if (_ownedReportsLoading) ...[
            const SizedBox(height: 4),
            const Text(
              'Memuat laporan Anda dari server...',
              style: TextStyle(color: _homeMuted, fontSize: 12),
            ),
          ] else if (_ownedReportsError != null) ...[
            const SizedBox(height: 4),
            Text(
              _ownedReportsError!,
              style: const TextStyle(color: _homeMuted, fontSize: 12),
            ),
          ],
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFDCE5EF)),
              borderRadius: BorderRadius.circular(14),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: constraints.maxWidth < 900
                      ? 900
                      : constraints.maxWidth,
                  child: Column(
                    children: [
                      const Row(
                        children: [
                          SizedBox(width: 76),
                          Expanded(flex: 2, child: _TableHeading('JENIS')),
                          Expanded(flex: 4, child: _TableHeading('LOKASI')),
                          Expanded(flex: 2, child: _TableHeading('TERDAMPAK')),
                          Expanded(flex: 2, child: _TableHeading('TANGGAL')),
                          Expanded(flex: 2, child: _TableHeading('STATUS')),
                        ],
                      ),
                      const Divider(height: 12, color: Color(0xFFEDF1F5)),
                      for (var index = 0; index < reports.length; index++) ...[
                        if (index > 0)
                          const Divider(height: 12, color: Color(0xFFEDF1F5)),
                        _reportRow(reports[index]),
                      ],
                      if (reports.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('Belum ada laporan.'),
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

  Widget _reportRow(DisasterMapReport report) => SizedBox(
    height: 76,
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: _reportImage(report, width: 60, height: 58),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Text(
            report.hazard,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _homeNavy,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: Tooltip(
            message:
                hasValidMapCoordinates(
                  report.coordinate?.latitude,
                  report.coordinate?.longitude,
                )
                ? 'Buka lokasi di Google Maps'
                : 'Koordinat lokasi belum tersedia',
            child: InkWell(
              onTap:
                  hasValidMapCoordinates(
                    report.coordinate?.latitude,
                    report.coordinate?.longitude,
                  )
                  ? () => _openReportInGoogleMaps(report)
                  : null,
              child: Text(
                report.location,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _homeNavy),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            '${report.victimCount} orang terdampak',
            maxLines: 2,
            overflow: TextOverflow.visible,
            style: const TextStyle(color: _homeNavy),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            _displayReportDate(report.date),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _homeNavy),
          ),
        ),
        Expanded(
          flex: 2,
          child: InkWell(
            onTap: () => _openReportStatus(report),
            child: Text(
              _statusLabel(report.status),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _statusLabel(report.status) == 'Selesai'
                    ? const Color(0xFF168341)
                    : const Color(0xFF073C78),
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _reportImage(
    DisasterMapReport report, {
    required double width,
    required double height,
  }) {
    final imageUrl = report.imageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return Image.network(
        imageUrl,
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

  String _statusLabel(String status) {
    switch (status.trim().toLowerCase()) {
      case 'menunggu':
      case 'dikirim':
        return 'Menunggu';
      case 'diverifikasi':
        return 'Diverifikasi';
      case 'diproses':
      case 'diproses ':
        return 'Diproses';
      case 'selesai':
        return 'Selesai';
      case 'ditolak':
        return 'Ditolak';
      default:
        return status.isEmpty ? 'Menunggu' : status;
    }
  }

  String _displayReportDate(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value.isEmpty ? 'Tanggal belum tersedia' : value;
    return formatReportDate(parsed.toLocal());
  }

  Widget _sideColumn(BuildContext context) => Column(
    children: [_summaryCard(), const SizedBox(height: 20), _mapCard(context)],
  );

  Widget _summaryCard() => AnimatedBuilder(
    animation: ReportStore.revision,
    builder: (context, _) {
      final reports = _ownedReports;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ringkasan Laporan',
              style: TextStyle(
                color: Color(0xFF173D63),
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SummaryMetric(
                    '${_ownedReportTotal ?? reports.length}',
                    'Total Laporan',
                  ),
                ),
                Container(width: 1, height: 60, color: Color(0xFFEDF1F5)),
                Expanded(
                  child: _SummaryMetric(
                    '$_ownedProcessingCount',
                    'Sedang Diproses',
                    valueColor: Color(0xFFFF8A00),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );

  Widget _mapCard(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
    decoration: _cardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Peta Sekitar Anda',
                style: TextStyle(
                  color: Color(0xFF173D63),
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TextButton(
              onPressed: () => _openMap(context),
              child: const Text('Lihat peta'),
            ),
          ],
        ),
        if (_ownedReportsLoading)
          const Text(
            'Memuat lokasi laporan Anda...',
            style: TextStyle(color: _homeMuted, fontSize: 12),
          )
        else if (_homeMapReports.isEmpty)
          const Text(
            'Belum ada lokasi laporan yang dapat ditampilkan.',
            style: TextStyle(color: _homeMuted, fontSize: 12),
          ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) => AnimatedBuilder(
            animation: ReportStore.revision,
            builder: (context, _) => OsmMapView(
              height: (constraints.maxWidth / 1.6)
                  .clamp(190.0, 320.0)
                  .toDouble(),
              initialCenter: const MapCoordinate(-2.3, 117.5),
              initialZoom: 3,
              borderRadius: 10,
              reportMarkers: _homeMapReports,
              clusterReports: true,
              allowParentScrollGestures: true,
              onMapTap: () => _openMap(context),
              onReportSelected: _selectMapReport,
            ),
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final instruction = Text(
              _selectedMapReport == null
                  ? 'Pilih marker laporan untuk melihat lokasinya.'
                  : !hasValidMapCoordinates(
                      _selectedMapReport!.coordinate?.latitude,
                      _selectedMapReport!.coordinate?.longitude,
                    )
                  ? 'Koordinat laporan belum tersedia.'
                  : _selectedMapReport!.isSimulation
                  ? 'Lokasi contoh ini ditandai sebagai simulasi.'
                  : '${_selectedMapReport!.hazard} · '
                        '${_selectedMapReport!.location} · '
                        '${_selectedMapReport!.victimCount} orang terdampak',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _homeMuted, fontSize: 11),
            );
            final mapsButton = OutlinedButton.icon(
              onPressed:
                  !hasValidMapCoordinates(
                    _selectedMapReport?.coordinate?.latitude,
                    _selectedMapReport?.coordinate?.longitude,
                  )
                  ? null
                  : _openSelectedMapReport,
              icon: const Icon(Icons.map_outlined, size: 16),
              label: const Text('Lihat di Peta'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _homeBlue,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
            );
            if (constraints.maxWidth < 420) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [instruction, const SizedBox(height: 8), mapsButton],
              );
            }
            return Row(
              children: [
                Expanded(child: instruction),
                const SizedBox(width: 8),
                mapsButton,
              ],
            );
          },
        ),
      ],
    ),
  );

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    border: Border.all(color: const Color(0xFFDCE5EF)),
    borderRadius: BorderRadius.circular(16),
  );
}

class HomeFooter extends StatelessWidget {
  const HomeFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return Container(
      width: double.infinity,
      color: const Color(0xFF1D2A3D),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 18 : 36,
        vertical: 18,
      ),
      child: const Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 8,
        children: [
          Text(
            '© 2026 Lapor Bencana — Bersama Melindungi Korban Bencana',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _FooterLink(label: 'Kebijakan Privasi', route: '/privacy'),
              Text(
                ' · ',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              _FooterLink(label: 'Syarat Layanan', route: '/terms'),
            ],
          ),
        ],
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.label, required this.route});

  final String label;
  final String route;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => Navigator.of(context).pushNamed(route),
    child: Text(
      label,
      style: const TextStyle(color: Colors.white70, fontSize: 13),
    ),
  );
}

class HomeFooterScrollView extends StatelessWidget {
  const HomeFooterScrollView({
    required this.child,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, _) => CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(padding: padding, child: child),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: const HomeFooter(),
          ),
        ),
      ],
    ),
  );
}

class _TableHeading extends StatelessWidget {
  const _TableHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(
      color: _homeBlue,
      fontSize: 13,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric(this.value, this.label, {this.valueColor = _homeNavy});

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _homeMuted, fontSize: 12),
        ),
      ],
    ),
  );
}
