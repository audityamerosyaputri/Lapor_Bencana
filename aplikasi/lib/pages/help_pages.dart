part of '../main.dart';

Future<void> _callEmergencyNumber(BuildContext context, String number) async {
  final dialable = number.replaceAll(RegExp(r'[^0-9+]'), '');
  if (dialable.isEmpty) return;
  try {
    final launched = await launchUrl(
      Uri(scheme: 'tel', path: dialable),
      mode: LaunchMode.externalApplication,
    );
    if (launched || !context.mounted) return;
  } catch (_) {
    if (!context.mounted) return;
  }
  if (context.mounted) {
    _message(
      context,
      'Telepon $number',
      'Aplikasi telepon tidak tersedia pada perangkat ini.',
    );
  }
}

class _Facility {
  const _Facility({
    required this.name,
    required this.category,
    required this.point,
    this.address = '',
    this.phone = '',
  });
  final String name, category, address, phone;
  final LatLng point;

  static _Facility? fromOverpass(Map<String, dynamic> element) {
    final rawTags = element['tags'];
    if (rawTags is! Map<String, dynamic>) return null;
    final tags = rawTags;
    final amenity = (tags['amenity'] as String? ?? '').toLowerCase();
    final social = (tags['social_facility'] as String? ?? '').toLowerCase();
    final emergency = (tags['emergency'] as String? ?? '').toLowerCase();
    final office = (tags['office'] as String? ?? '').toLowerCase();
    final name = (tags['name'] as String? ?? '').trim();
    final category = switch (amenity) {
      'shelter' => 'Posko',
      'hospital' || 'clinic' || 'doctors' => 'Rumah Sakit',
      'police' => 'Polisi',
      'fire_station' => 'Damkar',
      _ when social == 'shelter' => 'Posko',
      _
          when emergency == 'disaster_response' ||
              (office == 'government' &&
                  RegExp(
                    r'bpbd|penanggulangan bencana',
                    caseSensitive: false,
                  ).hasMatch(name)) =>
        'BPBD',
      _ => '',
    };
    if (category.isEmpty) return null;
    final center = element['center'] as Map<String, dynamic>?;
    final latitude = (element['lat'] as num?) ?? (center?['lat'] as num?);
    final longitude = (element['lon'] as num?) ?? (center?['lon'] as num?);
    if (latitude == null || longitude == null) return null;
    final street = (tags['addr:street'] as String? ?? '').trim();
    final number = (tags['addr:housenumber'] as String? ?? '').trim();
    final city =
        (tags['addr:suburb'] as String? ?? tags['addr:city'] as String? ?? '')
            .trim();
    final address =
        (tags['addr:full'] as String? ??
                [
                  street,
                  number,
                  city,
                ].where((part) => part.isNotEmpty).join(', '))
            .trim();
    return _Facility(
      name: name.isEmpty ? category : name,
      category: category,
      point: LatLng(latitude.toDouble(), longitude.toDouble()),
      address: address,
      phone:
          (tags['contact:phone'] as String? ?? tags['phone'] as String? ?? '')
              .trim(),
    );
  }
}

const _geospatialApiBase = api.apiBaseUrl;
const _geoExtra = String.fromEnvironment('GEO_EXTRA_URL');

class _MapFeature {
  const _MapFeature({
    required this.name,
    required this.category,
    required this.point,
    this.address = '',
    this.description = '',
    this.source = '',
    this.sourceType = '',
    this.lines = const [],
  });
  final String name, category, address, description, source, sourceType;
  final LatLng point;
  final List<List<LatLng>> lines;

  static String _text(Map<String, dynamic> row, String key) =>
      (row[key] ?? '').toString().trim();

  static double? _number(Map<String, dynamic> row, String key) {
    final value = row[key];
    return value is num ? value.toDouble() : double.tryParse('$value');
  }

  static _MapFeature? fromApi(Map<String, dynamic> row, String category) {
    final isEvent = category == 'Kejadian Bencana';
    final isRoute = category == 'Jalur Evakuasi';
    final latitude = _number(row, 'latitude');
    final longitude = _number(row, 'longitude');
    final lines = isRoute ? _readLines(row['geojson']) : <List<LatLng>>[];
    if ((!isRoute && (latitude == null || longitude == null)) ||
        (isRoute && lines.isEmpty)) {
      return null;
    }
    final label = isEvent
        ? _text(row, 'jenis_bencana')
        : isRoute
        ? 'Jalur Evakuasi'
        : _text(row, 'jenis_lokasi');
    return _MapFeature(
      name: _text(
        row,
        isEvent
            ? 'judul'
            : isRoute
            ? 'nama'
            : 'nama_lokasi',
      ),
      category: category,
      point: latitude != null && longitude != null
          ? LatLng(latitude, longitude)
          : lines.first.first,
      address: _text(row, isEvent ? 'lokasi' : 'alamat'),
      description: _text(row, 'deskripsi'),
      source: _text(row, 'sumber_data'),
      sourceType: _text(row, 'jenis_sumber'),
      lines: lines,
    )._withFallbackName(label);
  }

  _MapFeature _withFallbackName(String fallback) => _MapFeature(
    name: name.isEmpty ? (fallback.isEmpty ? category : fallback) : name,
    category: category,
    point: point,
    address: address,
    description: description,
    source: source,
    sourceType: sourceType,
    lines: lines,
  );

