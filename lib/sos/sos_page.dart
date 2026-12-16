// Flutter Web SOS screen uses the browser's Geolocation API.
// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'package:flutter/material.dart';

import '../auth_state.dart';
import '../map/map_location_services.dart';
import '../map/map_models.dart';
import '../models/disaster_category.dart';
import '../services/api_client.dart';
import '../services/report_submission_api.dart';
import 'sos_flow_controller.dart';

const _sosRed = Color(0xFFB71C1C);
const _sosNavy = Color(0xFF17385D);
const _sosCanvas = Color(0xFFF4F6F9);

class SosEmergencyPage extends StatefulWidget {
  const SosEmergencyPage({
    this.locationProvider,
    this.categoriesProvider,
    this.reportSubmitter,
    this.countdownSeconds = 5,
    super.key,
  });

  final SosLocationProvider? locationProvider;
  final SosCategoriesProvider? categoriesProvider;
  final SosReportSubmitter? reportSubmitter;
  final int countdownSeconds;

  @override
  State<SosEmergencyPage> createState() => _SosEmergencyPageState();
}

class _SosEmergencyPageState extends State<SosEmergencyPage> {
  final ApiClient _apiClient = ApiClient(
    onUnauthorized: AuthState.instance.clearLocalSession,
  );
  late final SosFlowController _controller;
  bool _loginRedirectScheduled = false;

