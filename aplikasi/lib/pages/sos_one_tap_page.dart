part of '../main.dart';

const _sosRed = Color(0xFFB4232E);
const _sosDeepRed = Color(0xFF861B25);

enum _SosStage {
  countdown,
  waitingForLocation,
  locationUnavailable,
  sending,
  sendFailed,
  success,
}

ReportData buildSosReport(LatLng position) {
  if (!position.latitude.isFinite ||
      !position.longitude.isFinite ||
      position.latitude < -90 ||
      position.latitude > 90 ||
      position.longitude < -180 ||
      position.longitude > 180) {
    throw ArgumentError('Koordinat GPS tidak valid.');
  }
  final address = 'Koordinat: ${position.latitude}, ${position.longitude}';
  return ReportData(
    id: 'SOS-${DateTime.now().microsecondsSinceEpoch}',
    kind: 'Bencana Lainnya',
    title: 'SOS - Butuh bantuan segera',
    location: address,
    address: address,
    victims: 0,
    condition: '',
    needs: const [],
    description: 'SOS satu ketukan. Pengirim membutuhkan bantuan segera. Rincian belum diisi.',
    number: '',
    createdAt: DateTime.now().toIso8601String(),
    status: 'Belum terkirim',
    latitude: position.latitude,
    longitude: position.longitude,
  );
}

class SosOneTapPage extends StatefulWidget {
  const SosOneTapPage({
    super.key,
    required this.session,
    required this.onReportChanged,
    required this.onRemoveLocalReport,
    this.locationProvider,
    this.submitReport,
  });

  final AuthSession session;
  final ValueChanged<ReportData> onReportChanged;
  final ValueChanged<String> onRemoveLocalReport;
  final Future<LatLng> Function()? locationProvider;
  final Future<Map<String, dynamic>> Function(ReportData)? submitReport;

  @override
  State<SosOneTapPage> createState() => _SosOneTapPageState();
}

class _SosOneTapPageState extends State<SosOneTapPage> {
  static const _countdownLength = 5;

  final _manualAddress = TextEditingController();
  Timer? _countdownTimer;
  late Future<LatLng?> _locationFuture;
  _SosStage _stage = _SosStage.countdown;
  int _secondsRemaining = _countdownLength;
  LatLng? _position;
  String? _locationError;
  String? _sendError;
  ReportData? _pendingReport;
  bool _detailsSaved = false;
  ReportData? _sentReport;
  String? _reportNumber;
  String? _localReportId;
  bool _locationServiceDisabled = false;
  bool _countdownFinished = false;
  bool _cancelled = false;
  bool _isSubmitting = false;
  bool _savedLocally = false;
  bool _categoryUnavailable = false;

  @override
  void initState() {
    super.initState();
    _locationFuture = _locate();
    _startCountdown();
  }