  static List<List<LatLng>> _readLines(dynamic raw) {
    try {
      dynamic geometry = raw;
      if (geometry is String) geometry = jsonDecode(geometry);
      if (geometry is! Map<String, dynamic>) return [];
      if (geometry['type'] == 'Feature') geometry = geometry['geometry'];
      if (geometry is! Map<String, dynamic>) return [];
      final coordinates = geometry['coordinates'];
      List<List<LatLng>> parseLine(dynamic list) {
        if (list is! List) return [];
        final points = <LatLng>[];
        for (final pair in list) {
          if (pair is! List ||
              pair.length < 2 ||
              pair[0] is! num ||
              pair[1] is! num) {
            continue;
          }
          final lon = (pair[0] as num).toDouble();
          final lat = (pair[1] as num).toDouble();
          if (lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180) {
            points.add(LatLng(lat, lon));
          }
        }
        return points.length >= 2 ? [points] : [];
      }

      if (geometry['type'] == 'LineString') return parseLine(coordinates);
      if (geometry['type'] == 'MultiLineString' && coordinates is List) {
        return coordinates.expand(parseLine).toList();
      }
    } catch (_) {
      return [];
    }
    return [];
  }
}

// ==========================================
// BANTUAN — POSKO
// ==========================================

class BantuanPoskoPage extends StatefulWidget {
  const BantuanPoskoPage({super.key, this.onReport});
  final VoidCallback? onReport;

  @override
  State<BantuanPoskoPage> createState() => _BantuanPoskoPageState();
}

class _BantuanPoskoPageState extends State<BantuanPoskoPage> {
  String selected = 'Semua';
  List<_Facility> facilities = [];
  List<_MapFeature> apiFeatures = [];
  bool loadingFacilities = true;
  String? facilityError;
  String? apiError;
  LatLng facilityCenter = const LatLng(-0.9492, 100.3543);

  final filters = const [
    'Semua',
    'Posko',
    'Titik Evakuasi',
    if (_geoExtra != '') 'Jalur Evakuasi',
    'Kejadian Bencana',
    'Rumah Sakit',
    'BPBD',
    'Damkar',
    'Polisi',
  ];

  @override
  void initState() {
    super.initState();
    _loadFacilities();
    _loadGeospatialData();
  }

  int _loadVersion = 0;

  Future<void> _loadGeospatialData() async {
    final version = ++_loadVersion;
    const categories = {
      'public-reports': 'Kejadian Bencana',
      'evacuation-points': 'Titik Evakuasi',
      if (_geoExtra != '') 'posko': 'Posko',
      if (_geoExtra != '') 'jalur-evakuasi': 'Jalur Evakuasi',
    };
    final results = <String, List<_MapFeature>>{};
    final failed = <String>[];
    await Future.wait(
      categories.entries.map((entry) async {
        final key = entry.key;
        final base = key == 'posko' || key == 'jalur-evakuasi'
            ? _geoExtra
            : _geospatialApiBase;
        final rows = <_MapFeature>[];
        try {
          for (var page = 1; ; page++) {
            if (!mounted || version != _loadVersion) return;
            if (page > 100) throw const FormatException('Batas halaman');
            final uri = Uri.parse('$base/$key')
                .replace(queryParameters: {'page': '$page', 'per_page': '100'});
            final response = await http
                .get(uri, headers: const {'Accept': 'application/json'})
                .timeout(const Duration(seconds: 15));
            if (response.statusCode != 200) throw const FormatException();
            final payload = jsonDecode(utf8.decode(response.bodyBytes));
            final parsed = readMapPage(key, payload);
            for (final row in parsed.rows) {
              final feature = _MapFeature.fromApi(row, entry.value);
              if (feature != null) rows.add(feature);
            }
            if (page >= parsed.last) break;
          }
        } catch (_) {
          failed.add(entry.value);
        }
        if (!mounted || version != _loadVersion) return;
        results[key] = rows;
        setState(() {
          apiFeatures = results.values.expand((list) => list).toList();
          apiError = failed.isEmpty
              ? null
              : 'Data tidak lengkap: ${failed.join(", ")}.';
        });
      }),
    );
  }

  Future<void> _loadFacilities({LatLng? center}) async {
    const radius = 20000;
    final searchCenter = center ?? facilityCenter;
    facilityCenter = searchCenter;
    if (mounted) {
      setState(() {
        loadingFacilities = true;
        facilityError = null;
      });
    }
    final latitude = searchCenter.latitude;
    final longitude = searchCenter.longitude;
    final query =
        '''
[out:json][timeout:20];
(
  node["amenity"~"^(shelter|hospital|clinic|doctors|police|fire_station)\$"](around:$radius,$latitude,$longitude);
  way["amenity"~"^(shelter|hospital|clinic|doctors|police|fire_station)\$"](around:$radius,$latitude,$longitude);
  relation["amenity"~"^(shelter|hospital|clinic|doctors|police|fire_station)\$"](around:$radius,$latitude,$longitude);
  node["social_facility"="shelter"](around:$radius,$latitude,$longitude);
  way["social_facility"="shelter"](around:$radius,$latitude,$longitude);
  relation["social_facility"="shelter"](around:$radius,$latitude,$longitude);
  node["emergency"="disaster_response"](around:$radius,$latitude,$longitude);
  way["emergency"="disaster_response"](around:$radius,$latitude,$longitude);
  relation["emergency"="disaster_response"](around:$radius,$latitude,$longitude);
  node["office"="government"]["name"~"BPBD|Penanggulangan Bencana",i](around:$radius,$latitude,$longitude);
  way["office"="government"]["name"~"BPBD|Penanggulangan Bencana",i](around:$radius,$latitude,$longitude);
  relation["office"="government"]["name"~"BPBD|Penanggulangan Bencana",i](around:$radius,$latitude,$longitude);
);
out center tags;
''';
    try {
      final response = await http
          .post(
            Uri.https('overpass-api.de', '/api/interpreter'),
            headers: const {'User-Agent': 'LaporBencanaApp/1.0'},
            body: {'data': query},
          )
          .timeout(const Duration(seconds: 25));
      if (response.statusCode != 200) {
        throw io.HttpException('OpenStreetMap ${response.statusCode}');
      }
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final elements = payload['elements'] as List<dynamic>? ?? const [];
      final found = <String, _Facility>{};
      for (final item in elements.whereType<Map<String, dynamic>>()) {
        final facility = _Facility.fromOverpass(item);
        if (facility == null) continue;
        final key =
            '${facility.point.latitude.toStringAsFixed(6)}:${facility.point.longitude.toStringAsFixed(6)}:${facility.category}';
        found.putIfAbsent(key, () => facility);
      }
      if (!mounted) return;
      setState(() {
        facilities = found.values.toList();
        loadingFacilities = false;
        facilityError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loadingFacilities = false;
        facilityError = 'Data fasilitas OpenStreetMap tidak dapat dimuat.';
      });
    }
  }

