part of '../main.dart';

String _formatReportMapTime(String value) {
  try {
    final wib = DateTime.parse(value).toUtc().add(const Duration(hours: 7));
    const monthNames = [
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
    final day = wib.day.toString().padLeft(2, '0');
    final hour = wib.hour.toString().padLeft(2, '0');
    final minute = wib.minute.toString().padLeft(2, '0');
    return '$day ${monthNames[wib.month - 1]} ${wib.year}, $hour:$minute WIB';
  } on FormatException {
    return value;
  }
}

class MapHubPage extends StatelessWidget {
  const MapHubPage({
    super.key,
    required this.onReport,
    required this.onBack,
    required this.onViewMap,
    required this.onUnauthorized,
    required this.reports,
    this.focusReport,
    this.focusVersion = 0,
  });
  final VoidCallback onReport;
  final VoidCallback onBack;
  final ValueChanged<ReportData> onViewMap;
  final Future<void> Function() onUnauthorized;
  final List<ReportData> reports;
  final ReportData? focusReport;
  final int focusVersion;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: _DisasterMap(
      onBack: onBack,
      onViewMap: onViewMap,
      onUnauthorized: onUnauthorized,
      reports: reports,
      focusReport: focusReport,
      focusVersion: focusVersion,
    ),
  );
}

class _DisasterMap extends StatefulWidget {
  const _DisasterMap({
    required this.onBack,
    required this.onViewMap,
    required this.onUnauthorized,
    required this.reports,
    required this.focusReport,
    required this.focusVersion,
  });
  final VoidCallback onBack;
  final ValueChanged<ReportData> onViewMap;
  final Future<void> Function() onUnauthorized;
  final List<ReportData> reports;
  final ReportData? focusReport;
  final int focusVersion;

  @override
  State<_DisasterMap> createState() => _DisasterMapState();
}

class _DisasterMapState extends State<_DisasterMap> {
  String selectedFilter = 'Semua';
  ReportData? selectedReport;
  List<EvacuationPoint> _evacuationPoints = const [];
  bool _loadingEvacuationPoints = true;
  bool _locating = false;
  String? _evacuationError;
  LatLng? _userPosition;
  bool _focusOnUser = false;
  int _userFocusVersion = 0;

  static const _filters = [
    'Semua',
    'Banjir',
    'Gempa Bumi',
    'Kebakaran Hutan/Lahan',
    'Tanah Longsor',
    'Angin Puting Beliung',
  ];

  @override
  void initState() {
    super.initState();
    _loadEvacuationPoints();
  }

