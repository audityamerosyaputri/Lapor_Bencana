import 'dart:convert';

import 'package:flutter/material.dart';

import 'widgets/app_asset_icon.dart';

import 'auth_state.dart';
import 'home_page.dart' show HomeFooterScrollView;
import 'models/report.dart';
import 'report_presentation_utils.dart';
import 'report_flow_page.dart'
    show ReportDraft, ReportNavbar, ReportSubmissionResult, ReportCoordinates;
import 'services/api_client.dart';

const _statusBlue = Color(0xFF1768C1);
const _statusNavy = Color(0xFF17385D);
const _statusMuted = Color(0xFF8193AA);
const _statusBorder = Color(0xFFDCE5EF);

class ReportHistoryPage extends StatefulWidget {
  const ReportHistoryPage({super.key});

  @override
  State<ReportHistoryPage> createState() => _ReportHistoryPageState();
}

class _ReportHistoryPageState extends State<ReportHistoryPage> {
  final _searchController = TextEditingController();
  List<ReportDraft> _reports = const [];
  final Map<String, String> _photoUrls = <String, String>{};
  String _hazardFilter = 'Semua';
  final Set<String> _statusFilters = {
    'Menunggu',
    'Diverifikasi',
    'Diproses',
    'Selesai',
    'Ditolak',
  };
  DateTime? _selectedDate;
  String _searchQuery = '';
  int _pageIndex = 0;
  static const _pageSize = 4;
  bool _loading = true;
  String? _errorMessage;