  @override
  void dispose() {
    _cancelled = true;
    _countdownTimer?.cancel();
    _manualAddress.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _cancelled) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining > 1) {
        setState(() => _secondsRemaining--);
        return;
      }
      timer.cancel();
      _finishCountdown();
    });
  }

  Future<LatLng?> _locate() async {
    try {
      final position = widget.locationProvider == null
          ? await _getDeviceLocation()
          : await widget.locationProvider!();
      if (!mounted || _cancelled) return null;
      if (!position.latitude.isFinite ||
          !position.longitude.isFinite ||
          position.latitude < -90 ||
          position.latitude > 90 ||
          position.longitude < -180 ||
          position.longitude > 180) {
        throw const FormatException('Koordinat lokasi tidak valid.');
      }
      setState(() {
        _position = position;
        _locationError = null;
      });
      return position;
    } catch (error) {
      if (!mounted || _cancelled) return null;
      _countdownTimer?.cancel();
      setState(() {
        _stage = _SosStage.locationUnavailable;
        _locationError = error is _SosLocationFailure
            ? error.message
            : 'Lokasi GPS tidak dapat diperoleh. Periksa GPS dan izin lokasi.';
        _locationServiceDisabled =
            error is _SosLocationFailure && error.serviceDisabled;
      });
      return null;
    }
  }

  Future<LatLng> _getDeviceLocation() async {
    final serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
    if (!mounted || _cancelled) {
      throw const _SosLocationFailure('Permintaan SOS dibatalkan.');
    }
    if (!serviceEnabled) {
      throw const _SosLocationFailure(
        'Layanan lokasi mati. Aktifkan GPS untuk mengirim SOS.',
        serviceDisabled: true,
      );
    }
    var permission = await geo.Geolocator.checkPermission();
    if (!mounted || _cancelled) {
      throw const _SosLocationFailure('Permintaan SOS dibatalkan.');
    }
    if (permission == geo.LocationPermission.denied) {
      permission = await geo.Geolocator.requestPermission();
      if (!mounted || _cancelled) {
        throw const _SosLocationFailure('Permintaan SOS dibatalkan.');
      }
    }
    if (permission == geo.LocationPermission.denied ||
        permission == geo.LocationPermission.deniedForever) {
      throw const _SosLocationFailure(
        'Izin lokasi ditolak. Izinkan akses lokasi di pengaturan perangkat.',
      );
    }
    final position = await geo.Geolocator.getCurrentPosition(
      locationSettings: const geo.LocationSettings(
        accuracy: geo.LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    if (!mounted || _cancelled) {
      throw const _SosLocationFailure('Permintaan SOS dibatalkan.');
    }
    return LatLng(position.latitude, position.longitude);
  }

  Future<void> _finishCountdown() async {
    if (_countdownFinished || _cancelled || !mounted) return;
    _countdownFinished = true;
    setState(() => _stage = _SosStage.waitingForLocation);
    final position = await _locationFuture;
    if (!mounted || _cancelled || position == null) return;
    _position = position;
    await _sendReport(_pendingReport ?? buildSosReport(position));
  }

  void _cancel() {
    if (_isSubmitting) return;
    _cancelled = true;
    _countdownTimer?.cancel();
    Navigator.of(context).pop();
  }

  Future<void> _retryLocation() async {
    if (_isSubmitting) return;
    _cancelled = false;
    _countdownFinished = false;
    setState(() {
      _stage = _SosStage.countdown;
      _secondsRemaining = _countdownLength;
      _position = null;
      _locationError = null;
      _locationServiceDisabled = false;
    });
    _locationFuture = _locate();
    _startCountdown();
  }

  Future<void> _openLocationSettings() async {
    try {
      final opened = _locationServiceDisabled
          ? await geo.Geolocator.openLocationSettings()
          : await geo.Geolocator.openAppSettings();
      if (!mounted || opened) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan lokasi tidak dapat dibuka.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan lokasi tidak dapat dibuka.')),
      );
    }
  }

  Future<void> _sendReport(ReportData report) async {
    if (_isSubmitting || _cancelled || !mounted) return;
    setState(() {
      _isSubmitting = true;
      _stage = _SosStage.sending;
      _sendError = null;
      _categoryUnavailable = false;
    });
    _pendingReport = report;

    try {
      final response = widget.submitReport == null
          ? await kirimLaporanKeApi(
              report,
              acceptedStatusCodes: const {200, 201},
              isSos: true,
              titleOverride: 'SOS - Butuh bantuan segera',
            )
          : await widget.submitReport!(report);
      final id = response['id']?.toString();
      final reportNumber = response['report_number']?.toString().trim();
      if (id == null || id.isEmpty) {
        throw Exception('Server tidak mengembalikan ID laporan.');
      }
      if (reportNumber == null || reportNumber.isEmpty) {
        throw Exception('Server tidak mengembalikan nomor laporan.');
      }

      final sentReport = ReportData(
        id: id,
        kind: report.kind,
        title: report.title,
        location: report.location,
        address: report.address,
        victims: 0,
        condition: '',
        needs: const [],
        description: report.description,
        number: reportNumber,
        createdAt: response['created_at']?.toString() ?? report.createdAt,
        status: response['status']?.toString() ?? 'menunggu',
        latitude: report.latitude,
        longitude: report.longitude,
      );

      ReportData savedReport = sentReport;
      try {
        savedReport = await _ReportStorage.save(sentReport);
      } catch (_) {
        // Pengiriman telah diterima server; status sukses tetap sah.
      }
      final localId = _localReportId;
      if (localId != null) {
        try {
          await _ReportStorage.removeById(localId);
          widget.onRemoveLocalReport(localId);
        } catch (_) {
          // Kegagalan menghapus salinan lokal tidak membatalkan laporan server.
        }
      }
      widget.onReportChanged(savedReport);
      if (!mounted) return;
      setState(() {
        _sentReport = savedReport;
        _reportNumber = reportNumber;
        _savedLocally = false;
        _isSubmitting = false;
        _stage = _SosStage.success;
      });
    } catch (error) {
      final errorText = error.toString().replaceFirst('Exception: ', '').trim();
      if (_isSessionExpired(errorText)) {
        await widget.session.logout();
        if (mounted) {
          Navigator.of(
            context,
            rootNavigator: true,
          ).popUntil((route) => route.isFirst);
        }
        return;
      }

      final categoryUnavailable = errorText.contains(
        'tidak cocok dengan kategori server',
      );
      var savedLocally = _savedLocally;
      if (!categoryUnavailable && !savedLocally) {
        try {
          final localReport = await _ReportStorage.save(
            report.asUnsyncedLocal(),
          );
          _localReportId = localReport.id;
          widget.onReportChanged(localReport);
          savedLocally = true;
        } catch (_) {
          // Tetap tampilkan kegagalan kirim bila penyimpanan perangkat gagal.
        }
      }

      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _stage = _SosStage.sendFailed;
        _savedLocally = savedLocally;
        _categoryUnavailable = categoryUnavailable;
        _sendError = _friendlySendError(error, errorText);
      });
    }
  }

  bool _isSessionExpired(String message) =>
      message.contains('Sesi login habis') ||
      message.contains('Sesi login tidak ditemukan') ||
      message.contains('HTTP 401');

  String _friendlySendError(Object error, String message) {
    if (error is TimeoutException) {
      return 'Waktu menunggu server habis. Periksa koneksi lalu coba lagi.';
    }
    if (error is http.ClientException || error is io.IOException) {
      return 'Koneksi ke server terputus. Periksa koneksi lalu coba lagi.';
    }
    return message;
  }

  Future<void> _retrySend() async {
    final report = _pendingReport;
    if (report == null || _isSubmitting) return;
    await _sendReport(report);
  }

  Future<void> _openReportDetail() async {
    final report = _sentReport;
    if (report == null) return;
    final updated = await Navigator.of(context).push<ReportData>(
      MaterialPageRoute(builder: (_) => _SosDetailsForm(report.id)),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _sentReport = updated;
      _detailsSaved = true;
    });
    widget.onReportChanged(updated);
    try {
      await _ReportStorage.save(updated);
    } catch (_) {
      // The server already accepted the update.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Rincian SOS tersimpan pada laporan yang sama.'),
      ),
    );
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => ReportDetailPage(report: updated)),
    );
  }

  Widget _actionButton({
    required String label,
    required VoidCallback? onPressed,
    bool primary = true,
  }) => SizedBox(
    width: double.infinity,
    height: 58,
    child: primary
        ? FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _sosRed,
              foregroundColor: Colors.white,
            ),
            onPressed: onPressed,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          )
        : OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: _sosDeepRed,
              side: const BorderSide(color: _sosRed, width: 2),
            ),
            onPressed: onPressed,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
  );

  Widget _buildCountdown() {
    final waiting = _stage == _SosStage.waitingForLocation;
    final sending = _stage == _SosStage.sending;
    final title = sending
        ? 'Mengirim SOS...'
        : waiting
        ? 'Menunggu lokasi GPS...'
        : 'Mengirim SOS dalam $_secondsRemaining...';
    final locationText = _position == null
        ? 'Mendeteksi lokasi...'
        : 'Lokasi ditemukan';

    return Scaffold(
      backgroundColor: _sosRed,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.sos_rounded, color: Colors.white, size: 84),
                  const SizedBox(height: 24),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      height: 1.18,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    locationText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 32),
                  if (sending)
                    const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  else
                    SizedBox(
                      height: 68,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: _sosDeepRed,
                        ),
                        onPressed: _cancel,
                        child: const Text(
                          'BATAL',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLocationUnavailable() => Scaffold(
    backgroundColor: bg,
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Kembali ke Beranda',
        onPressed: _cancel,
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: const Text('SOS'),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        children: [
          const Icon(Icons.location_off_rounded, color: _sosRed, size: 64),
          const SizedBox(height: 16),
          const Text(
            'SOS belum bisa dikirim',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _sosDeepRed,
              fontSize: 27,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _locationError ?? 'Lokasi GPS belum tersedia.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: navy, fontSize: 17, height: 1.4),
          ),
          const SizedBox(height: 12),
          const Text(
            'Alamat manual tidak menggantikan koordinat GPS yang diwajibkan server. SOS tidak akan dikirim tanpa koordinat yang valid.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _manualAddress,
            minLines: 2,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Alamat manual (opsional)',
              hintText: 'Contoh: Jalan dan patokan lokasi',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 18),
          _actionButton(label: 'Coba lagi', onPressed: _retryLocation),
          if (!kIsWeb) ...[
            const SizedBox(height: 12),
            _actionButton(
              label: 'Buka pengaturan',
              onPressed: _openLocationSettings,
              primary: false,
            ),
          ],
          const SizedBox(height: 12),
          _actionButton(
            label: 'Kembali ke Beranda',
            onPressed: _cancel,
            primary: false,
          ),
        ],
      ),
    ),
  );

  Widget _buildSendFailed() => Scaffold(
    backgroundColor: bg,
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Kembali ke Beranda',
        onPressed: _cancel,
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: const Text('SOS'),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        children: [
          const Icon(Icons.cloud_off_rounded, color: _sosRed, size: 64),
          const SizedBox(height: 16),
          Text(
            _categoryUnavailable
                ? 'SOS belum dikirim'
                : _savedLocally
                ? 'SOS belum terkirim, disimpan di perangkat'
                : 'SOS belum terkirim dan belum dapat disimpan',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _sosDeepRed,
              fontSize: 25,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _categoryUnavailable
                ? 'Kategori "Bencana Lainnya" tidak ditemukan pada daftar kategori server. Tidak ada kategori lain yang dipilih.'
                : _sendError ?? 'Periksa koneksi lalu coba lagi.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: navy, fontSize: 16, height: 1.4),
          ),
          if (_savedLocally) ...[
            const SizedBox(height: 10),
            const Text(
              'Status laporan: Belum terkirim',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 14),
            ),
          ],
          const SizedBox(height: 24),
          _actionButton(
            label: 'Coba kirim lagi',
            onPressed: _isSubmitting ? null : _retrySend,
          ),
          if (_isSubmitting) ...[
            const SizedBox(height: 12),
            const Center(child: CircularProgressIndicator()),
          ],
          const SizedBox(height: 12),
          _actionButton(
            label: 'Kembali ke Beranda',
            onPressed: _isSubmitting ? null : _cancel,
            primary: false,
          ),
        ],
      ),
    ),
  );

  Widget _buildSuccess() {
    final report = _sentReport!;
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF17804A),
                size: 78,
              ),
              const SizedBox(height: 14),
              const Text(
                'SOS terkirim',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: navy,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Nomor laporan: ${_reportNumber ?? report.number}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: navy,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Jika dalam bahaya, hubungi layanan darurat setempat.',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 16, height: 1.4),
              ),
              const SizedBox(height: 28),
              _actionButton(
                label: _detailsSaved ? 'Lihat rincian' : 'Tambah rincian',
                onPressed: _detailsSaved
                    ? () {
                        Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => ReportDetailPage(report: report),
                          ),
                        );
                      }
                    : _openReportDetail,
              ),
              const SizedBox(height: 12),
              _actionButton(
                label: 'Kembali ke Beranda',
                onPressed: _cancel,
                primary: false,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => switch (_stage) {
    _SosStage.countdown ||
    _SosStage.waitingForLocation ||
    _SosStage.sending => _buildCountdown(),
    _SosStage.locationUnavailable => _buildLocationUnavailable(),
    _SosStage.sendFailed => _buildSendFailed(),
    _SosStage.success => _buildSuccess(),
  };
}