  List<_Facility> get visibleFacilities => selected == 'Semua'
      ? facilities
      : facilities.where((facility) => facility.category == selected).toList();

  List<_MapFeature> get visibleApiFeatures => selected == 'Semua'
      ? apiFeatures
      : apiFeatures.where((feature) => feature.category == selected).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        leadingWidth: 60,
        titleSpacing: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: IconButton(
            tooltip: 'Kembali',
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 19,
              color: navy,
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: const Text(
          'Lapor Bencana',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: navy,
            fontFamily: 'Roboto',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          const Text(
            'Bantuan — Posko',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: navy,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Temukan posko, rumah sakit, dan petugas terdekat.',
            style: TextStyle(color: muted, fontSize: 12),
          ),
          const SizedBox(height: 20),
          const Text(
            'Peta fasilitas terdekat',
            style: TextStyle(fontWeight: FontWeight.w800, color: navy),
          ),
          const SizedBox(height: 10),
          _FacilityMap(
            facilities: visibleFacilities,
            features: visibleApiFeatures,
            loading: loadingFacilities,
            onCurrentLocation: (point) => _loadFacilities(center: point),
          ),
          if (facilityError != null || apiError != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    [facilityError, apiError].whereType<String>().join(' '),
                    style: const TextStyle(fontSize: 11, color: muted),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    _loadFacilities();
                    _loadGeospatialData();
                  },
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          const Text(
            'Filter Fasilitas',
            style: TextStyle(fontWeight: FontWeight.w800, color: navy),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filters.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 9,
              crossAxisSpacing: 8,
              mainAxisExtent: 76,
            ),
            itemBuilder: (context, i) {
              final active = selected == filters[i];

              final icons = {
                'Semua': Icons.grid_view,
                'Posko': Icons.home_work_outlined,
                'Titik Evakuasi': Icons.flag_outlined,
                'Jalur Evakuasi': Icons.alt_route_outlined,
                'Kejadian Bencana': Icons.warning_amber_rounded,
                'Rumah Sakit': Icons.local_hospital_outlined,
                'BPBD': Icons.account_balance_outlined,
                'Damkar': Icons.local_fire_department_outlined,
                'Polisi': Icons.shield_outlined,
              };

              return InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: () {
                  setState(() {
                    selected = filters[i];
                  });
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: active ? paleBlue : Colors.white,
                    border: Border.all(
                      color: active ? blue : line,
                      width: active ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        icons[filters[i]]!,
                        color:
                            filters[i] == 'Kejadian Bencana' ||
                                filters[i] == 'Damkar'
                            ? const Color(0xFFD92D20)
                            : blue,
                        size: 22,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        filters[i],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: navy,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Kontak Darurat',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: navy,
                    fontSize: 15,
                  ),
                ),
              ),
              SizedBox(width: 8),
              Text(
                'Aktif 24 jam',
                style: TextStyle(color: muted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const _EmergencySummary(),
          const SizedBox(height: 15),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        _FacilityListPage(facilities: visibleFacilities),
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: navy,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              child: const Text(
                'Lihat Fasilitas Terdekat',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        BantuanKontakDaruratPage(onReport: widget.onReport),
                  ),
                );
              },
              child: const Text('Kontak Darurat Lengkap'),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// PETA FASILITAS
// ==========================================

class _FacilityMap extends StatefulWidget {
  const _FacilityMap({
    required this.facilities,
    required this.features,
    required this.loading,
    required this.onCurrentLocation,
  });
  final List<_Facility> facilities;
  final List<_MapFeature> features;
  final bool loading;
  final ValueChanged<LatLng> onCurrentLocation;
  @override
  State<_FacilityMap> createState() => _FacilityMapState();
}

class _FacilityMapState extends State<_FacilityMap> {
  final MapController controller = MapController();
  bool locating = false;
  LatLng? userPoint;

  @override
  void didUpdateWidget(covariant _FacilityMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.features != widget.features && widget.features.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final points = widget.features.map((feature) => feature.point).toList();
        if (points.length == 1) {
          controller.move(points.single, 12);
        } else {
          controller.fitCamera(
            CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(points),
              padding: const EdgeInsets.all(36),
            ),
          );
        }
      });
    }
  }

  Future<void> _useMyLocation() async {
    if (locating) return;
    setState(() => locating = true);
    try {
      if (!await geo.Geolocator.isLocationServiceEnabled()) {
        throw StateError('Aktifkan layanan lokasi pada perangkat.');
      }
      var permission = await geo.Geolocator.checkPermission();
      if (permission == geo.LocationPermission.denied) {
        permission = await geo.Geolocator.requestPermission();
      }
      if (permission == geo.LocationPermission.denied ||
          permission == geo.LocationPermission.deniedForever) {
        if (kIsWeb) {
          throw StateError('Izin lokasi belum diberikan.');
        }
        if (mounted) {
          await _permissionSettingsPrompt(
            context,
            title: 'Izin lokasi diperlukan',
            message: 'Izinkan akses lokasi di pengaturan perangkat untuk menampilkan posisi Anda.',
          );
        }
        return;
      }
      final position = await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(
          accuracy: geo.LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!mounted) return;
      final point = LatLng(position.latitude, position.longitude);
      setState(() => userPoint = point);
      controller.move(point, 15);
      widget.onCurrentLocation(point);
    } catch (error) {
      if (mounted) {
        final message = error is StateError
            ? error.message
            : 'Lokasi tidak dapat diperoleh.';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message.toString())));
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  void _showFacility(_Facility facility) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                facility.name,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                facility.category,
                style: const TextStyle(
                  color: blue,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (facility.address.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(facility.address, style: const TextStyle(color: muted)),
              ],
              if (facility.phone.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  facility.phone,
                  style: const TextStyle(
                    color: navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showFeature(_MapFeature feature) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                feature.name,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                feature.category,
                style: const TextStyle(
                  color: blue,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (feature.address.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(feature.address, style: const TextStyle(color: muted)),
              ],
              if (feature.description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(feature.description, style: const TextStyle(color: navy)),
              ],
              if (feature.source.isNotEmpty ||
                  feature.sourceType.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Sumber${feature.sourceType.isEmpty ? '' : ' (${feature.sourceType})'}: ${feature.source}',
                  style: const TextStyle(color: muted, fontSize: 11),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                '${feature.point.latitude.toStringAsFixed(6)}, ${feature.point.longitude.toStringAsFixed(6)}',
                style: const TextStyle(color: muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Marker> get _markers => [
    ...widget.facilities.map(
      (facility) => Marker(
        point: facility.point,
        width: 42,
        height: 48,
        child: GestureDetector(
          onTap: () => _showFacility(facility),
          child: Icon(
            _facilityIcon(facility.category),
            color: _facilityColor(facility.category),
            size: 38,
          ),
        ),
      ),
    ),
    ...widget.features.map(
      (feature) => Marker(
        point: feature.point,
        width: 42,
        height: 48,
        child: GestureDetector(
          onTap: () => _showFeature(feature),
          child: Icon(
            feature.category == 'Kejadian Bencana'
                ? Icons.warning_amber_rounded
                : feature.category == 'Titik Evakuasi'
                ? Icons.flag_outlined
                : feature.category == 'Jalur Evakuasi'
                ? Icons.alt_route_outlined
                : Icons.home_work_outlined,
            color: feature.category == 'Kejadian Bencana'
                ? const Color(0xFFD92D20)
                : feature.category == 'Titik Evakuasi'
                ? const Color(0xFF16845B)
                : feature.category == 'Jalur Evakuasi'
                ? const Color(0xFF16845B)
                : navy,
            size: 38,
          ),
        ),
      ),
    ),
    if (userPoint != null)
      Marker(
        point: userPoint!,
        width: 28,
        height: 28,
        child: Container(
          decoration: BoxDecoration(
            color: blue.withValues(alpha: .18),
            shape: BoxShape.circle,
            border: Border.all(color: blue, width: 2),
          ),
          child: const Center(
            child: CircleAvatar(radius: 5, backgroundColor: blue),
          ),
        ),
      ),
  ];

  @override
  Widget build(BuildContext context) => Container(
    height: 220,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
    ),
    child: Stack(
      children: [
        FlutterMap(
          mapController: controller,
          options: const MapOptions(
            initialCenter: LatLng(-0.9492, 100.3543),
            initialZoom: 12,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.lapor_bencana_app',
            ),
            PolylineLayer(
              polylines: [
                for (final feature in widget.features.where(
                  (item) => item.category == 'Jalur Evakuasi',
                ))
                  for (final line in feature.lines)
                    Polyline(
                      points: line,
                      color: const Color(0xFF16845B),
                      strokeWidth: 4,
                    ),
              ],
            ),
            MarkerLayer(markers: _markers),
            const RichAttributionWidget(
              attributions: [
                TextSourceAttribution('© OpenStreetMap contributors'),
              ],
            ),
          ],
        ),
        Positioned(
          left: 10,
          top: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .94),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              widget.loading
                  ? 'Memuat fasilitas…'
                  : '${widget.facilities.length} fasilitas',
              style: const TextStyle(
                color: navy,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        Positioned(
          left: 10,
          bottom: 18,
          child: FilledButton.tonalIcon(
            onPressed: locating ? null : _useMyLocation,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: navy,
              elevation: 2,
            ),
            icon: locating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_rounded, size: 18),
            label: const Text('Gunakan Lokasi Saya'),
          ),
        ),
      ],
    ),
  );
}

IconData _facilityIcon(String category) => switch (category) {
  'Posko' => Icons.home_work_outlined,
  'Rumah Sakit' => Icons.local_hospital_outlined,
  'BPBD' => Icons.account_balance_outlined,
  'Damkar' => Icons.local_fire_department_outlined,
  'Polisi' => Icons.shield_outlined,
  _ => Icons.location_on_outlined,
};

Color _facilityColor(String category) =>
    category == 'Damkar' ? const Color(0xFFD92D20) : blue;

class _FacilityListPage extends StatelessWidget {
  const _FacilityListPage({required this.facilities});
  final List<_Facility> facilities;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Fasilitas Terdekat')),
    body: facilities.isEmpty
        ? const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Belum ada fasilitas yang cocok pada data OpenStreetMap di sekitar Padang.',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, height: 1.4),
              ),
            ),
          )
        : ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: facilities.length,
            separatorBuilder: (_, _) => const SizedBox(height: 9),
            itemBuilder: (context, index) {
              final facility = facilities[index];
              return Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: line),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: paleBlue,
                      child: Icon(
                        _facilityIcon(facility.category),
                        color: _facilityColor(facility.category),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            facility.name,
                            style: const TextStyle(
                              color: navy,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            facility.category,
                            style: const TextStyle(
                              color: blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (facility.address.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              facility.address,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                          if (facility.phone.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              facility.phone,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
  );
}

class _EmergencySummary extends StatelessWidget {
  const _EmergencySummary();

  static const contacts = <(String, String, IconData)>[
    ('Darurat Nasional', '112', Icons.emergency_outlined),
    ('Basarnas (SAR)', '115', Icons.radar_rounded),
    ('Ambulans', '119', Icons.medical_services_outlined),
    ('BNPB', '117', Icons.account_balance_outlined),
  ];

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: line),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      children: [
        Row(
          children: [
            const Icon(Icons.location_on_outlined, size: 17, color: muted),
            const SizedBox(width: 5),
            const Expanded(
              child: Text(
                'Padang, Sumatera Barat',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: navy,
                  fontSize: 12,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: paleBlue,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Text(
                '4 kontak',
                style: TextStyle(
                  color: navy,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        for (final contact in contacts)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Row(
              children: [
                Icon(
                  contact.$3,
                  size: 17,
                  color: contact.$2 == '112' ? const Color(0xFFB4232E) : navy,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    contact.$1,
                    style: const TextStyle(
                      color: navy,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                SizedBox(
                  width: 122,
                  height: 36,
                  child: FilledButton.icon(
                    onPressed: () => _callEmergencyNumber(context, contact.$2),
                    style: FilledButton.styleFrom(
                      backgroundColor: contact.$2 == '112'
                          ? const Color(0xFFB4232E)
                          : navy,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(Icons.call_outlined, size: 16),
                    label: Text(
                      contact.$2,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class BantuanKontakDaruratPage extends StatelessWidget {
  const BantuanKontakDaruratPage({super.key, this.onReport});
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Lapor Bencana'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          const Text(
            'Bantuan – Kontak Darurat',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: navy,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Hubungi petugas di Padang saat situasi mendesak.',
            style: TextStyle(color: muted, fontSize: 12),
          ),
          const SizedBox(height: 17),
          const _MainEmergencyCard(),
          const SizedBox(height: 22),
          const Text(
            'Kontak darurat lainnya',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: navy,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 360 ? 2 : 1;
              final contacts = <Widget>[
                const _EmergencyContact(
                  icon: Icons.local_fire_department_outlined,
                  name: 'Damkar Kota Padang',
                  description: 'Pemadam kebakaran dan penyelamatan',
                  number: '0811 6606 113',
                ),
                const _EmergencyContact(
                  icon: Icons.account_balance_outlined,
                  name: 'BPBD Sumatera Barat',
                  description: 'Penanggulangan bencana provinsi',
                  number: '(0751) 890721',
                ),
                const _EmergencyContact(
                  icon: Icons.support_agent_outlined,
                  name: 'Basarnas',
                  description: 'Pencarian dan pertolongan',
                  number: '115',
                ),
                const _EmergencyContact(
                  icon: Icons.account_balance_outlined,
                  name: 'BNPB',
                  description: 'Kontak bantuan nasional',
                  number: '117',
                ),
                const _EmergencyContact(
                  icon: Icons.medical_services_outlined,
                  name: 'Ambulans',
                  description: 'Layanan gawat darurat',
                  number: '119',
                ),
                _EmergencyContact(
                  icon: Icons.location_on_outlined,
                  name: 'Posko Terdekat',
                  description: 'Posko dan rumah sakit di sekitar Anda',
                  isPosko: true,
                  onPoskoTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BantuanPoskoPage(onReport: onReport),
                    ),
                  ),
                ),
              ];
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: contacts.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 184,
                ),
                itemBuilder: (_, index) => contacts[index],
              );
            },
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: navy,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sudah dalam kondisi aman?',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Laporkan kondisi korban agar bantuan cepat sampai.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: 150,
                  height: 40,
                  child: FilledButton(
                    onPressed: () {
                      if (onReport != null) {
                        onReport!.call();
                      } else {
                        _message(
                          context,
                          'Buat Laporan',
                          'Silakan buka halaman Beranda untuk membuat laporan.',
                        );
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: navy,
                      padding: EdgeInsets.zero,
                    ),
                    child: const Text(
                      'Buat Laporan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// KARTU KONTAK DARURAT UTAMA
// ==========================================

class _MainEmergencyCard extends StatelessWidget {
  const _MainEmergencyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: paleBlue,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Nomor utama',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Padang Sigap 112',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: navy,
            ),
          ),
          const Text(
            'Layanan darurat terpadu Kota Padang.',
            style: TextStyle(color: muted, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => _callEmergencyNumber(context, '112'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB4232E),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.call_outlined, size: 18),
              label: const Text('Telepon 112'),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// KARTU KONTAK DARURAT LAINNYA
// ==========================================

class _EmergencyContact extends StatelessWidget {
  const _EmergencyContact({
    required this.icon,
    required this.name,
    required this.description,
    this.number = '',
    this.isPosko = false,
    this.onPoskoTap,
  });

  final IconData icon;
  final String name;
  final String description;
  final String number;
  final bool isPosko;
  final VoidCallback? onPoskoTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: paleBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: blue, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: muted, fontSize: 12, height: 1.3),
          ),
          const Spacer(),
          const SizedBox(height: 8),
          if (isPosko)
            SizedBox(
              width: double.infinity,
              height: 38,
              child: OutlinedButton.icon(
                onPressed: onPoskoTap,
                style: OutlinedButton.styleFrom(
                  foregroundColor: navy,
                  side: const BorderSide(color: line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.near_me_outlined, size: 17),
                label: const Text('Posko Terdekat'),
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  number,
                  style: const TextStyle(
                    color: blue,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 7),
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: FilledButton.icon(
                    onPressed: () => _callEmergencyNumber(context, number),
                    style: FilledButton.styleFrom(
                      backgroundColor: navy,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.call_outlined, size: 17),
                    label: const Text('Telepon'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// ==========================================
// HALAMAN PROFIL
// ==========================================

class _SyncedProfile extends StatefulWidget {
  const _SyncedProfile({
    required this.session,
    required this.child,
    required this.active,
  });
  final AuthSession session;
  final Widget child;
  final bool active;
  @override
  State<_SyncedProfile> createState() => _SyncedProfileState();
}

class _SyncedProfileState extends State<_SyncedProfile> {
  bool loading = false;
  String? error;
  @override
  void initState() {
    super.initState();
    if (widget.active) refresh();
  }

  @override
  void didUpdateWidget(covariant _SyncedProfile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) refresh();
  }

  Future<void> refresh() async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await widget.session.refreshProfile();
    } catch (e) {
      if (mounted)
        setState(
          () => error = e is AuthException
              ? e.message
              : 'Gagal memuat profil terbaru.',
        );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: IgnorePointer(ignoring: loading, child: widget.child),
      ),
      if (loading) const SafeArea(child: LinearProgressIndicator()),
      if (error != null)
        Positioned(
          left: 12,
          right: 12,
          bottom: 8,
          child: Material(
            color: const Color(0xfffff1da),
            borderRadius: BorderRadius.circular(16),
            child: ListTile(
              title: Text(error!),
              trailing: TextButton(
                onPressed: refresh,
                child: const Text('Coba lagi'),
              ),
            ),
          ),
        ),
    ],
  );
}

Future<void> _editLbAccount(
  BuildContext context,
  AuthSession? session, {
  bool password = false,
}) async {
  if (session == null) return;
  final message = await Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (_) => _AccountForm(session: session, password: password),
    ),
  );
  if (message != null && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _AccountForm extends StatefulWidget {
  const _AccountForm({required this.session, required this.password});
  final AuthSession session;
  final bool password;
  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  final keyForm = GlobalKey<FormState>();
  final fields = {
    for (final k in [
      'name',
      'email',
      'phone',
      'date_of_birth',
      'address',
      'current',
      'new',
      'repeat',
    ])
      k: TextEditingController(),
  };
  final visible = <String>{};
  bool busy = false, ready = false;
  String? problem;
  @override
  void initState() {
    super.initState();
    if (widget.password) {
      ready = true;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) run(false);
      });
    }
  }

  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> run(bool save) async {
    if (busy || (save && !(keyForm.currentState?.validate() ?? false))) return;
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final session = widget.session;
    setState(() {
      busy = true;
      problem = null;
    });
    String val(String k) => fields[k]!.text;
    try {
      if (!save) {
        await session.refreshProfile();
        if (!mounted) return;
        for (final k in [
          'name',
          'email',
          'phone',
          'date_of_birth',
          'address',
        ]) {
          final v = session.user?[k]?.toString() ?? '';
          fields[k]!.text = k == 'date_of_birth'
              ? v.split('T').first.split(' ').first
              : v;
        }
        ready = true;
      } else if (widget.password) {
        await session.changeProfilePassword(
          val('current'),
          val('new'),
          val('repeat'),
        );
        if (nav.mounted) nav.popUntil((route) => route.isFirst);
        if (messenger.mounted)
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Kata sandi diubah. Masuk kembali dengan sandi baru.',
              ),
            ),
          );
      } else {
        await session.saveProfile({
          for (final k in [
            'name',
            'email',
            'phone',
            'date_of_birth',
            'address',
          ])
            k: val(k).trim().isEmpty ? null : val(k).trim(),
        });
        if (mounted) nav.pop('Profil berhasil disimpan.');
      }
    } catch (e) {
      if (!session.isAuthenticated) {
        if (nav.mounted) nav.popUntil((route) => route.isFirst);
        if (messenger.mounted)
          messenger.showSnackBar(
            const SnackBar(content: Text('Silakan masuk kembali.')),
          );
      } else if (mounted) {
        setState(
          () => problem = e is AuthException
              ? e.message
              : 'Respons tidak dapat dibaca. Coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final old = DateTime.tryParse(fields['date_of_birth']!.text);
    final start = DateTime(1900);
    final date = await showDatePicker(
      context: context,
      firstDate: start,
      lastDate: now,
      initialDate: old != null && !old.isBefore(start) && !old.isAfter(now)
          ? old
          : DateTime(now.year - 20),
      helpText: 'Pilih tanggal lahir',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (mounted && date != null)
      setState(
        () => fields['date_of_birth']!.text = date
            .toIso8601String()
            .split('T')
            .first,
      );
  }

  Widget input(String k, String label, IconData icon) {
    final secret = widget.password;
    final date = k == 'date_of_birth';
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        enabled: !busy,
        controller: fields[k],
        obscureText: secret && !visible.contains(k),
        readOnly: date,
        onTap: date ? pickDate : null,
        autocorrect: false,
        enableSuggestions: !secret,
        maxLines: k == 'address' ? 3 : 1,
        keyboardType: k == 'phone'
            ? TextInputType.phone
            : k == 'email'
            ? TextInputType.emailAddress
            : secret
            ? TextInputType.visiblePassword
            : k == 'address'
            ? TextInputType.multiline
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          prefixIcon: Icon(icon, color: blue, size: 21),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          suffixIcon: secret
              ? IconButton(
                  tooltip: visible.contains(k) ? 'Sembunyikan' : 'Tampilkan',
                  icon: Icon(
                    visible.contains(k)
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () => setState(() {
                    if (!visible.remove(k)) visible.add(k);
                  }),
                )
              : date && fields[k]!.text.isNotEmpty
              ? IconButton(
                  tooltip: 'Hapus tanggal',
                  onPressed: () => setState(fields[k]!.clear),
                  icon: const Icon(Icons.close),
                )
              : null,
        ),
        validator: (raw) {
          final value = raw ?? '';
          if (!date && k != 'address' && value.trim().isEmpty)
            return 'Wajib diisi';
          if (k == 'email' &&
              !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim()))
            return 'Periksa alamat email';
          if (k == 'phone' && value.trim().length > 30)
            return 'Maksimal 30 karakter';
          if (k == 'new' && value.runes.length < 8)
            return 'Gunakan minimal 8 karakter';
          if (k == 'repeat' && value != fields['new']!.text)
            return 'Konfirmasi sandi belum sama';
          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope<String>(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.password ? 'Ubah Kata Sandi' : 'Edit Profil'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Form(
              key: keyForm,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: navy,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          widget.password
                              ? Icons.lock_outline
                              : Icons.person_outline,
                          color: Colors.white,
                          size: 30,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.password
                                ? 'Setelah kata sandi diubah, kamu perlu masuk kembali di semua perangkat.'
                                : 'Data ini juga digunakan di website Lapor Bencana.',
                            style: const TextStyle(
                              color: Colors.white,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (ready) ...[
                    if (widget.password) ...[
                      input('current', 'Kata sandi lama', Icons.lock_outline),
                      input('new', 'Kata sandi baru', Icons.lock_reset),
                      input(
                        'repeat',
                        'Konfirmasi kata sandi',
                        Icons.lock_outline,
                      ),
                    ] else ...[
                      input('name', 'Nama lengkap', Icons.person_outline),
                      input('email', 'Email', Icons.mail_outline),
                      input('phone', 'Nomor telepon', Icons.phone_outlined),
                      input(
                        'date_of_birth',
                        'Tanggal lahir (opsional)',
                        Icons.calendar_today_outlined,
                      ),
                      input(
                        'address',
                        'Alamat (opsional)',
                        Icons.location_on_outlined,
                      ),
                    ],
                  ],
                  if (problem != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        problem!,
                        style: const TextStyle(color: Color(0xffa22727)),
                      ),
                    ),
                  if (busy)
                    const LinearProgressIndicator()
                  else
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: blue,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: () => run(ready),
                      child: Text(
                        !ready
                            ? 'Coba lagi'
                            : widget.password
                            ? 'Ubah Kata Sandi'
                            : 'Simpan Perubahan',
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

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    this.session,
    this.onNavigation,
    this.onReport,
    this.reports = const [],
  });

  final AuthSession? session;
  final ValueChanged<int>? onNavigation;
  final VoidCallback? onReport;
  final List<ReportData> reports;

  @override
  Widget build(BuildContext context) {
    final user = session?.user ?? const <String, dynamic>{};
    final name = session == null
        ? 'Pengguna tamu'
        : user['name']?.toString() ?? 'Pengguna';
    final email = session == null
        ? 'Profil belum terhubung'
        : user['email']?.toString() ?? '';
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 5, 18, 5),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => onNavigation?.call(0),
                  icon: const Icon(
                    Icons.arrow_back_ios_new,
                    color: blue,
                    size: 19,
                  ),
                ),
                const Text(
                  'Profil',
                  style: TextStyle(
                    color: navy,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Edit profil',
                  onPressed: () => _editLbAccount(context, session),
                  icon: const Icon(Icons.edit_outlined, color: muted),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
              children: [
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: const Color(0xFF06396F),
                    borderRadius: BorderRadius.circular(23),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: Color(0xFF245786),
                        child: Icon(
                          Icons.person_outline,
                          size: 43,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                            SizedBox(height: 8),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.all(
                                  Radius.circular(16),
                                ),
                              ),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.person_outline_rounded,
                                      color: blue,
                                      size: 15,
                                    ),
                                    SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        session == null
                                            ? 'Mode tamu'
                                            : 'Akun aktif',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: navy,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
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
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _ProfileStat('${reports.length}', 'Laporan lokal'),
                    _ProfileStat(
                      '${reports.where((r) => r.status.toLowerCase() == 'selesai').length}',
                      'Selesai',
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                _ProfileSection(
                  title: 'AKUN',
                  items: [
                    _ProfileItem(
                      Icons.person_outline,
                      'Edit Profil',
                      'Nama, email, telepon, tanggal lahir, alamat',
                    ),
                    _ProfileItem(Icons.lock_outline, 'Ubah Kata Sandi'),
                  ],
                  onTap: (value) => _editLbAccount(
                    context,
                    session,
                    password: value == 'Ubah Kata Sandi',
                  ),
                ),
                _ProfileSection(
                  title: 'PREFERENSI',
                  items: [
                    _ProfileItem(Icons.notifications_none, 'Notifikasi'),
                    _ProfileItem(Icons.language, 'Bahasa', 'Bahasa Indonesia'),
                  ],
                  onTap: (value) {
                    if (value == 'Notifikasi') {
                      openReporterInbox(
                        context,
                        ReporterBell(
                          base: api.apiBaseUrl,
                          mobile: true,
                          token: () async => session?.token,
                          detail: (id) async => ReportDetailPage(
                            report: await ambilDetailLaporanDariApi(id),
                          ),
                        ),
                      );
                    } else {
                      _message(
                        context,
                        'Bahasa',
                        'Aplikasi menggunakan Bahasa Indonesia.',
                      );
                    }
                  },
                ),
                _ProfileSection(
                  title: 'LAINNYA',
                  items: [
                    _ProfileItem(
                      Icons.help_outline_rounded,
                      'Bantuan & Dukungan',
                    ),
                    _ProfileItem(Icons.logout_rounded, 'Keluar'),
                  ],
                  onTap: (value) {
                    if (value == 'Keluar') {
                      showDialog(
                        context: context,
                        builder: (dialogContext) {
                          return AlertDialog(
                            title: const Text('Keluar dari akun?'),
                            content: const Text(
                              'Sesi akun akan dihapus dari perangkat ini.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(dialogContext);
                                },
                                child: const Text('Batal'),
                              ),
                              FilledButton(
                                onPressed: () async {
                                  Navigator.pop(dialogContext);
                                  await session?.logout();
                                },
                                child: const Text('Keluar'),
                              ),
                            ],
                          );
                        },
                      );
                    } else if (value == 'Bantuan & Dukungan') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BantuanPoskoPage(onReport: onReport),
                        ),
                      );
                    } else {
                      _message(
                        context,
                        value,
                        'Pengaturan $value belum dihubungkan.',
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// STATISTIK PROFIL
// ==========================================

class _ProfileStat extends StatelessWidget {
  const _ProfileStat(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 78,
        margin: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: line),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: navy,
              ),
            ),
            Text(label, style: const TextStyle(color: muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// ITEM PENGATURAN PROFIL
// ==========================================

class _ProfileItem {
  const _ProfileItem(this.icon, this.title, [this.subtitle]);

  final IconData icon;
  final String title;
  final String? subtitle;
}

// ==========================================
// BAGIAN MENU PROFIL
// ==========================================

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.title, required this.items, this.onTap});

  final String title;
  final List<_ProfileItem> items;
  final ValueChanged<String>? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: navy,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 7),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: line),
              borderRadius: BorderRadius.circular(19),
            ),
            child: Column(
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: line),
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                      ),
                      minLeadingWidth: 36,
                      horizontalTitleGap: 8,
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: items[i].title == 'Keluar' ? navy : bg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          items[i].icon,
                          size: 20,
                          color: items[i].title == 'Keluar'
                              ? Colors.white
                              : navy,
                        ),
                      ),
                      title: Text(
                        items[i].title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: items[i].subtitle == null
                          ? null
                          : Text(
                              items[i].subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 12,
                              ),
                            ),
                      trailing: items[i].title == 'Keluar'
                          ? null
                          : const Icon(
                              Icons.chevron_right,
                              color: Color(0xFFB9C8D9),
                            ),
                      onTap: () {
                        if (onTap != null) {
                          onTap!.call(items[i].title);
                        } else {
                          _message(
                            context,
                            items[i].title,
                            'Pengaturan ${items[i].title} belum dihubungkan.',
                          );
                        }
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

({List<Map<String, dynamic>> rows, int last}) readMapPage(
  String key,
  dynamic payload,
) {
  if (payload is! Map || payload['success'] != true)
    throw const FormatException();
  final event = key == 'public-reports';
  final point = key == 'evacuation-points';
  final data = payload['data'];
  final page = event || point
      ? (data is Map ? data[event ? 'reports' : 'evacuation_points'] : null)
      : data;
  final list = page is Map ? page['data'] : page;
  final meta = payload['meta'];
  final last = int.tryParse(
    '${(page is Map ? page["last_page"] : null) ?? (meta is Map ? meta["last_page"] : null) ?? 1}',
  );
  if (list is! List || last == null || last < 1) throw const FormatException();
  final rows = <Map<String, dynamic>>[];
  for (final item in list.whereType<Map>()) {
    final row = Map<String, dynamic>.from(item);
    if (!event && !point) {
      rows.add(row);
      continue;
    }
    final lat = double.tryParse('${row["latitude"]}');
    final lon = double.tryParse('${row["longitude"]}');
    if (lat == null ||
        lon == null ||
        !lat.isFinite ||
        !lon.isFinite ||
        lat.abs() > 90 ||
        lon.abs() > 180)
      continue;
    if (point && (row['is_active'] == false || row['is_active'] == 0)) continue;
    final category = row['category'];
    final needs = row['needs'];
    final items = needs is List
        ? needs
              .whereType<Map>()
              .map((e) => e['item_name'])
              .whereType<String>()
              .join(', ')
        : '';
    rows.add({
      'latitude': lat,
      'longitude': lon,
      if (event) 'judul': category is Map ? category['name'] : 'Laporan warga',
      if (event) 'lokasi': row['location_address'],
      if (point) 'nama_lokasi': row['name'],
      if (point) 'alamat': row['address'],
      'deskripsi': event
          ? [
              'Status: ${row["status"] ?? "belum diketahui"}',
              if (items.isNotEmpty) 'Kebutuhan: $items',
            ].join('\n')
          : row['description'],
      'sumber_data': event ? 'Laporan warga' : 'Lapor Bencana',
    });
  }
  return (rows: rows, last: last);
}
