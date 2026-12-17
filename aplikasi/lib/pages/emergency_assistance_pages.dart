part of '../main.dart';

enum _AssistanceStep {
  location,
  disaster,
  floodHeight,
  trappedOrInjured,
  affectedPeople,
  vulnerableGroups,
  needs,
  review,
}

class EmergencyAssistancePage extends StatefulWidget {
  const EmergencyAssistancePage({
    super.key,
    required this.session,
    required this.onSubmit,
    required this.onRemoveLocalReport,
    required this.onViewMap,
  });

  final AuthSession session;
  final ValueChanged<ReportData> onSubmit;
  final ValueChanged<String> onRemoveLocalReport;
  final ValueChanged<ReportData> onViewMap;

  @override
  State<EmergencyAssistancePage> createState() =>
      _EmergencyAssistancePageState();
}

class _EmergencyAssistancePageState extends State<EmergencyAssistancePage> {
  static const _disasterTypes = [
    'Gempa Bumi',
    'Banjir',
    'Letusan Gunung Api',
    'Tanah Longsor',
    'Angin Puting Beliung',
    'Kebakaran Hutan/Lahan',
    'Cuaca Ekstrem',
    'Lainnya',
  ];

  static const _needOptions = [
    'Evakuasi',
    'Medis',
    'Makanan',
    'Air bersih',
    'Obat-obatan',
  ];

  static const _vulnerableOptions = [
    'Anak-anak',
    'Bayi/Balita',
    'Lansia',
    'Disabilitas',
    'Ibu hamil',
  ];

  static const _waterChoices = <(EmergencyWaterHeight, String)>[
    (EmergencyWaterHeight.ankle, 'Mata kaki'),
    (EmergencyWaterHeight.knee, 'Lutut'),
    (EmergencyWaterHeight.waist, 'Pinggang'),
    (EmergencyWaterHeight.chest, 'Dada'),
    (EmergencyWaterHeight.unknown, 'Tidak tahu'),
  ];

  final _manualAddress = TextEditingController();
  final _needs = <String>{};
  final _vulnerableGroups = <String>{};
  final _location = ValueNotifier<String>('Mendeteksi lokasi...');

  int _stepIndex = 0;
  int _affectedPeople = 1;
  String? _disasterType;
  String? _locationError;
  LatLng? _position;
  EmergencyWaterHeight _waterHeight = EmergencyWaterHeight.unknown;
  bool? _trappedOrInjured;
  bool _affectedPeopleConfirmed = false;
  bool _locating = true;
  bool _isSubmitting = false;
  String? _submitError;
  bool _savedLocallyAfterFailure = false;
  String? _localReportId;

  List<_AssistanceStep> get _steps => [
    _AssistanceStep.location,
    _AssistanceStep.disaster,
    if (_disasterType == 'Banjir') _AssistanceStep.floodHeight,
    _AssistanceStep.trappedOrInjured,
    _AssistanceStep.affectedPeople,
    _AssistanceStep.vulnerableGroups,
    _AssistanceStep.needs,
    _AssistanceStep.review,
  ];

  _AssistanceStep get _currentStep => _steps[_stepIndex];

  EmergencyPriority get _priority => calculateEmergencyPriority(
    waterHeight: _disasterType == 'Banjir'
        ? _waterHeight
        : EmergencyWaterHeight.unknown,
    trappedOrInjured: _trappedOrInjured == true,
    needs: _needs,
    vulnerableGroupCount: _vulnerableGroups
        .where((group) => group != 'Tidak ada')
        .length,
    affectedPeople: _affectedPeople,
  );

  @override
  void initState() {
    super.initState();
    _detectLocation();
  }