class _SosLocationFailure implements Exception {
  const _SosLocationFailure(this.message, {this.serviceDisabled = false});

  final String message;
  final bool serviceDisabled;
}

class _SosDetailsForm extends StatefulWidget {
  const _SosDetailsForm(this.id);
  final String id;
  @override
  State<_SosDetailsForm> createState() => _SosDetailsFormState();
}

class _SosDetailsFormState extends State<_SosDetailsForm> {
  late Future<List<Map<String, dynamic>>> categories = _ambilKategoriDariApi();
  final condition = TextEditingController();
  final count = TextEditingController();
  final notes = TextEditingController();
  final needs = TextEditingController();
  String? choice;
  bool? victims;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    for (final ctl in [condition, count, notes, needs]) {
      ctl.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (busy) return;
    final total = victims == true ? int.tryParse(count.text.trim()) : 0;
    final items = needs.text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();
    if (choice == null ||
        victims == null ||
        total == null ||
        (victims == true && total < 1) ||
        condition.text.trim().isEmpty ||
        items.length > 20 ||
        items.any((e) => e.length > 255)) {
      setState(
        () => error = 'Pilih kategori dan status korban, isi kondisi serta jumlah yang sesuai. Maksimal 20 kebutuhan, masing-masing 255 karakter.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final headers = await _headerDenganToken();
      final response = await http
          .post(
            sosDetailsUri(widget.id),
            headers: {...headers, 'Content-Type': 'application/json'},
            body: jsonEncode({
              'category_id': int.parse(choice!),
              'has_victims': victims,
              'victim_count': total,
              'victim_condition': condition.text.trim(),
              if (notes.text.trim().isNotEmpty)
                'additional_notes': notes.text.trim(),
              if (items.isNotEmpty) 'needs': items,
            }),
          )
          .timeout(const Duration(seconds: 30));
      if (response.statusCode == 401)
        throw Exception('Masuk ulang untuk melengkapi laporan.');
      if (response.statusCode == 422)
        throw Exception('Data ditolak. Periksa isian dan kategori.');
      final payload = jsonDecode(utf8.decode(response.bodyBytes));
      final data = payload is Map && payload['success'] == true
          ? payload['data']
          : null;
      final row = data is Map ? data['report'] : null;
      if (response.statusCode != 200 ||
          row is! Map ||
          row['id'].toString() != widget.id) {
        throw const FormatException();
      }
      final result = ReportData.fromApiJson(Map<String, dynamic>.from(row));
      if (mounted) Navigator.of(context).pop(result);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e.toString().startsWith('Exception: ')
              ? e.toString().substring(11)
              : 'Penyimpanan belum terkonfirmasi. Periksa riwayat laporan sebelum mengulang.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Rincian SOS')),
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: busy,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Lengkapi laporan yang sudah terkirim.',
                style: TextStyle(color: navy, fontWeight: FontWeight.bold),
              ),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: categories,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done)
                    return const LinearProgressIndicator();
                  final options = snapshot.data;
                  if (options == null || options.isEmpty) {
                    return TextButton(
                      onPressed: () => setState(() {
                        choice = null;
                        categories = _ambilKategoriDariApi();
                      }),
                      child: const Text('Muat ulang kategori'),
                    );
                  }
                  return DropdownButtonFormField<String>(
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Kategori bencana',
                    ),
                    items: [
                      for (final row in options)
                        DropdownMenuItem(
                          value: row['id'].toString(),
                          child: Text(row['name'].toString()),
                        ),
                    ],
                    onChanged: (v) => setState(() => choice = v),
                  );
                },
              ),
              DropdownButtonFormField<bool>(
                decoration: const InputDecoration(labelText: 'Ada korban?'),
                items: const [
                  DropdownMenuItem(value: true, child: Text('Ada')),
                  DropdownMenuItem(value: false, child: Text('Tidak ada')),
                ],
                onChanged: (v) => setState(() => victims = v),
              ),
              if (victims == true)
                TextField(
                  controller: count,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Jumlah korban'),
                ),
              TextField(
                controller: condition,
                maxLength: 255,
                decoration: const InputDecoration(
                  labelText: 'Kondisi saat ini',
                ),
              ),
              TextField(
                controller: needs,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Kebutuhan (opsional)',
                  hintText: 'Satu jenis per baris',
                ),
              ),
              TextField(
                controller: notes,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan tambahan (opsional)',
                ),
              ),
              if (error != null)
                Text(error!, style: const TextStyle(color: _sosRed)),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: busy ? null : save,
                child: Text(busy ? 'Menyimpan...' : 'Simpan rincian'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