  @override
  void didUpdateWidget(covariant _DisasterMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusVersion != oldWidget.focusVersion) {
      _focusOnUser = false;
    }
  }

  Future<void> _loadEvacuationPoints() async {
    if (mounted) {
      setState(() {
        _loadingEvacuationPoints = true;
        _evacuationError = null;
      });
    }

    try {
      Uri? uri = Uri.parse('${api.apiBaseUrl}/evacuation-points');
      final pointsById = <String, EvacuationPoint>{};
      var pageCount = 0;

      while (uri != null && pageCount < 10) {
        pageCount++;
        final response = await http
            .get(uri)
            .timeout(const Duration(seconds: 15));
        if (response.statusCode == 401) {
          await widget.onUnauthorized();
          return;
        }
        if (response.statusCode != 200) {
          throw Exception(
            'Server titik evakuasi (HTTP ${response.statusCode}).',
          );
        }

        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
          throw const FormatException(
            'Format respons titik evakuasi tidak valid.',
          );
        }
        final payload = decoded['data'];
        final paginator = payload is Map<String, dynamic>
            ? payload['evacuation_points']
            : null;
        if (paginator is! Map<String, dynamic>) {
          throw const FormatException('Daftar titik evakuasi tidak tersedia.');
        }
        final rows = paginator['data'];
        if (rows is List) {
          for (final row in rows.whereType<Map<String, dynamic>>()) {
            final point = EvacuationPoint.fromApiJson(row);
            if (point == null) continue;
            final key = point.id.isEmpty
                ? '${point.name}:${point.latitude}:${point.longitude}'
                : point.id;
            pointsById[key] = point;
          }
        }

        final next = paginator['next_page_url']?.toString();
        uri = next == null || next.isEmpty ? null : uri.resolve(next);
      }

      if (!mounted) return;
      setState(() {
        _evacuationPoints = pointsById.values.toList(growable: false);
        _loadingEvacuationPoints = false;
        _evacuationError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingEvacuationPoints = false;
        _evacuationError = 'Titik evakuasi tidak dapat dimuat: $error';
      });
    }
  }

  Future<bool> _useMyLocation() async {
    if (_locating) return false;
    setState(() => _locating = true);
    try {
      final serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
      if (!mounted) return false;
      if (!serviceEnabled) {
        throw StateError('Aktifkan layanan lokasi pada perangkat.');
      }
      var permission = await geo.Geolocator.checkPermission();
      if (!mounted) return false;
      if (permission == geo.LocationPermission.denied) {
        permission = await geo.Geolocator.requestPermission();
        if (!mounted) return false;
      }
      if (permission == geo.LocationPermission.denied ||
          permission == geo.LocationPermission.deniedForever) {
        if (kIsWeb) {
          await _message(
            context,
            'Izin lokasi diperlukan',
            'Izinkan akses lokasi di browser, lalu coba lagi.',
          );
        } else {
          await _permissionSettingsPrompt(
            context,
            title: 'Izin lokasi diperlukan',
            message: 'Izinkan akses lokasi di pengaturan perangkat untuk mencari titik evakuasi terdekat.',
          );
        }
        return false;
      }

      final position = await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(
          accuracy: geo.LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!mounted) return false;
      setState(() {
        _userPosition = LatLng(position.latitude, position.longitude);
        _focusOnUser = true;
        _userFocusVersion++;
      });
      return true;
    } catch (error) {
      if (mounted) {
        final message = error is StateError
            ? error.message.toString()
            : 'Lokasi tidak dapat diperoleh. Periksa GPS lalu coba lagi.';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
      return false;
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  List<EvacuationPointDistance> get _nearestPoints {
    final position = _userPosition;
    if (position == null) return const [];
    return nearestEvacuationPoints(_evacuationPoints, position, limit: 5);
  }

  Future<void> _openNearestPoints() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .68,
        minChildSize: .42,
        maxChildSize: .92,
        builder: (context, scrollController) => StatefulBuilder(
          builder: (context, setSheetState) {
            Future<void> refresh() async {
              await _loadEvacuationPoints();
              if (context.mounted) setSheetState(() {});
            }

            final nearest = _nearestPoints;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Titik evakuasi terdekat',
                          style: TextStyle(
                            color: navy,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup daftar titik evakuasi',
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: refresh,
                    child: ListView(
                      controller: scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        if (_loadingEvacuationPoints)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (_evacuationError != null)
                          _EvacuationMessage(
                            icon: Icons.cloud_off_outlined,
                            text: _evacuationError!,
                            actionLabel: 'Coba lagi',
                            onAction: refresh,
                          )
                        else if (_userPosition == null)
                          _EvacuationMessage(
                            icon: Icons.my_location_rounded,
                            text: 'Gunakan lokasi saya untuk mengurutkan titik berdasarkan jarak.',
                            actionLabel: 'Gunakan Lokasi Saya',
                            onAction: () async {
                              await _useMyLocation();
                              if (context.mounted) setSheetState(() {});
                            },
                          )
                        else if (_evacuationPoints.isEmpty)
                          const _EvacuationMessage(
                            icon: Icons.location_off_outlined,
                            text: 'Belum ada titik evakuasi yang tersedia',
                          )
                        else if (nearest.isEmpty)
                          const _EvacuationMessage(
                            icon: Icons.location_off_outlined,
                            text: 'Belum ada titik evakuasi dengan koordinat yang valid.',
                          )
                        else
                          for (final item in nearest)
                            _EvacuationPointListTile(
                              item: item,
                              onTap: () {
                                Navigator.pop(sheetContext);
                                _showEvacuationPoint(item.point);
                              },
                            ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _showEvacuationPoint(EvacuationPoint point) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              point.name,
              style: const TextStyle(
                color: navy,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (point.address.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                point.address,
                style: const TextStyle(color: muted, fontSize: 15),
              ),
            ],
            if (point.description != null) ...[
              const SizedBox(height: 8),
              Text(
                point.description!,
                style: const TextStyle(color: navy, fontSize: 15),
              ),
            ],
            if (point.contactPerson != null) ...[
              const SizedBox(height: 8),
              Text(
                'Kontak: ${point.contactPerson}',
                style: const TextStyle(color: navy, fontSize: 15),
              ),
            ],
            if (point.capacity != null && point.currentOccupancy == null) ...[
              const SizedBox(height: 12),
              Text(
                'Kapasitas: ${point.capacity} orang',
                style: const TextStyle(
                  color: navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (point.remainingCapacity != null) ...[
              const SizedBox(height: 12),
              Text(
                'Sisa kapasitas: ${point.remainingCapacity} orang',
                style: const TextStyle(
                  color: navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              point.capacityStatus,
              style: TextStyle(
                color: point.capacityStatus == 'Masih tersedia'
                    ? const Color(0xFF176B3A)
                    : point.capacityStatus == 'Penuh'
                    ? const Color(0xFF9F1D27)
                    : navy,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: () => _openEvacuationRoute(point),
                icon: const Icon(Icons.directions_rounded),
                label: const Text('Rute di Google Maps'),
              ),
            ),
            if (point.contactPhone != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () => _callEvacuationPoint(point.contactPhone!),
                  icon: const Icon(Icons.phone_outlined),
                  label: const Text('Telepon'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openEvacuationRoute(EvacuationPoint point) async {
    final location = point.point;
    if (location == null) return;
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${location.latitude},${location.longitude}',
    });
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Rute tidak dapat dibuka.')));
    }
  }

  Future<void> _callEvacuationPoint(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Telepon tidak dapat dibuka.')),
      );
    }
  }

  Color _kindColor(String kind) => switch (kind.toLowerCase()) {
    'banjir' => const Color(0xFF1976D2),
    'longsor' => const Color(0xFF9A5B27),
    'gempa' => const Color(0xFFD92D20),
    _ => const Color(0xFF7B61A8),
  };

  bool _matchesFilter(String kind, String filter) {
    final normalized = kind.trim().toLowerCase();
    return switch (filter) {
      'Banjir' => normalized == 'banjir',
      'Gempa Bumi' => normalized == 'gempa bumi' || normalized == 'gempa',
      'Kebakaran Hutan/Lahan' => normalized.contains('kebakaran'),
      'Tanah Longsor' =>
        normalized == 'tanah longsor' || normalized == 'longsor',
      'Angin Puting Beliung' => normalized == 'angin puting beliung',
      _ => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.reports
        .where(
          (report) =>
              selectedFilter == 'Semua' ||
              _matchesFilter(report.kind, selectedFilter),
        )
        .toList();
    final evacuationMarkers = _evacuationPoints
        .where((point) => point.point != null)
        .map(
          (point) => Marker(
            point: point.point!,
            width: 52,
            height: 56,
            child: Semantics(
              button: true,
              label: 'Buka titik evakuasi ${point.name}',
              child: GestureDetector(
                onTap: () => _showEvacuationPoint(point),
                child: const ExcludeSemantics(
                  child: Icon(
                    Icons.emergency_rounded,
                    color: Color(0xFF087E78),
                    size: 38,
                    shadows: [Shadow(color: Colors.white, blurRadius: 5)],
                  ),
                ),
              ),
            ),
          ),
        )
        .toList();
    final userMarker = _userPosition == null
        ? const <Marker>[]
        : [
            Marker(
              point: _userPosition!,
              width: 52,
              height: 56,
              child: Semantics(
                label: 'Lokasi Anda',
                child: ExcludeSemantics(
                  child: Icon(
                    Icons.my_location_rounded,
                    color: Color(0xFF0866D8),
                    size: 36,
                    shadows: [Shadow(color: Colors.white, blurRadius: 5)],
                  ),
                ),
              ),
            ),
          ];
    final selected =
        filtered
            .where((report) => report.id == selectedReport?.id)
            .firstOrNull ??
        filtered
            .where((report) => report.id == widget.focusReport?.id)
            .firstOrNull ??
        filtered.firstOrNull;
    final mapMarkers = filtered
        .where((report) => report.latitude != null && report.longitude != null)
        .map(
          (report) => Marker(
            point: LatLng(report.latitude!, report.longitude!),
            width: 48,
            height: 52,
            child: GestureDetector(
              onTap: () => setState(() => selectedReport = report),
              child: Icon(
                Icons.location_on_outlined,
                color: _kindColor(report.kind),
                size: 40,
                shadows: const [Shadow(color: Colors.white, blurRadius: 5)],
              ),
            ),
          ),
        )
        .toList();

    final focusedReport = widget.focusReport;
    final reportFocusPoint =
        widget.focusVersion > 0 &&
            focusedReport?.latitude != null &&
            focusedReport?.longitude != null
        ? LatLng(focusedReport!.latitude!, focusedReport.longitude!)
        : null;
    final focusPoint = _focusOnUser ? _userPosition : reportFocusPoint;

    return Column(
      children: [
        Container(
          height: 1,
          margin: const EdgeInsets.symmetric(horizontal: 18),
          color: line,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Kembali ke Beranda',
                onPressed: widget.onBack,
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: blue,
                  size: 20,
                ),
              ),
              const Text(
                'Peta Bencana',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: navy,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            scrollDirection: Axis.horizontal,
            itemCount: _filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final filter = _filters[index];
              return _Chip(
                filter,
                selectedFilter == filter,
                () => setState(() => selectedFilter = filter),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: FilledButton.tonalIcon(
                    onPressed: _locating
                        ? null
                        : () async {
                            await _useMyLocation();
                          },
                    style: FilledButton.styleFrom(
                      foregroundColor: navy,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: _locating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const ExcludeSemantics(
                            child: Icon(Icons.my_location_rounded, size: 20),
                          ),
                    label: Text(
                      _locating ? 'Mencari...' : 'Gunakan Lokasi Saya',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _openNearestPoints,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: navy,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const ExcludeSemantics(
                      child: Icon(Icons.emergency_outlined, size: 20),
                    ),
                    label: const Text(
                      'Titik Terdekat',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_loadingEvacuationPoints)
          const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Text(
              'Memuat titik evakuasi...',
              style: TextStyle(color: muted, fontSize: 12),
            ),
          )
        else if (_evacuationError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _evacuationError!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF9F1D27),
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _loadEvacuationPoints,
                  child: const Text('Muat ulang'),
                ),
              ],
            ),
          )
        else if (_evacuationPoints.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Text(
              'Belum ada titik evakuasi yang tersedia',
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            child: Stack(
              children: [
                Positioned.fill(
                  child: MapIllustration(
                    key: ValueKey(
                      'report-map-${widget.focusVersion}-user-$_userFocusVersion',
                    ),
                    focusPoint: focusPoint,
                    markers: [
                      ...mapMarkers,
                      ...evacuationMarkers,
                      ...userMarker,
                    ],
                    showLocationButton: false,
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: selected != null
                      ? ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: MediaQuery.sizeOf(context).height * .48,
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _MapReportCard(
                                  report: selected,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ReportDetailPage(
                                        report: selected,
                                        onViewMap: () {
                                          Navigator.pop(context);
                                          widget.onViewMap(selected);
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _SafetyGuidePanel(
                                  guide: safetyGuideForKind(selected.kind),
                                ),
                              ],
                            ),
                          ),
                        )
                      : Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: line),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline, color: blue),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  widget.reports.isEmpty
                                      ? 'Belum ada laporan tersimpan untuk ditampilkan di peta.'
                                      : filtered.isEmpty
                                      ? 'Belum ada laporan untuk filter ini.'
                                      : 'Laporan ini belum memiliki koordinat lokasi.',
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MapReportCard extends StatelessWidget {
  const _MapReportCard({required this.report, required this.onTap});
  final ReportData report;
  final VoidCallback onTap;

  Widget _photo() {
    Widget placeholder() => Container(
      width: 62,
      height: 62,
      decoration: BoxDecoration(
        color: paleBlue,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.add_photo_alternate_outlined, color: blue),
    );
    if (report.photos.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(
          report.photos.first,
          width: 62,
          height: 62,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => placeholder(),
        ),
      );
    }
    if (report.photoPaths.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image(
          image: _reportImageProvider(report.photoPaths.first),
          width: 62,
          height: 62,
          fit: BoxFit.cover,
          errorBuilder: (_, error, _) =>
              _reportPhotoError(report.photoPaths.first, error, placeholder()),
        ),
      );
    }
    return placeholder();
  }

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: line),
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x16073B70),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: _photo(),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        report.kind,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF263238),
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        report.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${report.victims} korban · '
                        '${_formatReportMapTime(report.createdAt.isEmpty ? report.eventDate : report.createdAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Positioned(
        right: 10,
        top: -10,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: navy,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            _displayReportStatus(report.status),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ),
    ],
  );
}

class MapIllustration extends StatelessWidget {
  const MapIllustration({
    super.key,
    this.showLocationButton = true,
    this.focusPoint,
    this.markers = const [],
  });
  final bool showLocationButton;
  final LatLng? focusPoint;
  final List<Marker> markers;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: Stack(
      fit: StackFit.expand,
      children: [
        FlutterMap(
          options: MapOptions(
            initialCenter: focusPoint ?? const LatLng(-2.5, 118),
            initialZoom: focusPoint == null ? 4.8 : 9,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.lapor_bencana_app',
            ),
            MarkerLayer(markers: markers),
            const RichAttributionWidget(
              attributions: [
                TextSourceAttribution('© OpenStreetMap contributors'),
              ],
            ),
          ],
        ),
        IgnorePointer(child: CustomPaint(painter: _MapGridPainter())),
        if (showLocationButton)
          Positioned(
            left: 10,
            bottom: 22,
            child: FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: navy,
                elevation: 2,
              ),
              onPressed: () => _message(
                context,
                'Lokasi',
                'Akses lokasi GPS belum diaktifkan.',
              ),
              icon: const Icon(Icons.my_location_rounded, size: 18),
              label: const Text('Gunakan Lokasi Saya'),
            ),
          ),
      ],
    ),
  );
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: .34)
      ..strokeWidth = 1;
    const spacing = 52.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MapGridPainter oldDelegate) => false;
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, this.selected, this.onTap);
  final String text;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: 'Filter $text',
    child: Material(
      color: selected ? blue : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: selected ? blue : line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            child: Center(
              child: Text(
                text,
                style: TextStyle(
                  color: selected ? Colors.white : muted,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _EvacuationPointListTile extends StatelessWidget {
  const _EvacuationPointListTile({required this.item, required this.onTap});

  final EvacuationPointDistance item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final distance = formatEvacuationDistance(item.distanceMeters);
    final status = item.point.capacityStatus;
    final spokenLabel =
        '${item.point.name}, $distance, ${status.toLowerCase()}.';
    final remaining = item.point.remainingCapacity;

    return Semantics(
      button: true,
      label: spokenLabel,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(15),
              child: Container(
                constraints: const BoxConstraints(minHeight: 72),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: line),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  children: [
                    const ExcludeSemantics(
                      child: Icon(
                        Icons.emergency_rounded,
                        size: 27,
                        color: Color(0xFF087E78),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            item.point.name,
                            style: const TextStyle(
                              color: navy,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(distance, style: const TextStyle(color: muted)),
                          if (remaining != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              'Sisa kapasitas: $remaining orang',
                              style: const TextStyle(color: navy, fontSize: 13),
                            ),
                          ],
                          const SizedBox(height: 3),
                          Text(
                            status,
                            style: TextStyle(
                              color: status == 'Masih tersedia'
                                  ? const Color(0xFF176B3A)
                                  : status == 'Penuh'
                                  ? const Color(0xFF9F1D27)
                                  : muted,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const ExcludeSemantics(
                      child: Icon(Icons.chevron_right_rounded, color: muted),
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

class _EvacuationMessage extends StatelessWidget {
  const _EvacuationMessage({
    required this.icon,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final String? actionLabel;
  final Future<void> Function()? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 8),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: Icon(icon, size: 36, color: muted)),
        const SizedBox(height: 12),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: navy, fontSize: 16, height: 1.4),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: OutlinedButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ),
        ],
      ],
    ),
  );
}

class _SafetyGuidePanel extends StatelessWidget {
  const _SafetyGuidePanel({required this.guide});

  final SafetyGuide? guide;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF8E8),
      border: Border.all(color: const Color(0xFFE7D5A8)),
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [
        BoxShadow(
          color: Color(0x18073B70),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lakukan ini sekarang',
          style: TextStyle(
            color: navy,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 7),
        if (guide == null)
          const Text(
            'Panduan belum tersedia',
            style: TextStyle(color: muted, fontSize: 14),
          )
        else ...[
          Text(
            guide!.title,
            style: const TextStyle(
              color: navy,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          for (var index = 0; index < guide!.steps.length; index++)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${index + 1}. ${guide!.steps[index]}',
                style: const TextStyle(color: navy, fontSize: 13, height: 1.35),
              ),
            ),
        ],
      ],
    ),
  );
}