  @override
  void dispose() {
    _manualAddress.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _detectLocation() async {
    setState(() {
      _locating = true;
      _locationError = null;
      _location.value = 'Mendeteksi lokasi...';
    });

    try {
      if (!await geo.Geolocator.isLocationServiceEnabled()) {
        throw StateError('Layanan lokasi mati. Aktifkan GPS lalu coba lagi.');
      }

      var permission = await geo.Geolocator.checkPermission();
      if (permission == geo.LocationPermission.denied) {
        permission = await geo.Geolocator.requestPermission();
      }
      if (permission == geo.LocationPermission.denied ||
          permission == geo.LocationPermission.deniedForever) {
        if (mounted) {
          if (kIsWeb) {
            await _message(
              context,
              'Izin lokasi diperlukan',
              'Izinkan akses lokasi di browser, lalu tekan Coba lagi.',
            );
          } else {
            await _permissionSettingsPrompt(
              context,
              title: 'Izin lokasi diperlukan',
              message: 'Izinkan akses lokasi di pengaturan perangkat agar lokasi bantuan dapat dikirim.',
            );
          }
        }
        throw StateError('Izin lokasi belum diberikan.');
      }

      final position = await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(
          accuracy: geo.LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!mounted) return;
      setState(() {
        _position = LatLng(position.latitude, position.longitude);
        _location.value = 'Lokasi ditemukan';
        _locationError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _locationError = error is StateError
            ? error.message.toString()
            : 'Lokasi tidak dapat ditemukan. Isi alamat dan coba lagi.';
        _location.value = 'Lokasi belum ditemukan';
      });
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _next() {
    if (!_canContinue) return;
    if (_currentStep == _AssistanceStep.disaster && _disasterType == null) {
      return;
    }
    if (_currentStep == _AssistanceStep.needs && _needs.isEmpty) {
      setState(() => _submitError = 'Pilih setidaknya satu kebutuhan.');
      return;
    }
    if (_stepIndex < _steps.length - 1) {
      setState(() {
        _submitError = null;
        _stepIndex++;
      });
    }
  }

  void _back() {
    if (_stepIndex > 0) {
      setState(() {
        _submitError = null;
        _stepIndex--;
      });
    } else {
      Navigator.pop(context);
    }
  }

  bool get _canContinue => switch (_currentStep) {
    _AssistanceStep.location =>
      _position != null || _manualAddress.text.trim().isNotEmpty,
    _AssistanceStep.disaster => _disasterType != null,
    _AssistanceStep.trappedOrInjured => _trappedOrInjured != null,
    _AssistanceStep.affectedPeople => _affectedPeopleConfirmed,
    _AssistanceStep.vulnerableGroups => _vulnerableGroups.isNotEmpty,
    _AssistanceStep.needs => _needs.isNotEmpty,
    _AssistanceStep.review => false,
    _ => true,
  };

  String get _stepTitle => switch (_currentStep) {
    _AssistanceStep.location => 'Di mana Anda membutuhkan bantuan?',
    _AssistanceStep.disaster => 'Apa yang terjadi?',
    _AssistanceStep.floodHeight => 'Seberapa tinggi airnya?',
    _AssistanceStep.trappedOrInjured => 'Ada orang terjebak atau terluka?',
    _AssistanceStep.affectedPeople => 'Berapa orang terdampak?',
    _AssistanceStep.vulnerableGroups => 'Siapa yang perlu perhatian khusus?',
    _AssistanceStep.needs => 'Apa yang dibutuhkan?',
    _AssistanceStep.review => 'Periksa permintaan bantuan',
  };

  String get _stepHint => switch (_currentStep) {
    _AssistanceStep.location =>
      'Kami mencoba mengambil lokasi perangkat. Anda dapat menambahkan alamat.',
    _AssistanceStep.disaster => 'Pilih jenis kejadian di sekitar Anda.',
    _AssistanceStep.floodHeight => 'Pilih ketinggian air yang paling sesuai.',
    _AssistanceStep.trappedOrInjured => 'Pilih jawaban yang paling sesuai.',
    _AssistanceStep.affectedPeople => 'Perkiraan jumlah orang juga boleh.',
    _AssistanceStep.vulnerableGroups =>
      'Pilih semua yang ada. Jika tidak ada, pilih Tidak ada.',
    _AssistanceStep.needs => 'Pilih satu atau beberapa kebutuhan.',
    _AssistanceStep.review =>
      'Prioritas adalah saran awal. Petugas menentukan penanganan akhir.',
  };

  Widget _questionBody() => switch (_currentStep) {
    _AssistanceStep.location => _locationQuestion(),
    _AssistanceStep.disaster => _disasterQuestion(),
    _AssistanceStep.floodHeight => _waterQuestion(),
    _AssistanceStep.trappedOrInjured => _trappedQuestion(),
    _AssistanceStep.affectedPeople => _affectedPeopleQuestion(),
    _AssistanceStep.vulnerableGroups => _vulnerableQuestion(),
    _AssistanceStep.needs => _needsQuestion(),
    _AssistanceStep.review => _reviewQuestion(),
  };

  Widget _locationQuestion() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _position == null ? Colors.white : const Color(0xFFE8F5EE),
          border: Border.all(
            color: _position == null ? line : const Color(0xFF78C99A),
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(
              _locating
                  ? Icons.my_location_rounded
                  : _position == null
                  ? Icons.location_off_outlined
                  : Icons.location_on_rounded,
              size: 30,
              color: _position == null ? navy : const Color(0xFF16834A),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ValueListenableBuilder<String>(
                valueListenable: _location,
                builder: (context, value, _) => Text(
                  value,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: navy,
                  ),
                ),
              ),
            ),
            if (_locating)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
          ],
        ),
      ),
      if (_position != null) ...[
        const SizedBox(height: 10),
        Text(
          '${_position!.latitude.toStringAsFixed(6)}, ${_position!.longitude.toStringAsFixed(6)}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: muted, fontSize: 15),
        ),
      ],
      if (_position == null) ...[
        if (_locationError != null) ...[
          const SizedBox(height: 14),
          Text(
            _locationError!,
            style: const TextStyle(
              color: Color(0xFF9A1C26),
              fontSize: 15,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 14),
        TextField(
          controller: _manualAddress,
          textCapitalization: TextCapitalization.words,
          minLines: 2,
          maxLines: 4,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Alamat atau patokan (opsional)',
            hintText: 'Contoh: dekat balai desa, Jalan Merdeka',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _locating ? null : _detectLocation,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Coba lagi'),
          style: OutlinedButton.styleFrom(
            foregroundColor: navy,
            minimumSize: const Size.fromHeight(52),
            textStyle: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ],
  );

  Widget _disasterQuestion() => Column(
    children: [
      for (final type in _disasterTypes)
        _choiceCard(
          label: type,
          selected: _disasterType == type,
          icon: _disasterIcon(type),
          onTap: () => setState(() {
            if (_disasterType != type) {
              _waterHeight = EmergencyWaterHeight.unknown;
            }
            _disasterType = type;
            _stepIndex = 2;
          }),
        ),
    ],
  );

  Widget _waterQuestion() => Column(
    children: [
      for (final choice in _waterChoices)
        _choiceCard(
          label: choice.$2,
          selected: _waterHeight == choice.$1,
          icon: Icons.water,
          onTap: () => setState(() => _waterHeight = choice.$1),
        ),
    ],
  );

  Widget _trappedQuestion() => Column(
    children: [
      _choiceCard(
        label: 'Ya',
        selected: _trappedOrInjured == true,
        icon: Icons.health_and_safety_rounded,
        onTap: () => setState(() => _trappedOrInjured = true),
      ),
      _choiceCard(
        label: 'Tidak',
        selected: _trappedOrInjured == false,
        icon: Icons.check_circle_outline_rounded,
        onTap: () => setState(() => _trappedOrInjured = false),
      ),
    ],
  );

  Widget _affectedPeopleQuestion() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: line),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _stepperButton(
          icon: Icons.remove_rounded,
          label: 'Kurangi jumlah',
          onPressed: _affectedPeople > 0
              ? () => setState(() {
                  _affectedPeople--;
                  _affectedPeopleConfirmed = true;
                })
              : null,
        ),
        Flexible(
          child: Column(
            children: [
              Text(
                '$_affectedPeople',
                style: const TextStyle(
                  fontSize: 54,
                  fontWeight: FontWeight.w900,
                  color: navy,
                  height: 1.1,
                ),
              ),
              const Text('orang', style: TextStyle(fontSize: 17, color: muted)),
            ],
          ),
        ),
        _stepperButton(
          icon: Icons.add_rounded,
          label: 'Tambah jumlah',
          onPressed: _affectedPeople < 999
              ? () => setState(() {
                  _affectedPeople++;
                  _affectedPeopleConfirmed = true;
                })
              : null,
        ),
      ],
    ),
  );

  Widget _vulnerableQuestion() => Column(
    children: [
      for (final group in _vulnerableOptions)
        _choiceCard(
          label: group,
          selected: _vulnerableGroups.contains(group),
          icon: _vulnerableIcon(group),
          onTap: () => setState(() {
            if (_vulnerableGroups.remove(group)) return;
            _vulnerableGroups
              ..remove('Tidak ada')
              ..add(group);
          }),
        ),
      _choiceCard(
        label: 'Tidak ada',
        selected: _vulnerableGroups.contains('Tidak ada'),
        icon: Icons.group_outlined,
        onTap: () => setState(() {
          _vulnerableGroups
            ..clear()
            ..add('Tidak ada');
        }),
      ),
    ],
  );

  Widget _needsQuestion() => Column(
    children: [
      for (final need in _needOptions)
        _choiceCard(
          label: need,
          selected: _needs.contains(need),
          icon: _needIcon(need),
          onTap: () => setState(() {
            if (!_needs.add(need)) _needs.remove(need);
            _submitError = null;
          }),
        ),
    ],
  );

  Widget _reviewQuestion() {
    final hasManualAddress = _manualAddress.text.trim().isNotEmpty;
    final locationText = _position != null
        ? '${_position!.latitude.toStringAsFixed(6)}, ${_position!.longitude.toStringAsFixed(6)}'
        : _manualAddress.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _summaryRow(
          'Lokasi',
          locationText.isEmpty ? 'Belum tersedia' : locationText,
        ),
        _summaryRow('Kejadian', _disasterType ?? 'Belum dipilih'),
        if (_disasterType == 'Banjir')
          _summaryRow('Tinggi air', _waterLabel(_waterHeight)),
        _summaryRow(
          'Terjebak atau terluka',
          _trappedOrInjured == true
              ? 'Ya'
              : _trappedOrInjured == false
              ? 'Tidak'
              : 'Belum dijawab',
        ),
        _summaryRow('Orang terdampak', '$_affectedPeople orang'),
        _summaryRow(
          'Kelompok rentan',
          _vulnerableGroups.isEmpty || _vulnerableGroups.contains('Tidak ada')
              ? 'Tidak ada'
              : _vulnerableGroups.join(', '),
        ),
        _summaryRow('Kebutuhan', _needs.join(', ')),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF0F0),
            border: Border.all(color: const Color(0xFFE3A2A6)),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              const Text(
                'Prioritas disarankan',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: muted),
              ),
              const SizedBox(height: 4),
              Text(
                _priority.level,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF9F1D27),
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'Skor ${_priority.score} - Saran awal; petugas menentukan keputusan akhir.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: navy, fontSize: 13, height: 1.4),
              ),
            ],
          ),
        ),
        if (_position == null) ...[
          const SizedBox(height: 12),
          const Text(
            'Koordinat GPS belum tersedia. Permintaan akan disimpan di perangkat sebagai Belum terkirim karena server membutuhkan titik lokasi.',
            style: TextStyle(
              color: Color(0xFF8A4A00),
              fontSize: 14,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (_savedLocallyAfterFailure) ...[
          const SizedBox(height: 12),
          const Text(
            'Salinan tersimpan di perangkat dengan status Belum terkirim. Coba kirim lagi setelah memeriksa koneksi atau jawaban.',
            style: TextStyle(
              color: Color(0xFF8A4A00),
              fontSize: 14,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (_submitError != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFFFE8E8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _submitError!,
              style: const TextStyle(
                color: Color(0xFF8E1822),
                fontSize: 14,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        if (hasManualAddress && _position != null) ...[
          const SizedBox(height: 8),
          Text(
            'Patokan: ${_manualAddress.text.trim()}',
            style: const TextStyle(color: muted, fontSize: 14),
          ),
        ],
      ],
    );
  }

  Widget _summaryRow(String title, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: muted, fontSize: 13)),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              color: navy,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _choiceCard({
    required String label,
    required bool selected,
    required IconData icon,
    required VoidCallback onTap,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: selected ? const Color(0xFFE6F1FC) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? blue : line,
              width: selected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(icon, size: 27, color: selected ? blue : navy),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: navy,
                    fontSize: 18,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                color: selected ? blue : muted,
                size: 25,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _stepperButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
  }) => IconButton.filledTonal(
    tooltip: label,
    onPressed: onPressed,
    iconSize: 30,
    style: IconButton.styleFrom(
      foregroundColor: navy,
      backgroundColor: paleBlue,
      fixedSize: const Size(60, 60),
    ),
    icon: Icon(icon),
  );

  IconData _disasterIcon(String type) => switch (type) {
    'Gempa Bumi' => Icons.vibration_rounded,
    'Banjir' => Icons.flood_rounded,
    'Letusan Gunung Api' => Icons.volcano_rounded,
    'Tanah Longsor' => Icons.landscape_rounded,
    'Angin Puting Beliung' => Icons.air_rounded,
    'Kebakaran Hutan/Lahan' => Icons.local_fire_department_rounded,
    'Cuaca Ekstrem' => Icons.thunderstorm_rounded,
    _ => Icons.warning_amber_rounded,
  };

  IconData _vulnerableIcon(String group) => switch (group) {
    'Anak-anak' => Icons.child_care_rounded,
    'Bayi/Balita' => Icons.child_friendly_rounded,
    'Lansia' => Icons.elderly_rounded,
    'Disabilitas' => Icons.accessible_forward_rounded,
    _ => Icons.pregnant_woman_rounded,
  };

  IconData _needIcon(String need) => switch (need) {
    'Evakuasi' => Icons.directions_run_rounded,
    'Medis' => Icons.medical_services_outlined,
    'Makanan' => Icons.restaurant_rounded,
    'Air bersih' => Icons.water_drop_rounded,
    _ => Icons.medication_outlined,
  };

  String _waterLabel(EmergencyWaterHeight height) => switch (height) {
    EmergencyWaterHeight.unknown => 'Tidak tahu',
    EmergencyWaterHeight.ankle => 'Mata kaki',
    EmergencyWaterHeight.knee => 'Lutut',
    EmergencyWaterHeight.waist => 'Pinggang',
    EmergencyWaterHeight.chest => 'Dada',
  };

  ReportData _createReport() {
    final point = _position;
    final address = _manualAddress.text.trim();
    final location = point == null
        ? address
        : '${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}';
    final vulnerableLabels = _vulnerableGroups
        .where((group) => group != 'Tidak ada')
        .toList();
    final needsForApi = _needs
        .where((need) => need != 'Medis')
        .map((need) => need == 'Air bersih' ? 'Air' : need)
        .toList();
    final needText = _needs.join(', ');
    final description = StringBuffer()
      ..writeln('Permintaan bantuan masyarakat.')
      ..writeln(
        'Ada orang terjebak atau terluka: ${_trappedOrInjured == true
            ? 'Ya'
            : _trappedOrInjured == false
            ? 'Tidak'
            : 'Belum dijawab'}.',
      )
      ..writeln('Jumlah orang terdampak: $_affectedPeople.')
      ..writeln(
        'Kelompok rentan: ${vulnerableLabels.isEmpty ? 'Tidak ada' : vulnerableLabels.join(', ')}.',
      )
      ..writeln('Kebutuhan yang dipilih: $needText.')
      ..writeln(
        'Kebutuhan medis: ${_needs.contains('Medis') ? 'Ya' : 'Tidak'}.',
      );
    if (_disasterType == 'Banjir') {
      description.writeln('Ketinggian air: ${_waterLabel(_waterHeight)}.');
    }
    description
      ..writeln(
        'Prioritas disarankan: ${_priority.level} (skor ${_priority.score}).',
      )
      ..write('Prioritas hanya saran; petugas mengambil keputusan akhir.');

    final localId = _localReportId ??= DateTime.now().microsecondsSinceEpoch
        .toString();
    return ReportData(
      id: localId,
      kind: _disasterType ?? '',
      location: location,
      address: address,
      victims: _affectedPeople,
      condition: '',
      conditionGood: 0,
      conditionMinorInjury: 0,
      conditionModerateInjury: 0,
      conditionSevereInjury: 0,
      conditionDeceased: 0,
      conditionUnknown: 0,
      // These answers indicate group presence, not a verified headcount.
      vulnerableChildren: 0,
      vulnerableInfants: 0,
      vulnerableElderly: 0,
      vulnerableDisabilities: 0,
      vulnerablePregnant: 0,
      needs: needsForApi,
      description: description.toString(),
      number: '',
      title: '',
      eventDate: '',
      eventTime: '',
      createdAt: DateTime.now().toIso8601String(),
      status: 'Belum terkirim',
      latitude: point?.latitude,
      longitude: point?.longitude,
    );
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    final report = _createReport();
    try {
      final serverData = await kirimLaporanKeApi(
        report,
        acceptedStatusCodes: const {200, 201},
      );
      final serverId = serverData['id']?.toString();
      if (serverId == null || serverId.isEmpty) {
        throw Exception('Server tidak mengembalikan ID laporan.');
      }

      final uploadedReport = ReportData(
        id: serverId,
        kind: report.kind,
        location: report.location,
        address: report.address,
        victims: report.victims,
        condition: report.condition,
        conditionGood: report.conditionGood,
        conditionMinorInjury: report.conditionMinorInjury,
        conditionModerateInjury: report.conditionModerateInjury,
        conditionSevereInjury: report.conditionSevereInjury,
        conditionDeceased: report.conditionDeceased,
        conditionUnknown: report.conditionUnknown,
        vulnerableChildren: report.vulnerableChildren,
        vulnerableInfants: report.vulnerableInfants,
        vulnerableElderly: report.vulnerableElderly,
        vulnerableDisabilities: report.vulnerableDisabilities,
        vulnerablePregnant: report.vulnerablePregnant,
        needs: report.needs,
        description: report.description,
        number: 'LB${serverId.padLeft(6, '0')}',
        title:
            serverData['judul']?.toString() ??
            '${report.kind} di ${report.location}',
        createdAt: serverData['created_at']?.toString() ?? report.createdAt,
        status: serverData['status']?.toString() ?? 'menunggu',
        latitude: report.latitude,
        longitude: report.longitude,
      );

      ReportData savedReport = uploadedReport;
      try {
        savedReport = await _ReportStorage.save(uploadedReport);
      } catch (_) {
        // The accepted server report remains the source of truth.
      }
      if (_savedLocallyAfterFailure && _localReportId != null) {
        try {
          await _ReportStorage.removeById(_localReportId!);
          widget.onRemoveLocalReport(_localReportId!);
        } catch (_) {
          // A cleanup failure must not turn an accepted server report into an error.
        }
      }
      widget.onSubmit(savedReport);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ReportSuccessPage(
            report: savedReport,
            onViewMap: widget.onViewMap,
          ),
        ),
      );
    } catch (error) {
      final errorText = error.toString().replaceFirst('Exception: ', '').trim();
      ReportData? localReport;
      try {
        localReport = await _ReportStorage.save(report.asUnsyncedLocal());
        widget.onSubmit(localReport);
      } catch (_) {
        // Keep the answers on screen if local storage is unavailable.
      }

      if (!mounted) return;
      final sessionExpired =
          errorText.contains('Sesi login habis') ||
          errorText.contains('Sesi login tidak ditemukan');
      if (sessionExpired) {
        await widget.session.logout();
        if (mounted) {
          Navigator.of(
            context,
            rootNavigator: true,
          ).popUntil((route) => route.isFirst);
        }
        return;
      }

      final noGps = report.latitude == null || report.longitude == null;
      final connectionMessage = error is TimeoutException
          ? 'Waktu menunggu server habis. Periksa koneksi lalu coba lagi.'
          : error is http.ClientException || error is io.IOException
          ? 'Koneksi ke server terputus. Periksa koneksi lalu coba lagi.'
          : errorText;
      setState(() {
        _isSubmitting = false;
        _savedLocallyAfterFailure = localReport != null;
        _submitError = localReport != null
            ? noGps
                  ? 'Lokasi GPS belum tersedia. Laporan tersimpan di perangkat, tetapi belum dikirim. Aktifkan lokasi dan coba lagi.'
                  : 'Laporan belum diterima server dan sudah disimpan di perangkat. $connectionMessage'
            : 'Laporan belum terkirim dan belum dapat disimpan. Periksa jawaban dan coba lagi. $connectionMessage';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: bg,
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 20, 12),
            child: Row(
              children: [
                IconButton(
                  onPressed: _isSubmitting ? null : _back,
                  tooltip: 'Kembali',
                  icon: const Icon(Icons.arrow_back_rounded, color: navy),
                ),
                const Expanded(
                  child: Text(
                    'Saya Butuh Bantuan',
                    style: TextStyle(
                      color: navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '${_stepIndex + 1}/${_steps.length}',
                  style: const TextStyle(
                    color: muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: LinearProgressIndicator(
              value: (_stepIndex + 1) / _steps.length,
              minHeight: 6,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: line,
              color: _currentStep == _AssistanceStep.review
                  ? const Color(0xFFB4232E)
                  : blue,
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _stepTitle,
                    style: const TextStyle(
                      color: navy,
                      fontSize: 25,
                      height: 1.18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _stepHint,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _questionBody(),
                  const SizedBox(height: 20),
                  if (_currentStep == _AssistanceStep.review)
                    SizedBox(
                      height: 60,
                      child: FilledButton(
                        onPressed: _isSubmitting ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFB4232E),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _isSubmitting
                            ? const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  ),
                                  SizedBox(width: 12),
                                  Text(
                                    'Mengirim...',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              )
                            : const Text(
                                'KIRIM BANTUAN',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                      ),
                    )
                  else
                    SizedBox(
                      height: 58,
                      child: FilledButton(
                        onPressed: _canContinue ? _next : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: blue,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFFB6C5D6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'LANJUT',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  if (_stepIndex > 0) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _isSubmitting ? null : _back,
                      child: const Text(
                        'Kembali ke pertanyaan sebelumnya',
                        style: TextStyle(
                          color: navy,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