  @override
  void initState() {
    super.initState();
    _controller = SosFlowController(
      locationProvider: widget.locationProvider ?? _getBrowserLocation,
      categoriesProvider: widget.categoriesProvider ?? _loadCategories,
      submitReport: widget.reportSubmitter ?? _submit,
      countdownSeconds: widget.countdownSeconds,
    )..addListener(_onChanged);
    _controller.start();
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {});
    if (_controller.failureStatusCode == 401 && !_loginRedirectScheduled) {
      _loginRedirectScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
        }
      });
    }
  }

  Future<MapCoordinate> _getBrowserLocation() async {
    try {
      return await DeviceLocationService().currentLocation();
    } on DeviceLocationPermissionDenied {
      throw const SosLocationPermissionDenied();
    }
  }

  Future<List<DisasterCategory>> _loadCategories() async {
    final response = await _apiClient.get('/disaster-categories');
    final decoded = ApiClient.decodeObject(response);
    if (response.statusCode != 200) {
      throw ApiException(
        ApiClient.messageFrom(decoded, 'Kategori gagal dimuat.'),
        statusCode: response.statusCode,
        body: decoded,
      );
    }
    final data = decoded['data'];
    final values = data is Map ? data['categories'] : null;
    if (values is! List) {
      throw const ApiException('Daftar kategori dari server tidak valid.');
    }
    return values
        .whereType<Map>()
        .map(
          (item) => DisasterCategory.fromJson(Map<String, dynamic>.from(item)),
        )
        .where((category) => category.id > 0 && category.isActive)
        .toList(growable: false);
  }

  Future<ReportApiSubmission> _submit(Map<String, String> fields) async {
    final token = AuthState.instance.token;
    if (token == null || token.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
        }
      });
      throw const ApiException(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
        statusCode: 401,
      );
    }
    return submitSosReportFields(
      client: _apiClient,
      token: token,
      fields: fields,
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  void _cancel() {
    if (!_controller.cancel()) return;
    Navigator.of(context).pop();
  }

  Future<void> _retryBeforePost() async {
    final shouldRetry = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Coba kirim ulang?'),
        content: const Text(
          'Belum ada laporan yang dikirim. Coba lagi akan mengulang pemeriksaan kategori dan pengambilan lokasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Kirim ulang'),
          ),
        ],
      ),
    );
    if (!mounted || shouldRetry != true) return;
    await _controller.restart();
  }

  void _openCreatedReport() {
    final result = _controller.result;
    if (result == null) return;
    Navigator.of(context)
        .pushNamed('/report/detail/${Uri.encodeComponent(result.reportId)}');
  }

  void _returnHome() =>
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);

  @override
  Widget build(BuildContext context) {
    final stage = _controller.stage;
    final isSuccess = stage == SosStage.success;
    final isBusy =
        stage == SosStage.countdown ||
        stage == SosStage.acquiringLocation ||
        stage == SosStage.sending;
    return PopScope(
      canPop: !isBusy || stage == SosStage.countdown,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _controller.cancel();
      },
      child: Scaffold(
        backgroundColor: _sosCanvas,
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: _sosNavy,
          elevation: 0,
          title: const Text('SOS Darurat'),
          leading: IconButton(
            tooltip: 'Kembali',
            onPressed: isBusy && stage != SosStage.countdown ? null : _cancel,
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE4E9F0)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0D17385D),
                        blurRadius: 24,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: isSuccess ? _successContent() : _stageContent(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stageContent() {
    final stage = _controller.stage;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: const Color(0xFFFFEBEE),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.sos, color: _sosRed, size: 36),
        ),
        const SizedBox(height: 16),
        const Text(
          'SOS DARURAT',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _sosNavy,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        if (stage == SosStage.countdown) ...[
          _countdownIndicator(),
          const SizedBox(height: 14),
          const Text(
            'SOS akan terkirim dalam',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 7),
          Text(
            'Lokasi GPS sedang diminta. SOS dikirim setelah hitung mundur selesai.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF68778A), height: 1.4),
          ),
          const SizedBox(height: 18),
          _statusTile(
            icon: Icons.my_location,
            title: 'Mengambil lokasi GPS',
            subtitle: 'Permintaan SOS membutuhkan koordinat yang valid.',
            color: _sosNavy,
          ),
        ] else if (stage == SosStage.acquiringLocation) ...[
          const CircularProgressIndicator(color: _sosRed),
          const SizedBox(height: 14),
          const Text(
            'Menunggu lokasi GPS yang valid...',
            textAlign: TextAlign.center,
          ),
        ] else if (stage == SosStage.sending) ...[
          const CircularProgressIndicator(color: _sosRed),
          const SizedBox(height: 14),
          const Text('Mengirim SOS ke server...', textAlign: TextAlign.center),
        ] else if (stage == SosStage.locationUnavailable) ...[
          Text(
            _controller.message ?? 'Lokasi belum tersedia.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          const Text(
            'Di Chrome: buka ikon pengaturan situs di sebelah alamat website, izinkan Lokasi, lalu coba lagi. Alamat manual saja tidak cukup untuk mengirim laporan tanpa koordinat GPS.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _controller.retryLocation,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ),
        ] else ...[
          Text(
            _controller.message ?? 'SOS belum terkirim.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          if (_controller.failureStatusCode == 422)
            const Text(
              'Periksa pesan validasi server. Data SOS tidak dikonfirmasi terkirim.',
              textAlign: TextAlign.center,
            ),
          if (_controller.sendAttempts > 0) ...[
            const Text(
              'Server belum mengonfirmasi hasil penyimpanan. Periksa Riwayat laporan sebelum mencoba SOS lagi untuk menghindari laporan ganda.',
              textAlign: TextAlign.center,
            ),
          ],
          if (_controller.sendAttempts == 0) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _retryBeforePost,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ),
          ],
        ],
        if (stage == SosStage.countdown ||
            stage == SosStage.acquiringLocation ||
            stage == SosStage.locationUnavailable) ...[
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _cancel,
              style: OutlinedButton.styleFrom(
                foregroundColor: _sosRed,
                side: const BorderSide(color: Color(0xFFFFCDD2)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Batalkan SOS'),
            ),
          ),
        ] else ...[
          const SizedBox(height: 12),
          TextButton(
            onPressed: _returnHome,
            child: const Text('Kembali ke Beranda'),
          ),
        ],
      ],
    );
  }

  Widget _successContent() {
    final result = _controller.result!;
    final coordinate = _controller.coordinate;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: const Color(0xFFE7F5EC),
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Icon(
            Icons.check_circle,
            color: Color(0xFF168344),
            size: 44,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'SOS BERHASIL TERKIRIM',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF126B38),
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        const Text('Nomor laporan'),
        SelectableText(
          result.reportNumber,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 18),
        _statusTile(
          icon: Icons.priority_high_rounded,
          title: 'Prioritas KRITIS',
          subtitle: 'Laporan telah diteruskan ke sistem.',
          color: _sosRed,
        ),
        if (coordinate != null) ...[
          const SizedBox(height: 10),
          _statusTile(
            icon: Icons.location_on_outlined,
            title: 'Lokasi terkirim',
            subtitle:
                '${coordinate.latitude.toStringAsFixed(6)}, ${coordinate.longitude.toStringAsFixed(6)}',
            color: _sosNavy,
          ),
        ],
        const SizedBox(height: 14),
        const Text(
          'Jika dalam bahaya, hubungi layanan darurat setempat.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pushNamed(
              '/sos/complete/${Uri.encodeComponent(result.reportId)}',
            ),
            style: FilledButton.styleFrom(
              backgroundColor: _sosRed,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Lengkapi Informasi SOS'),
          ),
        ),
        TextButton(
          onPressed: _openCreatedReport,
          child: const Text('Lihat laporan'),
        ),
        TextButton(
          onPressed: _returnHome,
          child: const Text('Kembali ke Beranda'),
        ),
      ],
    );
  }

  Widget _countdownIndicator() => Container(
    width: 142,
    height: 142,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: const Color(0xFFFFF3F3),
      border: Border.all(color: const Color(0xFFFFCDD2), width: 6),
    ),
    alignment: Alignment.center,
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: animation,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: Text(
        '${_controller.remainingSeconds}',
        key: ValueKey(_controller.remainingSeconds),
        style: const TextStyle(
          color: _sosRed,
          fontSize: 64,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    ),
  );

  Widget _statusTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF7F9FC),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: const Color(0xFFE8EDF3)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF68778A),
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