  static const _hazards = [
    'Semua',
    'Banjir',
    'Tanah Longsor',
    'Gempa',
    'Angin Kencang',
    'Kebakaran',
  ];

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });
    }
    final token = AuthState.instance.token;
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = 'Sesi login tidak tersedia.';
      });
      return;
    }
    try {
      final client = ApiClient(
        onUnauthorized: AuthState.instance.clearLocalSession,
      );
      final reports = <Report>[];
      var page = 1;
      var lastPage = 1;
      do {
        final response = await client.get('/reports?page=$page', token: token);
        if (!mounted) return;
        if (response.statusCode != 200) {
          final body = ApiClient.decodeObject(response);
          throw ApiException(
            ApiClient.messageFrom(body, 'Riwayat laporan tidak dapat dimuat.'),
            statusCode: response.statusCode,
            body: body,
          );
        }
        final body = ApiClient.decodeObject(response);
        final data = body['data'];
        final reportsPage = data is Map ? data['reports'] : null;
        final items = reportsPage is Map ? reportsPage['data'] : null;
        if (items is List) {
          reports.addAll(
            items.whereType<Map>().map(
              (item) => Report.fromJson(Map<String, dynamic>.from(item)),
            ),
          );
        }
        lastPage = reportsPage is Map
            ? (int.tryParse('${reportsPage['last_page']}') ?? page)
            : page;
        page++;
      } while (page <= lastPage);
      if (!mounted) return;
      _photoUrls.clear();
      final drafts = reports.map(_draftFromReport).toList(growable: false);
      setState(() {
        _reports = drafts;
        _pageIndex = _pageIndex
            .clamp(0, drafts.isEmpty ? 0 : (drafts.length - 1) ~/ _pageSize)
            .toInt();
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = 'Riwayat laporan tidak dapat dimuat.';
      });
    }
  }

  ReportDraft _draftFromReport(Report report) {
    final reportId = '${report.id ?? report.reportNumber ?? ''}';
    debugPrint(
      '[ReportHistory] reportId=$reportId photoCount=${report.photos.length}',
    );
    for (final photo in report.photos) {
      debugPrint(
        '[ReportHistory] reportId=$reportId photoPath=${photo.path} '
        'photoUrl=${photo.url}',
      );
    }
    final draft = ReportDraft()
      ..isUserCreated = true
      ..categoryId = report.category?.id
      ..title = report.title ?? ''
      ..description = report.description ?? ''
      ..victimCount = report.victimCount?.toString()
      ..victimCondition = report.victimCondition
      ..victimConditions.addAll({
        for (final item in report.victimConditions)
          if (item.condition.trim().isNotEmpty) item.condition: item.count,
      })
      ..vulnerableGroups.addAll({
        for (final item in report.vulnerableGroups)
          if (item.group.trim().isNotEmpty) item.group: item.count,
      })
      ..needs.addAll(report.needs)
      ..hazard = report.category?.name
      ..location = report.locationAddress
      ..additionalNotes = ''
      ..coordinates = report.latitude != null && report.longitude != null
          ? ReportCoordinates(
              latitude: report.latitude!,
              longitude: report.longitude!,
            )
          : null
      ..submissionResult = ReportSubmissionResult(
        reportId: reportId,
        reportNumber: report.reportNumber ?? reportId,
        status: report.status,
        submittedAt: report.createdAt,
      );
    String? photoUrl;
    for (final photo in report.photos) {
      if (photo.url != null && photo.url!.isNotEmpty) {
        photoUrl = photo.url;
        break;
      }
    }
    if (photoUrl != null && photoUrl.isNotEmpty) {
      _photoUrls[reportId] = photoUrl;
      debugPrint(
        '[ReportHistory] reportId=$reportId imageNetworkUrl=$photoUrl',
      );
    } else {
      debugPrint('[ReportHistory] reportId=$reportId imageNetworkUrl=<none>');
    }
    return draft;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _goHome() =>
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/home', (route) => route.isFirst);

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDate: _selectedDate ?? now,
    );
    if (!mounted || date == null) return;
    setState(() {
      _selectedDate = DateTime(date.year, date.month, date.day);
      _pageIndex = 0;
    });
  }

  void _applySearch() => setState(() {
    _searchQuery = _searchController.text.trim().toLowerCase();
    _pageIndex = 0;
  });

  String _statusLabel(ReportSubmissionResult result) {
    switch (result.status?.trim().toLowerCase()) {
      case 'menunggu':
        return 'Menunggu';
      case 'ditolak':
        return 'Ditolak';
    }
    final label = reportStatusLabel(
      result.status,
      isSimulation: result.isSimulation,
    );
    return label == 'Dikirim' ? 'Menunggu' : label;
  }

  List<ReportDraft> get _visibleReports {
    final query = _searchQuery;
    return _reports.where((draft) {
      final result = draft.submissionResult!;
      final status = _statusLabel(result);
      final matchesQuery =
          query.isEmpty ||
          (draft.hazard ?? '').toLowerCase().contains(query) ||
          (draft.location ?? '').toLowerCase().contains(query) ||
          result.reportNumber.toLowerCase().contains(query);
      final matchesHazard =
          _hazardFilter == 'Semua' || draft.hazard == _hazardFilter;
      final matchesStatus = _statusFilters.contains(status);
      final submittedAt = result.submittedAt?.toLocal();
      final matchesDate =
          _selectedDate == null ||
          (submittedAt != null &&
              submittedAt.year == _selectedDate!.year &&
              submittedAt.month == _selectedDate!.month &&
              submittedAt.day == _selectedDate!.day);
      return matchesQuery && matchesHazard && matchesStatus && matchesDate;
    }).toList();
  }

  List<ReportDraft> get _pageReports {
    final start = _pageIndex * _pageSize;
    if (start >= _visibleReports.length) return const [];
    final end = (start + _pageSize).clamp(0, _visibleReports.length);
    return _visibleReports.sublist(start, end);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF3F6FA),
    body: Column(
      children: [
        ReportNavbar(
          activeMenu: 'Riwayat',
          onLogoTap: _goHome,
          onHomeTap: _goHome,
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => HomeFooterScrollView(
              padding: EdgeInsets.fromLTRB(
                constraints.maxWidth < 700 ? 18 : 60,
                28,
                constraints.maxWidth < 700 ? 18 : 60,
                36,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1320),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Riwayat Laporan',
                        style: TextStyle(
                          color: _statusBlue,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _searchField(),
                      const SizedBox(height: 18),
                      if (constraints.maxWidth >= 1270)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(width: 260, child: _filterPanel()),
                            const SizedBox(width: 24),
                            Expanded(
                              child: _reportsPanel(
                                minHeight:
                                    (MediaQuery.sizeOf(context).height - 286)
                                        .clamp(420.0, 900.0)
                                        .toDouble(),
                              ),
                            ),
                          ],
                        )
                      else ...[
                        _filterPanel(compact: true),
                        const SizedBox(height: 16),
                        _reportsPanel(compact: true),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _searchField() => Row(
    children: [
      Expanded(
        child: TextField(
          controller: _searchController,
          onSubmitted: (_) => _applySearch(),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search, color: _statusMuted),
            hintText: 'Cari laporan berdasarkan lokasi atau jenis bencana...',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(30),
              borderSide: const BorderSide(color: _statusBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(30),
              borderSide: const BorderSide(color: _statusBorder),
            ),
          ),
        ),
      ),
      const SizedBox(width: 12),
      FilledButton(
        onPressed: _applySearch,
        style: FilledButton.styleFrom(
          backgroundColor: _statusBlue,
          minimumSize: const Size(110, 50),
          shape: const StadiumBorder(),
        ),
        child: const Text('Cari'),
      ),
    ],
  );

  Widget _filterPanel({bool compact = false}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: _historyPanelDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Filter',
          style: TextStyle(color: _statusBlue, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        Text(
          'JENIS BENCANA',
          style: TextStyle(
            color: _statusMuted,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final hazard in _hazards)
              ChoiceChip(
                label: Text(hazard),
                selected: _hazardFilter == hazard,
                onSelected: (_) => setState(() {
                  _hazardFilter = hazard;
                  _pageIndex = 0;
                }),
              ),
          ],
        ),
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 8),
        const Text(
          'STATUS',
          style: TextStyle(
            color: _statusMuted,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
        for (final status in [
          'Menunggu',
          'Diverifikasi',
          'Diproses',
          'Selesai',
          'Ditolak',
        ])
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(status, style: const TextStyle(fontSize: 13)),
            value: _statusFilters.contains(status),
            onChanged: (checked) => setState(() {
              if (checked == true) {
                _statusFilters.add(status);
              } else {
                _statusFilters.remove(status);
              }
              _pageIndex = 0;
            }),
          ),
        const Divider(),
        const SizedBox(height: 8),
        const Text(
          'RENTANG TANGGAL',
          style: TextStyle(
            color: _statusMuted,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _chooseDate,
          style: OutlinedButton.styleFrom(
            foregroundColor: _statusMuted,
            side: const BorderSide(color: _statusBorder),
            minimumSize: const Size.fromHeight(42),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _selectedDate == null
                      ? 'Pilih tanggal'
                      : formatReportDate(_selectedDate!),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const AppAssetIcon('common/calendar', size: 18),
            ],
          ),
        ),
        if (_selectedDate != null)
          TextButton(
            onPressed: () => setState(() {
              _selectedDate = null;
              _pageIndex = 0;
            }),
            child: const Text('Hapus tanggal'),
          ),
      ],
    ),
  );

  Widget _reportsPanel({bool compact = false, double minHeight = 420}) =>
      Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: compact ? 420 : minHeight),
        padding: const EdgeInsets.all(22),
        decoration: _historyPanelDecoration(),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
            ? _errorState()
            : _visibleReports.isEmpty
            ? _emptyState(
                dateFiltered: _selectedDate != null,
                searchFiltered: _searchQuery.isNotEmpty,
              )
            : Column(
                children: [
                  if (!compact) _tableHeader(),
                  for (var index = 0; index < _pageReports.length; index++) ...[
                    if (index > 0) const Divider(height: 20),
                    _reportRow(_pageReports[index], compact: compact),
                  ],
                  const Divider(height: 24),
                  _pagination(),
                ],
              ),
      );

  Widget _errorState() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
    child: Column(
      children: [
        const Icon(Icons.error_outline, size: 46, color: _statusMuted),
        const SizedBox(height: 12),
        Text(
          _errorMessage!,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _statusNavy,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _loadReports,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba lagi'),
        ),
      ],
    ),
  );

  Widget _tableHeader() => const Padding(
    padding: EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        SizedBox(width: 62),
        Expanded(
          flex: 2,
          child: Text(
            'JENIS',
            style: TextStyle(color: _statusBlue, fontWeight: FontWeight.w800),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            'LOKASI',
            style: TextStyle(color: _statusBlue, fontWeight: FontWeight.w800),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            'TERDAMPAK',
            maxLines: 1,
            softWrap: false,
            style: TextStyle(color: _statusBlue, fontWeight: FontWeight.w800),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            'TANGGAL',
            style: TextStyle(color: _statusBlue, fontWeight: FontWeight.w800),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            'STATUS',
            style: TextStyle(color: _statusBlue, fontWeight: FontWeight.w800),
          ),
        ),
        SizedBox(
          width: 150,
          child: Text(
            'AKSI',
            style: TextStyle(color: _statusBlue, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );

  Widget _pagination() {
    final pageCount = (_visibleReports.length + _pageSize - 1) ~/ _pageSize;
    final first = _visibleReports.isEmpty ? 0 : _pageIndex * _pageSize + 1;
    final last = (_pageIndex * _pageSize + _pageSize).clamp(
      0,
      _visibleReports.length,
    );
    final firstVisiblePage = (_pageIndex - 2).clamp(0, pageCount - 1);
    final lastVisiblePage = (firstVisiblePage + 5).clamp(0, pageCount);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 10,
      children: [
        Text(
          'Menampilkan $first–$last dari ${_visibleReports.length} laporan',
          style: const TextStyle(color: _statusMuted, fontSize: 13),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Halaman sebelumnya',
              onPressed: _pageIndex > 0
                  ? () => setState(() => _pageIndex--)
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            for (var page = firstVisiblePage; page < lastVisiblePage; page++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: page == _pageIndex
                    ? FilledButton(
                        onPressed: null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(38, 38),
                          padding: EdgeInsets.zero,
                        ),
                        child: Text('${page + 1}'),
                      )
                    : OutlinedButton(
                        onPressed: () => setState(() => _pageIndex = page),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(38, 38),
                          padding: EdgeInsets.zero,
                        ),
                        child: Text('${page + 1}'),
                      ),
              ),
            IconButton(
              tooltip: 'Halaman berikutnya',
              onPressed: _pageIndex + 1 < pageCount
                  ? () => setState(() => _pageIndex++)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }

  Widget _emptyState({
    required bool dateFiltered,
    required bool searchFiltered,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
    child: Column(
      children: [
        const Icon(Icons.inbox_outlined, size: 46, color: _statusMuted),
        const SizedBox(height: 12),
        Text(
          dateFiltered
              ? 'Tidak ada laporan pada tanggal ini.'
              : searchFiltered
              ? 'Laporan tidak ditemukan.'
              : 'Tidak ada laporan sesuai filter.',
          style: TextStyle(color: _statusNavy, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          dateFiltered
              ? 'Hapus filter tanggal untuk melihat laporan lainnya.'
              : searchFiltered
              ? 'Ubah kata kunci pencarian, lalu tekan Cari.'
              : 'Ubah atau reset filter untuk melihat laporan lainnya.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _statusMuted),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pushNamed('/report/location'),
          icon: const Icon(Icons.add),
          label: const Text('Buat Laporan'),
        ),
      ],
    ),
  );

  Widget _reportRow(ReportDraft draft, {required bool compact}) {
    final result = draft.submissionResult!;
    final submittedAt = result.submittedAt?.toLocal();
    final dateLabel = submittedAt == null
        ? 'Waktu belum tersedia'
        : formatReportDate(submittedAt);
    final photo = draft.photos.isEmpty ? null : draft.photos.first;
    Widget thumbnail = Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(9),
      ),
      child: const Icon(Icons.image_outlined, color: _statusMuted),
    );
    final photoUrl = _photoUrls[result.reportId];
    if (photoUrl != null) {
      thumbnail = ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Image.network(
          photoUrl,
          width: 50,
          height: 50,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _historyErrorThumbnail(),
        ),
      );
    } else if (photo != null) {
      try {
        thumbnail = ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: Image.memory(
            base64Decode(photo.split(',').last),
            width: 50,
            height: 50,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _historyErrorThumbnail(),
          ),
        );
      } catch (_) {
        // Keep the neutral thumbnail when a stored image is unreadable.
      }
    } else {
      final asset = _hazardImage(draft.hazard);
      if (asset != null) {
        thumbnail = ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: Image.asset(
            asset,
            width: 50,
            height: 50,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _historyErrorThumbnail(),
          ),
        );
      }
    }
    final hazard = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          draft.hazard ?? 'Jenis tidak tersedia',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: _statusNavy,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          result.reportNumber,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _statusMuted, fontSize: 11),
        ),
      ],
    );
    final locationText = draft.location ?? 'Lokasi tidak tersedia';
    final location = Tooltip(
      message: locationText,
      child: Text(
        locationText,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Color(0xFF4D5D72)),
      ),
    );
    final detailAction = TextButton(
      onPressed: () => Navigator.of(context)
          .pushNamed('/report/detail/${Uri.encodeComponent(result.reportId)}'),
      child: const Text('Lihat Detail'),
    );
    final victimCount = Text(
      '${draft.victimCount ?? '—'} orang terdampak',
      style: const TextStyle(fontSize: 12),
    );
    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Row(
              children: [
                thumbnail,
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      hazard,
                      const SizedBox(height: 3),
                      location,
                      Text(
                        '${result.reportNumber} · $dateLabel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _statusMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              children: [
                victimCount,
                const Spacer(),
                _statusChip(result),
                const SizedBox(width: 8),
                detailAction,
              ],
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          thumbnail,
          const SizedBox(width: 12),
          Expanded(flex: 2, child: hazard),
          Expanded(flex: 3, child: location),
          Expanded(flex: 2, child: victimCount),
          Expanded(
            flex: 2,
            child: Text(dateLabel, overflow: TextOverflow.ellipsis),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _statusChip(result),
            ),
          ),
          SizedBox(
            width: 150,
            child: Align(alignment: Alignment.centerLeft, child: detailAction),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(ReportSubmissionResult result) {
    final label = _statusLabel(result);
    final color = switch (label) {
      'Selesai' => const Color(0xFF0EAD58),
      'Diverifikasi' => const Color(0xFFEF8B2C),
      'Ditolak' => const Color(0xFFC53D4B),
      _ => _statusBlue,
    };
    final tint = switch (label) {
      'Selesai' => const Color(0xFFE2F5E9),
      'Diverifikasi' => const Color(0xFFFFF1DF),
      'Ditolak' => const Color(0xFFFCE8EA),
      _ => const Color(0xFFE8F1FB),
    };
    return Tooltip(
      message: 'Lihat status laporan',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () =>
              Navigator.of(context)
                  .pushNamed('/report/status', arguments: result.reportId),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              result.isSimulation ? '$label · Simulasi' : label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _historyErrorThumbnail() => Container(
    width: 50,
    height: 50,
    decoration: BoxDecoration(
      color: const Color(0xFFF1F5F9),
      borderRadius: BorderRadius.circular(9),
    ),
    child: const Icon(Icons.broken_image_outlined, color: _statusMuted),
  );

  String? _hazardImage(String? hazard) => switch (hazard) {
    'Banjir' => 'assets/home_flood.png',
    'Tanah Longsor' => 'assets/home_landslide.png',
    'Gempa' => 'assets/home_earthquake.png',
    'Kebakaran' => 'assets/home_fire.png',
    'Angin Kencang' => 'assets/home_wind.png',
    _ => null,
  };

  BoxDecoration _historyPanelDecoration() => BoxDecoration(
    color: Colors.white,
    border: Border.all(color: _statusBorder),
    borderRadius: BorderRadius.circular(15),
  );
}
