import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auth_state.dart';
import 'home_page.dart' show HomeFooterScrollView;
import 'map_navigation_utils.dart';
import 'map/map_models.dart';
import 'map/osm_map_view.dart';
import 'report_presentation_utils.dart';
import 'report_flow_page.dart';
import 'widgets/app_asset_icon.dart';
import 'models/report.dart';
import 'services/api_client.dart';

const _statusBlue = Color(0xFF1768C1);
const _statusNavy = Color(0xFF17385D);
const _statusMuted = Color(0xFF8193AA);
const _statusCanvas = Color(0xFFE8F2FC);
const _statusBorder = Color(0xFFDCE5EF);

class _ColumnHeading extends StatelessWidget {
  const _ColumnHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: _statusMuted,
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: .3,
    ),
  );
}

class ReportStatusPage extends StatefulWidget {
  const ReportStatusPage({
    required this.reportId,
    this.initialReport,
    super.key,
  });

  final String reportId;
  final Report? initialReport;

  @override
  State<ReportStatusPage> createState() => _ReportStatusPageState();
}

class _ReportStatusPageState extends State<ReportStatusPage> {
  ReportDraft? _draft;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    final initialReport = widget.initialReport;
    if (initialReport != null) {
      _showReport(initialReport);
      return;
    }
    final token = AuthState.instance.token;
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      setState(() => _loading = false);
      return;
    }
    try {
      final client = ApiClient(
        onUnauthorized: AuthState.instance.clearLocalSession,
      );
      final response = await client.get(
        '/reports/${Uri.encodeComponent(widget.reportId)}',
        token: token,
      );
      if (!mounted) return;
      final body = ApiClient.decodeObject(response);
      if (response.statusCode != 200) {
        throw ApiException(
          ApiClient.messageFrom(body, 'Status laporan tidak dapat dimuat.'),
          statusCode: response.statusCode,
          body: body,
        );
      }
      final data = body['data'];
      final value = data is Map ? data['report'] : null;
      if (value is! Map) {
        throw const ApiException('Data status laporan tidak valid.');
      }
      final report = Report.fromJson(Map<String, dynamic>.from(value));
      _showReport(report);
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
      setState(() => _loading = false);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Status laporan tidak dapat dimuat.');
      setState(() => _loading = false);
    }
  }

  void _showReport(Report report) {
    final timeline = report.statusHistory
        .map((event) {
          final stage = event.status?.toLowerCase() == 'menunggu'
              ? 'Laporan Dikirim'
              : event.status ?? '';
          return ReportTimelineUpdate(
            stage: stage,
            timestamp: event.createdAt,
            note: event.note,
          );
        })
        .toList(growable: false);
    final reportId = '${report.id ?? widget.reportId}';
    final draft = ReportDraft()
      ..isUserCreated = true
      ..categoryId = report.category?.id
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
      ..additionalNotes = report.additionalNotes ?? ''
      ..needs.addAll(report.needs)
      ..hazard = report.category?.name
      ..location = report.locationAddress
      ..photos.addAll(
        report.photos
            .map((photo) => photo.url)
            .whereType<String>()
            .where((url) => url.isNotEmpty),
      )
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
        timeline: timeline,
      );
    if (!mounted) return;
    setState(() {
      _draft = draft;
      _loading = false;
    });
  }

  void _goHome() =>
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/home', (route) => route.isFirst);

  void _showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  String _date(DateTime? value) {
    if (value == null) return 'Waktu belum tersedia';
    return formatReportDateTime(value);
  }

  String _displayStatus(ReportSubmissionResult result) =>
      reportStatusLabel(result.status, isSimulation: result.isSimulation);

  int _currentStage(ReportSubmissionResult result) =>
      result.latestRecordedMilestone;

  Future<void> _openGoogleMaps(ReportDraft draft) async {
    final point = draft.coordinates;
    if (point == null ||
        !hasValidMapCoordinates(point.latitude, point.longitude)) {
      _showMessage('Koordinat laporan tidak tersedia.');
      return;
    }
    final opened = await openGoogleMapsDirections(
      latitude: point.latitude,
      longitude: point.longitude,
    );
    if (!mounted) return;
    if (!opened) {
      _showMessage('Google Maps gagal dibuka. Izinkan pop-up lalu coba lagi.');
      return;
    }
    _showMessage(
      'Petunjuk arah bukan jaminan rute aman. Verifikasi kondisi jalan dengan petugas.',
    );
  }

  Future<void> _showPhoto(String photoSource) async {
    try {
      final isNetworkPhoto =
          photoSource.startsWith('http://') ||
          photoSource.startsWith('https://');
      final image = isNetworkPhoto
          ? Image.network(
              photoSource,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => _photoError(),
            )
          : Image.memory(
              base64Decode(photoSource.split(',').last),
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => _photoError(),
            );
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog.fullscreen(
          child: Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              title: const Text('Foto Laporan'),
              actions: [
                IconButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.close),
                  tooltip: 'Tutup foto',
                ),
              ],
            ),
            body: Center(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 5,
                child: image,
              ),
            ),
          ),
        ),
      );
    } catch (_) {
      _showMessage('Foto laporan tidak dapat dibuka.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final result = draft?.submissionResult;
    return Scaffold(
      backgroundColor: _statusCanvas,
      body: Column(
        children: [
          ReportNavbar(
            activeMenu: 'Riwayat',
            onLogoTap: _goHome,
            onHomeTap: _goHome,
          ),
          Expanded(
            child: HomeFooterScrollView(
              child: _loading
                  ? const SizedBox(
                      height: 260,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : draft == null || result == null
                  ? _notFound()
                  : _statusContent(draft, result),
            ),
          ),
        ],
      ),
    );
  }

  Widget _notFound() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 52, color: _statusMuted),
            const SizedBox(height: 16),
            const Text(
              'Laporan tidak ditemukan',
              style: TextStyle(
                color: _statusNavy,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Laporan ${widget.reportId} tidak tersedia di sesi ini. Data simulasi hanya tersimpan sementara di browser.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _statusMuted, height: 1.5),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pushNamed('/history'),
                  child: const Text('Buka Riwayat'),
                ),
                FilledButton(
                  onPressed: _goHome,
                  child: const Text('Kembali ke Beranda'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _statusContent(ReportDraft draft, ReportSubmissionResult result) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 980;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        compact ? 18 : 60,
        25,
        compact ? 18 : 60,
        56,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _breadcrumb(),
              const SizedBox(height: 7),
              const Text(
                'Status Laporan',
                style: TextStyle(
                  color: _statusBlue,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 20),
              if (compact)
                Column(
                  children: [
                    _reportCard(draft, result),
                    const SizedBox(height: 18),
                    const _ColumnHeading('Peta Lokasi'),
                    const SizedBox(height: 8),
                    _locationCard(draft),
                    const SizedBox(height: 18),
                    const _ColumnHeading('Riwayat Status'),
                    const SizedBox(height: 8),
                    _timelineCard(result),
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 60,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _ColumnHeading('Informasi Laporan'),
                          const SizedBox(height: 8),
                          _reportCard(draft, result),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 40,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _ColumnHeading('Peta Lokasi'),
                          const SizedBox(height: 8),
                          _locationCard(draft),
                          const SizedBox(height: 18),
                          const _ColumnHeading('Riwayat Status'),
                          const SizedBox(height: 8),
                          _timelineCard(result),
                        ],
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

  Widget _breadcrumb() => TextButton.icon(
    onPressed: () => Navigator.of(context).pushNamed('/history'),
    icon: const Icon(Icons.arrow_back, size: 17),
    label: const Text('Kembali ke Riwayat'),
    style: TextButton.styleFrom(
      foregroundColor: _statusMuted,
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  );

  Widget _victimBreakdown(ReportDraft draft) {
    const labels = {
      'baik': 'Aman / Baik',
      'luka_ringan': 'Luka Ringan',
      'luka_sedang': 'Luka Sedang',
      'luka_berat': 'Luka Berat / Kritis',
      'meninggal': 'Meninggal',
      'belum_diketahui': 'Belum Diketahui',
    };
    const groups = {
      'anak_anak': 'Anak-anak',
      'bayi_balita': 'Bayi/Balita',
      'lansia': 'Lansia',
      'disabilitas': 'Penyandang Disabilitas',
      'ibu_hamil': 'Ibu Hamil',
    };
    if (draft.victimConditions.isEmpty && draft.vulnerableGroups.isEmpty) {
      return const SizedBox.shrink();
    }
    IconData iconFor(String key) => switch (key) {
      'baik' => Icons.person_outline,
      'luka_ringan' => Icons.healing_outlined,
      'luka_sedang' => Icons.medical_services_outlined,
      'luka_berat' => Icons.emergency_outlined,
      'meninggal' => Icons.person_off_outlined,
      'belum_diketahui' => Icons.help_outline,
      'anak_anak' => Icons.groups_outlined,
      'bayi_balita' => Icons.child_care,
      'lansia' => Icons.elderly,
      'disabilitas' => Icons.accessible_outlined,
      'ibu_hamil' => Icons.pregnant_woman,
      _ => Icons.circle_outlined,
    };
    Widget row(String key, String label, int count) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          labels.containsKey(key)
              ? AppAssetIcon('common/condition_$key', size: 20)
              : Icon(iconFor(key), size: 18, color: _statusBlue),
          const SizedBox(width: 9),
          Expanded(child: Text(label)),
          Text('$count', style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
    final conditionTotal = draft.victimConditions.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
    final victimCount = int.tryParse(draft.victimCount ?? '') ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (draft.victimConditions.isNotEmpty) ...[
          _statusSectionCard(
            title: 'Kondisi Orang Terdampak',
            child: Column(
              children: [
                for (final key in labels.keys)
                  row(key, labels[key]!, draft.victimConditions[key] ?? 0),
                const Divider(height: 16),
                Row(
                  children: [
                    Icon(
                      conditionTotal == victimCount
                          ? Icons.check_circle
                          : Icons.info_outline,
                      size: 17,
                      color: conditionTotal == victimCount
                          ? Colors.green
                          : Colors.orange,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Total terdampak: $conditionTotal dari $victimCount orang',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        if (draft.vulnerableGroups.isNotEmpty) ...[
          const SizedBox(height: 14),
          _statusSectionCard(
            title: 'Kelompok Rentan (Opsional)',
            child: draft.vulnerableGroups.values.every((count) => count <= 0)
                ? const Text('Tidak ada kelompok rentan yang dilaporkan.')
                : Column(
                    children: [
                      for (final key in groups.keys)
                        if ((draft.vulnerableGroups[key] ?? 0) > 0)
                          row(key, groups[key]!, draft.vulnerableGroups[key]!),
                    ],
                  ),
          ),
        ],
      ],
    );
  }

  Widget _statusSectionCard({required String title, required Widget child}) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FBFE),
          border: Border.all(color: _statusBorder),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: _statusNavy,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      );

  Widget _needsDisplay(ReportDraft draft) {
    if (draft.needs.isEmpty) {
      return const Text(
        'Tidak ada kebutuhan bantuan yang dilaporkan.',
        style: TextStyle(color: Color(0xFF66758A)),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final need in draft.needs)
          Chip(
            avatar: AppAssetIcon(needIconAsset(need), size: 17),
            label: Text(need),
            labelStyle: const TextStyle(
              color: _statusNavy,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            backgroundColor: const Color(0xFFF0F6FD),
            side: const BorderSide(color: Color(0xFFD4E3F2)),
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
      ],
    );
  }

  Widget _reportCard(ReportDraft draft, ReportSubmissionResult result) =>
      Container(
        width: double.infinity,
        padding: EdgeInsets.all(
          MediaQuery.sizeOf(context).width < 600 ? 18 : 30,
        ),
        decoration: _panelDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _reportHeader(draft, result),
            const Divider(height: 28, color: Color(0xFFEDF1F5)),
            Wrap(
              spacing: 14,
              runSpacing: 12,
              children: [
                if (draft.victimConditions.isEmpty)
                  _metric(draft.victimCondition ?? 'Belum diisi', 'Kondisi'),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Data Korban dan Kondisi',
              style: TextStyle(
                color: _statusNavy,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${draft.victimCount ?? '—'} Orang Terdampak',
              style: const TextStyle(
                color: _statusBlue,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (draft.victimConditions.isNotEmpty ||
                draft.vulnerableGroups.isNotEmpty) ...[
              const SizedBox(height: 16),
              _victimBreakdown(draft),
            ],
            const SizedBox(height: 18),
            const Text(
              'Kebutuhan Bantuan',
              style: TextStyle(color: _statusNavy, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            _needsDisplay(draft),
            const Divider(height: 28, color: Color(0xFFEDF1F5)),
            const Text(
              'Keterangan',
              style: TextStyle(color: _statusNavy, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 7),
            Text(
              draft.additionalNotes.trim().isEmpty
                  ? 'Tidak ada keterangan tambahan.'
                  : draft.additionalNotes,
              style: const TextStyle(color: Color(0xFF4D5D72), height: 1.55),
            ),
            const SizedBox(height: 24),
            const Text(
              'Foto Laporan',
              style: TextStyle(color: _statusNavy, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            _photoGallery(draft),
          ],
        ),
      );

  Widget _locationCard(ReportDraft draft) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 16 : 20),
    decoration: _panelDecoration(),
    child: _locationMap(draft),
  );

  Widget _reportHeader(ReportDraft draft, ReportSubmissionResult result) {
    final photo = draft.photos.isEmpty ? null : draft.photos.first;
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 560;
        final details = Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppAssetIcon('common/report', size: 17),
                  const SizedBox(width: 6),
                  const Text(
                    'Kode Laporan',
                    style: TextStyle(color: _statusMuted, fontSize: 13),
                  ),
                ],
              ),
              Row(
                children: [
                  Flexible(
                    child: SelectableText(
                      result.reportNumber,
                      style: const TextStyle(
                        color: _statusNavy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Salin kode laporan',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(text: result.reportNumber),
                      );
                      _showMessage('Kode laporan berhasil disalin.');
                    },
                    icon: const Icon(Icons.copy, size: 17),
                  ),
                ],
              ),
              Row(
                children: [
                  AppAssetIcon(disasterIconAsset(draft.hazard ?? ''), size: 20),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      draft.hazard ?? 'Jenis bencana tidak tersedia',
                      style: const TextStyle(
                        color: _statusNavy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppAssetIcon('common/location', size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      draft.location ?? 'Lokasi tidak tersedia',
                      style: const TextStyle(color: Color(0xFF4D5D72)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const AppAssetIcon('common/calendar', size: 18),
                  const SizedBox(width: 6),
                  Text(
                    _date(result.submittedAt),
                    style: const TextStyle(color: _statusMuted, fontSize: 13),
                  ),
                ],
              ),
            ],
          ),
        );
        final image = _photoThumb(photo);
        final badge = _statusBadge(result);
        if (narrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [image, const SizedBox(width: 16), details],
              ),
              const SizedBox(height: 12),
              Align(alignment: Alignment.centerRight, child: badge),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            image,
            const SizedBox(width: 18),
            details,
            const SizedBox(width: 12),
            badge,
          ],
        );
      },
    );
  }

  Widget _photoGallery(ReportDraft draft) {
    if (draft.photos.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F8FB),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text(
          'Tidak ada foto pada laporan ini.',
          style: TextStyle(color: _statusMuted),
        ),
      );
    }
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [for (final photo in draft.photos) _photoThumb(photo)],
    );
  }

  Widget _photoThumb(String? photo) {
    if (photo == null) {
      return Container(
        width: 130,
        height: 104,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.image_not_supported_outlined,
          color: _statusMuted,
        ),
      );
    }
    try {
      final isNetworkPhoto =
          photo.startsWith('http://') || photo.startsWith('https://');
      return InkWell(
        onTap: () => _showPhoto(photo),
        borderRadius: BorderRadius.circular(10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: isNetworkPhoto
              ? Image.network(
                  photo,
                  width: 130,
                  height: 104,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _photoErrorThumb(),
                )
              : Image.memory(
                  base64Decode(photo.split(',').last),
                  width: 130,
                  height: 104,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _photoErrorThumb(),
                ),
        ),
      );
    } catch (_) {
      return _photoError();
    }
  }

  Widget _photoError() => Container(
    width: 130,
    height: 104,
    decoration: BoxDecoration(
      color: const Color(0xFFF1F5F9),
      borderRadius: BorderRadius.circular(10),
    ),
    child: const Icon(Icons.broken_image_outlined, color: _statusMuted),
  );

  Widget _photoErrorThumb() => Container(
    width: 50,
    height: 50,
    decoration: BoxDecoration(
      color: const Color(0xFFF1F5F9),
      borderRadius: BorderRadius.circular(9),
    ),
    child: const Icon(Icons.broken_image_outlined, color: _statusMuted),
  );

  Widget _statusBadge(ReportSubmissionResult result) {
    final simulation = result.isSimulation;
    final status = _displayStatus(result);
    final color = reportStatusColor(status);
    final message = simulation
        ? 'Ini simulasi lokal. Laporan belum dikirim atau tersimpan di server.'
        : 'Status berasal dari respons pengiriman laporan atau pembaruan backend yang tersedia.';
    return Tooltip(
      message: message,
      child: InkWell(
        onTap: () => showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(_displayStatus(result)),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Tutup'),
              ),
            ],
          ),
        ),
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 9),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                status,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              if (simulation) ...[
                const SizedBox(width: 7),
                const Text(
                  'Simulasi',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _metric(String value, String label) => Container(
    constraints: const BoxConstraints(minWidth: 150, maxWidth: 230),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
    decoration: BoxDecoration(
      color: const Color(0xFFF5F8FB),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: _statusNavy,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Color(0xFF4D5D72))),
      ],
    ),
  );

  Widget _locationMap(ReportDraft draft) {
    final coordinates = draft.coordinates;
    if (coordinates == null ||
        !hasValidMapCoordinates(coordinates.latitude, coordinates.longitude)) {
      return Container(
        height: 220,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Koordinat lokasi tidak tersedia atau tidak valid.'),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: null,
              icon: const Icon(Icons.map_outlined),
              label: const Text('Buka di Google Maps'),
            ),
          ],
        ),
      );
    }
    final point = MapCoordinate(coordinates.latitude, coordinates.longitude);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: OsmMapView(
            initialCenter: point,
            initialZoom: 13,
            height: 225,
            borderRadius: 14,
            selectedLocation: point,
            selectedLocationLabel: draft.location,
            onSelectedLocationTap: () => _showMessage(
              '${draft.location ?? 'Lokasi laporan'} · ${coordinates.latitude}, ${coordinates.longitude}',
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${coordinates.latitude.toStringAsFixed(6)}, ${coordinates.longitude.toStringAsFixed(6)}',
          style: const TextStyle(color: _statusMuted, fontSize: 12),
        ),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: () => _openGoogleMaps(draft),
          icon: const Icon(Icons.map_outlined),
          label: const Text('Buka di Google Maps'),
          style: OutlinedButton.styleFrom(foregroundColor: _statusBlue),
        ),
      ],
    );
  }

  Widget _timelineCard(ReportSubmissionResult result) {
    const stages = [
      'Laporan Dikirim',
      'Diverifikasi',
      'Ditindaklanjuti',
      'Selesai',
    ];
    final currentStage = _currentStage(result);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(28, 25, 28, 24),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Riwayat Status Laporan',
            style: TextStyle(
              color: _statusNavy,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          for (var index = 0; index < stages.length; index++)
            _timelineItem(
              result,
              index,
              stages[index],
              currentStage,
              isLast: index == stages.length - 1,
            ),
          const SizedBox(height: 24),
          const Divider(color: Color(0xFFEDF1F5)),
          Text(
            result.isSimulation
                ? 'Status simulasi saat ini'
                : 'Status saat ini',
            style: const TextStyle(color: _statusMuted, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            _displayStatus(result),
            style: const TextStyle(color: _statusNavy, fontSize: 14),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F7FB),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Status laporan diperbarui oleh petugas/admin. Anda hanya dapat melihat riwayat status laporan ini.',
              style: TextStyle(
                color: Color(0xFF4D5D72),
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timelineItem(
    ReportSubmissionResult result,
    int index,
    String label,
    int currentStage, {
    required bool isLast,
  }) {
    final event = result.eventForMilestone(index);
    final complete = result.milestoneWasReached(index);
    final active = complete && index == currentStage;
    final color = switch (index) {
      0 => const Color(0xFF1768C1),
      1 => const Color(0xFFEF8B2C),
      2 => const Color(0xFF1768C1),
      _ => const Color(0xFF0EAD58),
    };
    final timestamp =
        event?.timestamp ?? (index == 0 ? result.submittedAt : null);
    final eventNote = event?.note?.trim();
    final description = eventNote != null && eventNote.isNotEmpty
        ? eventNote
        : _timelineDescription(index, complete, active);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: complete || active ? color : Colors.white,
                    border: Border.all(color: color, width: 2),
                  ),
                  child: complete
                      ? const Icon(Icons.check, color: Colors.white, size: 14)
                      : null,
                ),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 50,
                    color: const Color(0xFFD7F0E3),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: complete || active ? _statusNavy : _statusMuted,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  timestamp == null
                      ? (complete || active ? 'Waktu belum tersedia' : '—')
                      : _date(timestamp),
                  style: const TextStyle(color: _statusMuted, fontSize: 13),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: const TextStyle(
                      color: _statusMuted,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ],
                if (active) ...[
                  const SizedBox(height: 7),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _statusBlue,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      index == 2 && _displayStatus(result) == 'Diproses'
                          ? 'Sedang diproses'
                          : 'Sedang berlangsung',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                if (!complete && !active && result.isSimulation) ...[
                  const SizedBox(height: 4),
                  const Text(
                    'Belum ada pembaruan',
                    style: TextStyle(color: _statusMuted, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _timelineDescription(int index, bool complete, bool active) {
    if (!complete && !active) return 'Menunggu update dari petugas.';
    return switch (index) {
      0 => 'Laporan Anda telah berhasil dikirim.',
      1 => 'Laporan telah diverifikasi oleh petugas.',
      2 => 'Laporan Anda sedang ditindaklanjuti oleh tim lapangan.',
      _ => 'Penanganan laporan telah selesai.',
    };
  }

  BoxDecoration _panelDecoration() => BoxDecoration(
    color: Colors.white,
    border: Border.all(color: _statusBorder),
    borderRadius: BorderRadius.circular(16),
  );
}
