import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auth_state.dart';
import 'home_page.dart' show HomeFooterScrollView;
import 'map/disaster_map_page.dart';
import 'map/map_models.dart';
import 'map/osm_map_view.dart';
import 'map_navigation_utils.dart';
import 'widgets/app_asset_icon.dart';
import 'report_presentation_utils.dart';
import 'report_flow_page.dart';
import 'models/report.dart';
import 'services/api_client.dart';

const _detailBlue = Color(0xFF1768C1);
const _detailNavy = Color(0xFF17385D);
const _detailMuted = Color(0xFF8193AA);
const _detailBorder = Color(0xFFDCE5EF);

class _ColumnHeading extends StatelessWidget {
  const _ColumnHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: _detailMuted,
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: .3,
    ),
  );
}

class ReportDetailPage extends StatefulWidget {
  const ReportDetailPage({required this.reportId, super.key});

  final String reportId;

  @override
  State<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<ReportDetailPage> {
  int _selectedPhoto = 0;
  ReportDraft? _draft;
  Report? _report;
  ReportSubmissionResult? _result;
  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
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
      final response = await ApiClient(
        onUnauthorized: AuthState.instance.clearLocalSession,
      ).get('/reports/${Uri.encodeComponent(widget.reportId)}', token: token);
      if (!mounted) return;
      final body = ApiClient.decodeObject(response);
      if (response.statusCode != 200) {
        throw ApiException(
          ApiClient.messageFrom(body, 'Detail laporan tidak dapat dimuat.'),
          statusCode: response.statusCode,
          body: body,
        );
      }
      final data = body['data'];
      final value = data is Map ? data['report'] : null;
      if (value is! Map) {
        throw const ApiException('Data detail laporan tidak valid.');
      }
      final report = Report.fromJson(Map<String, dynamic>.from(value));
      final reportId = '${report.id ?? widget.reportId}';
      final draft = ReportDraft()
        ..isUserCreated = true
        ..categoryId = report.category?.id
        ..title = report.title ?? ''
        ..description = report.description ?? ''
        ..additionalNotes = report.additionalNotes ?? ''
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
        ..coordinates = report.latitude != null && report.longitude != null
            ? ReportCoordinates(
                latitude: report.latitude!,
                longitude: report.longitude!,
              )
            : null
        ..photos.addAll(
          report.photos
              .map((photo) => photo.url)
              .whereType<String>()
              .where((url) => url.isNotEmpty),
        )
        ..submissionResult = ReportSubmissionResult(
          reportId: reportId,
          reportNumber: report.reportNumber ?? reportId,
          status: report.status,
          submittedAt: report.createdAt,
        );
      setState(() {
        _draft = draft;
        _report = report;
        _result = draft.submissionResult;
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
        _errorMessage = 'Detail laporan tidak dapat dimuat.';
      });
    }
  }

  void _goHome() =>
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/home', (route) => route.isFirst);

  void _showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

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
    _showMessage(
      opened
          ? 'Verifikasi kondisi jalan dan keamanan rute dengan petugas.'
          : 'Google Maps gagal dibuka. Izinkan pop-up lalu coba lagi.',
    );
  }

  Future<void> _shareReport(ReportSubmissionResult result) async {
    final baseUrl = Uri.base.toString().split('#').first;
    final url =
        '$baseUrl#/report/detail/${Uri.encodeComponent(result.reportId)}';
    try {
      await Clipboard.setData(ClipboardData(text: url));
      if (mounted) _showMessage('Link laporan berhasil disalin.');
    } catch (_) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Bagikan Laporan'),
          content: SelectableText(url),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    }
  }

  void _openStatus(ReportSubmissionResult result) =>
      Navigator.of(context)
          .pushNamed('/report/status', arguments: _report ?? result.reportId);

  String _statusLabel(ReportSubmissionResult result) =>
      reportStatusLabel(result.status, isSimulation: result.isSimulation);

  String _date(DateTime? value) {
    if (value == null) return 'Waktu belum tersedia';
    return formatReportDateTime(value);
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final result = _result;
    return Scaffold(
      backgroundColor: const Color(0xFFE8F2FC),
      body: Column(
        children: [
          ReportNavbar(
            activeMenu: 'Riwayat',
            onLogoTap: _goHome,
            onHomeTap: _goHome,
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                ? _errorState()
                : draft == null || result == null
                ? HomeFooterScrollView(child: _notFound())
                : _content(draft, result),
          ),
        ],
      ),
    );
  }

  Widget _errorState() => HomeFooterScrollView(
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: _detailMuted),
          const SizedBox(height: 12),
          Text(_errorMessage!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _loadReport,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );

  Widget _notFound() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off, size: 48, color: _detailMuted),
          const SizedBox(height: 12),
          const Text(
            'Detail laporan tidak tersedia',
            style: TextStyle(
              color: _detailNavy,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Data simulasi hanya tersedia selama sesi browser ini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _detailMuted),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            children: [
              OutlinedButton(
                onPressed: () => Navigator.of(context).pushNamed('/history'),
                child: const Text('Kembali ke Riwayat'),
              ),
              FilledButton(onPressed: _goHome, child: const Text('Beranda')),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _content(ReportDraft draft, ReportSubmissionResult result) =>
      LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 920;
          return HomeFooterScrollView(
            padding: EdgeInsets.fromLTRB(
              compact ? 18 : 60,
              24,
              compact ? 18 : 60,
              36,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1320),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _breadcrumb(),
                    const SizedBox(height: 8),
                    const Text(
                      'Detail Laporan',
                      style: TextStyle(
                        color: _detailBlue,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 22),
                    if (compact)
                      Column(
                        children: [
                          _mainCard(draft, result),
                          const SizedBox(height: 18),
                          _sideCard(draft, result),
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
                                _mainCard(draft, result),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 40,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _ColumnHeading('Informasi Pendukung'),
                                const SizedBox(height: 8),
                                _sideCard(draft, result),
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
        },
      );

  Widget _breadcrumb() => TextButton.icon(
    onPressed: () => Navigator.of(context).pushNamed('/history'),
    icon: const Icon(Icons.arrow_back, size: 17),
    label: const Text('Kembali ke Riwayat'),
    style: TextButton.styleFrom(
      foregroundColor: _detailMuted,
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
    Color colorFor(String key) => switch (key) {
      'baik' => const Color(0xFF2E9B67),
      'luka_ringan' => const Color(0xFFE0A12B),
      'luka_sedang' => const Color(0xFFE47B2C),
      'luka_berat' => const Color(0xFFD14B4B),
      'meninggal' => const Color(0xFF586579),
      'belum_diketahui' => const Color(0xFF7D5BB8),
      _ => _detailBlue,
    };
    Widget row(String key, String label, int count) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          labels.containsKey(key)
              ? AppAssetIcon('common/condition_$key', size: 20)
              : Icon(iconFor(key), size: 18, color: colorFor(key)),
          const SizedBox(width: 9),
          Expanded(child: Text(label)),
          Text(
            '$count',
            style: const TextStyle(
              color: _detailNavy,
              fontWeight: FontWeight.w800,
            ),
          ),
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
          _detailSectionCard(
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
          _detailSectionCard(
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

  Widget _detailSectionCard({required String title, required Widget child}) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FBFE),
          border: Border.all(color: const Color(0xFFDCE5EF)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: _detailNavy,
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
              color: _detailNavy,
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

  Widget _mainCard(ReportDraft draft, ReportSubmissionResult result) =>
      Container(
        width: double.infinity,
        padding: EdgeInsets.all(
          MediaQuery.sizeOf(context).width < 600 ? 18 : 26,
        ),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _photoViewer(draft),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Informasi Laporan',
                  style: TextStyle(
                    color: _detailNavy,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 16),
                _statusBadge(result),
              ],
            ),
            const SizedBox(height: 16),
            _infoLine(
              const AppAssetIcon('common/report', size: 20),
              'Kode Laporan',
              result.reportNumber,
              copy: true,
            ),
            _infoLine(
              AppAssetIcon(disasterIconAsset(draft.hazard ?? ''), size: 20),
              'Jenis Bencana',
              draft.hazard ?? 'Jenis bencana tidak tersedia',
            ),
            _infoLine(
              const AppAssetIcon('common/location', size: 20),
              'Lokasi',
              draft.location ?? 'Lokasi tidak tersedia',
            ),
            _infoLine(
              const AppAssetIcon('common/calendar', size: 20),
              'Tanggal',
              _date(result.submittedAt),
            ),
            const Divider(height: 28),
            const SizedBox(height: 4),
            const Text(
              'Data Korban dan Kondisi',
              style: TextStyle(
                color: _detailNavy,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${draft.victimCount ?? '—'} Orang Terdampak',
              style: const TextStyle(
                color: _detailBlue,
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
              style: TextStyle(color: _detailNavy, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            _needsDisplay(draft),
            const SizedBox(height: 20),
            const Text(
              'Keterangan',
              style: TextStyle(color: _detailNavy, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 7),
            Text(
              draft.additionalNotes.trim().isEmpty
                  ? 'Tidak ada keterangan tambahan.'
                  : draft.additionalNotes,
              style: const TextStyle(color: Color(0xFF4D5D72), height: 1.55),
            ),
          ],
        ),
      );

  Widget _photoViewer(ReportDraft draft) {
    if (draft.photos.isEmpty) {
      final asset = _hazardImage(draft.hazard);
      if (asset != null) {
        return InkWell(
          onTap: () => _showLargePhoto(assetPath: asset),
          borderRadius: BorderRadius.circular(12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              asset,
              width: double.infinity,
              height: 300,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _photoUnavailable(),
            ),
          ),
        );
      }
      return Container(
        width: double.infinity,
        height: 210,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_outlined, size: 42, color: _detailMuted),
            SizedBox(height: 8),
            Text(
              'Foto laporan tidak tersedia',
              style: TextStyle(color: _detailMuted),
            ),
          ],
        ),
      );
    }
    final selected = _selectedPhoto.clamp(0, draft.photos.length - 1).toInt();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => _showLargePhoto(dataUrl: draft.photos[selected]),
          borderRadius: BorderRadius.circular(12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: _photoImage(
              draft.photos[selected],
              width: double.infinity,
              height: 300,
              fit: BoxFit.cover,
            ),
          ),
        ),
        if (draft.photos.length > 1) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var index = 0; index < draft.photos.length; index++)
                InkWell(
                  onTap: () => setState(() => _selectedPhoto = index),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: selected == index ? _detailBlue : _detailBorder,
                        width: selected == index ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: _photoImage(
                        draft.photos[index],
                        width: 66,
                        height: 54,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _photoImage(
    String dataUrl, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
  }) {
    try {
      if (dataUrl.startsWith('http://') || dataUrl.startsWith('https://')) {
        return Image.network(
          dataUrl,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => _photoPlaceholder(width, height),
        );
      }
      return Image.memory(
        base64Decode(dataUrl.split(',').last),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _photoPlaceholder(width, height),
      );
    } catch (_) {
      return _photoPlaceholder(width, height);
    }
  }

  Widget _photoUnavailable() => Container(
    width: double.infinity,
    height: 210,
    decoration: BoxDecoration(
      color: const Color(0xFFF1F5F9),
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.image_outlined, size: 42, color: _detailMuted),
        SizedBox(height: 8),
        Text(
          'Foto laporan tidak tersedia',
          style: TextStyle(color: _detailMuted),
        ),
      ],
    ),
  );

  String? _hazardImage(String? hazard) => switch (hazard) {
    'Banjir' => 'assets/home_flood.png',
    'Tanah Longsor' => 'assets/home_landslide.png',
    'Gempa' => 'assets/home_earthquake.png',
    'Kebakaran' => 'assets/home_fire.png',
    'Angin Kencang' => 'assets/home_wind.png',
    _ => null,
  };

  Future<void> _showLargePhoto({String? dataUrl, String? assetPath}) async {
    Widget image;
    if (dataUrl != null) {
      try {
        image = dataUrl.startsWith('http://') || dataUrl.startsWith('https://')
            ? Image.network(
                dataUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => _photoPlaceholder(null, null),
              )
            : Image.memory(
                base64Decode(dataUrl.split(',').last),
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => _photoPlaceholder(null, null),
              );
      } catch (_) {
        image = _photoPlaceholder(null, null);
      }
    } else if (assetPath != null) {
      image = Image.asset(
        assetPath,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _photoPlaceholder(null, null),
      );
    } else {
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(24),
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(child: Center(child: image)),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                tooltip: 'Tutup foto',
                onPressed: () => Navigator.of(dialogContext).pop(),
                color: Colors.white,
                icon: const Icon(Icons.close),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photoPlaceholder(double? width, double? height) => Container(
    width: width,
    height: height,
    color: const Color(0xFFF1F5F9),
    alignment: Alignment.center,
    child: const Icon(Icons.broken_image_outlined, color: _detailMuted),
  );

  Widget _sideCard(ReportDraft draft, ReportSubmissionResult result) {
    final coordinates = draft.coordinates;
    final point =
        coordinates != null &&
            hasValidMapCoordinates(coordinates.latitude, coordinates.longitude)
        ? MapCoordinate(coordinates.latitude, coordinates.longitude)
        : null;
    final hasCoordinates = point != null;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lokasi',
                style: TextStyle(
                  color: _detailNavy,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                draft.location ?? 'Lokasi tidak tersedia',
                style: const TextStyle(color: Color(0xFF4D5D72)),
              ),
              const SizedBox(height: 12),
              if (point == null)
                Container(
                  height: 220,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Koordinat laporan tidak tersedia.',
                    style: TextStyle(color: _detailMuted),
                  ),
                )
              else
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: OsmMapView(
                    initialCenter: point,
                    initialZoom: 13,
                    height: 220,
                    selectedLocation: point,
                    selectedLocationLabel: draft.location,
                    onSelectedLocationTap: () =>
                        _showMessage('${point.latitude}, ${point.longitude}'),
                  ),
                ),
              if (coordinates != null) ...[
                const SizedBox(height: 7),
                Text(
                  '${coordinates.latitude.toStringAsFixed(6)}, ${coordinates.longitude.toStringAsFixed(6)}',
                  style: const TextStyle(color: _detailMuted, fontSize: 12),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: hasCoordinates
                        ? () => _openGoogleMaps(draft)
                        : null,
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Buka di Google Maps'),
                  ),
                  OutlinedButton.icon(
                    onPressed: hasCoordinates
                        ? () => Navigator.of(context).pushNamed(
                            '/map',
                            arguments: DisasterMapFocus(
                              coordinate: point,
                              label: draft.location ?? 'Lokasi laporan',
                            ),
                          )
                        : null,
                    icon: const Icon(Icons.public),
                    label: const Text('Lihat di Peta'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Informasi Pelapor',
                style: TextStyle(
                  color: _detailNavy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                draft.reporterName?.trim().isNotEmpty == true
                    ? draft.reporterName!.trim()
                    : 'Pelapor simulasi',
                style: const TextStyle(color: Color(0xFF4D5D72)),
              ),
              if (result.isSimulation) ...[
                const SizedBox(height: 4),
                const Text(
                  'Data simulasi · belum tersimpan di server',
                  style: TextStyle(color: _detailMuted, fontSize: 12),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _shareReport(result),
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Bagikan Laporan'),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: () => _openStatus(result),
                  icon: const Icon(Icons.timeline),
                  label: const Text('Lihat Status Laporan'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoLine(
    Widget icon,
    String label,
    String value, {
    bool copy = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        icon,
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: _detailMuted, fontSize: 12),
              ),
              const SizedBox(height: 2),
              SelectableText(
                value,
                style: const TextStyle(
                  color: _detailNavy,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        if (copy)
          IconButton(
            tooltip: 'Salin kode laporan',
            visualDensity: VisualDensity.compact,
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              _showMessage('Kode laporan berhasil disalin.');
            },
            icon: const Icon(Icons.copy, size: 17),
          ),
      ],
    ),
  );

  Widget _statusBadge(ReportSubmissionResult result) {
    final status = _statusLabel(result);
    final color = reportStatusTint(status);
    final textColor = reportStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        result.isSimulation ? '$status · Simulasi' : status,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    border: Border.all(color: _detailBorder),
    borderRadius: BorderRadius.circular(16),
  );
}
