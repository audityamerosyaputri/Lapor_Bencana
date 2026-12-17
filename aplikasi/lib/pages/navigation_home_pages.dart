part of '../main.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key, required this.session});

  final AuthSession session;

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int tab = 0;
  final reports = <ReportData>[];
  ReportData? reportFocus;
  int mapFocusVersion = 0;
  bool _isLoadingReports = true;
  bool _isRestoringReports = false;
  String? _reportsError;

  @override
  void initState() {
    super.initState();
    _restoreReports();
  }

  Future<void> _restoreReports() async {
    if (_isRestoringReports) return;
    _isRestoringReports = true;
    if (mounted) {
      setState(() {
        _isLoadingReports = true;
        _reportsError = null;
      });
    }
    try {
      final savedReports = await _ReportStorage.load();
      if (!mounted) return;
      setState(() => _mergeReports(savedReports));

      try {
        final serverReports = await ambilLaporanDariApi();
        if (!mounted) return;
        setState(() {
          _mergeReports(serverReports);
          _reportsError = null;
        });
      } catch (error) {
        if (!mounted) return;
        setState(
          () => _reportsError = 'Gagal memuat riwayat dari server: $error',
        );
      }
    } finally {
      _isRestoringReports = false;
      if (mounted) setState(() => _isLoadingReports = false);
    }
  }

  void _mergeReports(Iterable<ReportData> incoming) {
    final byId = <String, ReportData>{
      for (final report in reports) report.id: report,
    };
    for (final report in incoming) {
      if (report.id.isNotEmpty) byId[report.id] = report;
    }
    final merged = byId.values.toList();
    merged.sort((left, right) {
      final leftDate = DateTime.tryParse(left.createdAt);
      final rightDate = DateTime.tryParse(right.createdAt);
      if (leftDate == null && rightDate == null) return 0;
      if (leftDate == null) return 1;
      if (rightDate == null) return -1;
      return rightDate.compareTo(leftDate);
    });
    reports
      ..clear()
      ..addAll(merged);
  }

  void openReport() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReportWizard(
          onViewMap: showReportOnMap,
          onSubmit: (r) {
            setState(() {
              reports.insert(0, r);
            });
          },
        ),
      ),
    ).then((_) {
      setState(() {});
    });
  }

  void showReportOnMap(ReportData report) {
    if (report.latitude == null || report.longitude == null) return;
    final shellRoute = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => route == shellRoute);
    setState(() {
      reportFocus = report;
      mapFocusVersion++;
      tab = 1;
    });
  }

  void openEmergencyAssistance() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SosOneTapPage(
          session: widget.session,
          onReportChanged: (report) {
            if (!mounted) return;
            setState(() {
              reports.removeWhere((existing) => existing.id == report.id);
              reports.insert(0, report);
            });
          },
          onRemoveLocalReport: (id) {
            if (!mounted) return;
            setState(() => reports.removeWhere((report) => report.id == id));
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(
        onReport: openReport,
        onEmergencyAssistance: openEmergencyAssistance,
        onTab: (v) => setState(() => tab = v),
        reports: reports,
        onViewMap: showReportOnMap,
      ),
      MapHubPage(
        onReport: openReport,
        onBack: () => setState(() => tab = 0),
        onViewMap: showReportOnMap,
        onUnauthorized: widget.session.logout,
        reports: reports,
        focusReport: reportFocus,
        focusVersion: mapFocusVersion,
      ),
      HistoryPage(
        reports: reports,
        onBack: () => setState(() => tab = 0),
        onViewMap: showReportOnMap,
        isLoading: _isLoadingReports,
        error: _reportsError,
        onRefresh: _restoreReports,
      ),
      _SyncedProfile(
        active: tab == 3,
        session: widget.session,
        child: ProfilePage(
          session: widget.session,
          onNavigation: (v) => setState(() => tab = v),
          onReport: openReport,
          reports: reports,
        ),
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: paleBlue,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            color: selected ? blue : muted,
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          );
        }),
        selectedIndex: tab,
        onDestinationSelected: (v) {
          setState(() => tab = v);
        },
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined, color: muted, size: 22),
            selectedIcon: Icon(Icons.home_outlined, color: blue, size: 22),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined, color: muted, size: 22),
            selectedIcon: Icon(Icons.map_outlined, color: blue, size: 22),
            label: 'Peta',
          ),
          NavigationDestination(
            icon: Icon(Icons.history, color: muted, size: 22),
            selectedIcon: Icon(Icons.history, color: blue, size: 22),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline, color: muted, size: 22),
            selectedIcon: Icon(Icons.person_outline, color: blue, size: 22),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.onReport,
    required this.onEmergencyAssistance,
    required this.onTab,
    required this.reports,
    required this.onViewMap,
  });

  final VoidCallback onReport;
  final VoidCallback onEmergencyAssistance;
  final ValueChanged<int> onTab;
  final List<ReportData> reports;
  final ValueChanged<ReportData> onViewMap;

  String _todayLabel(DateTime date) {
    const weekdays = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final today = _todayLabel(DateTime.now());
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(19, 12, 19, 24),
        children: [
          Container(height: 1, color: line),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo!',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: navy,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Semoga harimu tetap baik.',
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 13,
                          color: muted,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            today,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: muted, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ReporterBell(
                mobile: true,
                base: api.apiBaseUrl,
                token: () => AuthService().getSavedToken(),
                detail: (id) async => ReportDetailPage(
                  report: await ambilDetailLaporanDariApi(id),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: const Color(0xFFE7F2FC),
              border: Border.all(color: line),
              borderRadius: BorderRadius.circular(22),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 320;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: Color(0xFFC8E4FB),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.location_on_rounded,
                              color: navy,
                              size: 25,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Laporkan Kejadian Bencana',
                            style: TextStyle(
                              fontSize: compact ? 16 : 18,
                              fontWeight: FontWeight.w800,
                              color: navy,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Bantu kami dengan informasi korban dan kondisi '
                            'bencana di sekitar Anda agar bantuan dapat segera '
                            'disalurkan.',
                            style: TextStyle(
                              color: muted,
                              fontSize: compact ? 11 : 12,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 11),
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: FilledButton(
                              onPressed: onReport,
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF073B70),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Buat Laporan',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Icon(Icons.arrow_forward_rounded, size: 20),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      flex: 5,
                      child: SizedBox(
                        height: compact ? 190 : 220,
                        child: Image.asset(
                          'assets/images/ilustrasi_laporkan_bencana.png',
                          fit: BoxFit.contain,
                          alignment: Alignment.centerRight,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 64,
            child: FilledButton.icon(
              onPressed: onEmergencyAssistance,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB4232E),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.sos_rounded, size: 27),
              label: const Text(
                'SOS SAYA BUTUH BANTUAN',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              _shortcut(context, Icons.map_outlined, 'Peta', () => onTab(1)),
              _shortcut(context, Icons.history, 'Riwayat', () => onTab(2)),
              _shortcut(context, Icons.support_agent_outlined, 'Bantuan', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BantuanPoskoPage(onReport: onReport),
                  ),
                );
              }),
              _shortcut(
                context,
                Icons.person_outline,
                'Profil',
                () => onTab(3),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Laporan Terbaru',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => onTab(2),
                child: const Text('Lihat Semua  ›'),
              ),
            ],
          ),
          if (reports.isEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: line),
                borderRadius: BorderRadius.circular(17),
              ),
              child: const Row(
                children: [
                  Icon(Icons.assignment_outlined, color: blue, size: 24),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Belum ada laporan',
                          style: TextStyle(
                            color: navy,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Laporan yang Anda kirim akan tampil di sini.',
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            ...reports
                .take(5)
                .map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: _HomeReportCard(
                      report: r,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ReportDetailPage(
                              report: r,
                              onViewMap: () => onViewMap(r),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  Widget _shortcut(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback tap,
  ) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SizedBox(
          height: 86,
          child: Material(
            color: navy,
            borderRadius: BorderRadius.circular(17),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: tap,
              borderRadius: BorderRadius.circular(17),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: navy),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: Colors.white, size: 26),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String? _reportDateLabel(ReportData report) {
  final value = report.eventDate.trim().isNotEmpty
      ? report.eventDate.trim()
      : report.createdAt.trim();
  if (value.isEmpty) return null;
  final parsed = DateTime.tryParse(value)?.toLocal();
  if (parsed == null) return value;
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
  return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
}

class _HomeReportCard extends StatelessWidget {
  const _HomeReportCard({required this.report, required this.onTap});

  final ReportData report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusForeground(report.status);
    final statusBackground = _statusBackground(report.status);
    final date = _reportDateLabel(report);

    Widget photoPlaceholder() => Container(
      width: 82,
      height: 96,
      alignment: Alignment.center,
      color: paleBlue,
      child: const Icon(Icons.add_photo_alternate_outlined, color: blue),
    );

    Widget thumbnail() {
      if (report.photos.isNotEmpty) {
        return Image.memory(
          report.photos.first,
          width: 82,
          height: 96,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => photoPlaceholder(),
        );
      }
      if (report.photoPaths.isNotEmpty) {
        return Image(
          image: _reportImageProvider(report.photoPaths.first),
          width: 82,
          height: 96,
          fit: BoxFit.cover,
          errorBuilder: (_, error, _) => _reportPhotoError(
            report.photoPaths.first,
            error,
            photoPlaceholder(),
          ),
        );
      }
      return photoPlaceholder();
    }

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border.all(color: line),
            borderRadius: BorderRadius.circular(17),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08073B70),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: thumbnail(),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            report.kind,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: navy,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (report.status.trim().isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: statusBackground,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _displayReportStatus(report.status),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: muted,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            report.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: muted, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    if (date != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 13,
                            color: muted,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              date,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (report.number.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.description_outlined,
                            size: 13,
                            color: muted,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              report.number.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 5),
              const Icon(Icons.chevron_right_rounded, color: muted, size: 21),
            ],
          ),
        ),
      ),
    );
  }
}
