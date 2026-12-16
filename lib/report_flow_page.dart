// This page is part of the Flutter Web target and uses browser geolocation/fetch.
// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:html' as html;

import 'package:flutter/material.dart';

import 'home_page.dart';
import 'local_profile_state.dart';
import 'map_navigation_utils.dart';
import 'widgets/app_asset_icon.dart';
import 'map/map_location_services.dart';
import 'map/map_models.dart';
import 'map/osm_map_view.dart';
import 'report_presentation_utils.dart';
import 'auth_state.dart';
import 'models/disaster_category.dart';
import 'services/api_client.dart';
import 'services/report_submission_api.dart';

const _reportBlue = Color(0xFF1768C1);
const _reportNavy = Color(0xFF17385D);
const _reportMuted = Color(0xFF8193AA);
const _reportCanvas = Color(0xFFF3F6FA);

class ReportLocationPage extends StatefulWidget {
  const ReportLocationPage({
    this.submitReport,
    this.openReportStatus,
    super.key,
  });

  final ReportSubmitter? submitReport;
  final ReportStatusOpener? openReportStatus;

  @override
  State<ReportLocationPage> createState() => _ReportLocationPageState();
}

class _ReportLocationPageState extends State<ReportLocationPage> {
  final _draft = ReportDraft();
  final _searchController = TextEditingController();
  final _geocodingService = NominatimGeocodingService();
  final _deviceLocationService = DeviceLocationService();
  final _mapController = OsmMapController(
    initialCenter: const MapCoordinate(-0.95, 100.35),
    initialZoom: 6,
  );
  String? _selectedHazard;
  int? _selectedCategoryId;
  List<DisasterCategory> _categories = const [];
  bool _loadingCategories = true;
  String? _categoryError;
  ReportCoordinates? _coordinates;
  String? _locationLabel;
  List<GeocodedLocation> _searchResults = const [];
  Timer? _reverseLookupTimer;
  int _selectionVersion = 0;
  bool _searching = false;
  bool _gettingLocation = false;
  final ApiClient _apiClient = ApiClient(
    onUnauthorized: AuthState.instance.clearLocalSession,
  );

  @override
  void dispose() {
    _searchController.dispose();
    _reverseLookupTimer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _loadingCategories = true;
      _categoryError = null;
    });
    try {
      final response = await _apiClient.get('/disaster-categories');
      final decoded = ApiClient.decodeObject(response);
      if (response.statusCode != 200) {
        throw ApiException(
          ApiClient.messageFrom(decoded, 'Kategori gagal dimuat.'),
        );
      }
      final data = decoded['data'];
      final values = data is Map ? data['categories'] : null;
      if (values is! List) {
        throw const ApiException('Data kategori tidak valid.');
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _categories = values
            .whereType<Map>()
            .map(
              (value) =>
                  DisasterCategory.fromJson(Map<String, dynamic>.from(value)),
            )
            .where((category) => category.id > 0)
            .toList();
        _loadingCategories = false;
      });
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _loadingCategories = false;
          _categoryError = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingCategories = false;
          _categoryError = 'Kategori gagal dimuat.';
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _next() {
    if (_selectedHazard == null || _selectedCategoryId == null) {
      _showMessage('Pilih jenis bencana terlebih dahulu.');
      return;
    }
    if (_coordinates == null) {
      _showMessage('Pilih lokasi pada peta atau cari alamat terlebih dahulu.');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReportDetailsPage(
          submitReport: widget.submitReport ?? _submitReportToApi,
          openReportStatus: widget.openReportStatus,
          draft: _draft
            ..hazard = _selectedHazard!
            ..categoryId = _selectedCategoryId
            ..location = _locationLabel ?? _coordinateLabel(_coordinates!)
            ..coordinates = _coordinates!,
        ),
      ),
    );
  }

  Future<ReportSubmissionResult> _submitReportToApi(ReportDraft draft) async {
    final token = AuthState.instance.token;
    if (token == null || token.isEmpty) {
      throw const ApiException('Sesi login tidak ditemukan.');
    }
    final victimCount = int.tryParse(draft.victimCount?.trim() ?? '');
    final submitted = await submitReportFields(
      client: _apiClient,
      token: token,
      fields: {
        'category_id': '${draft.categoryId}',
        'title': draft.title.trim(),
        'description': draft.description.trim(),
        if (draft.additionalNotes.trim().isNotEmpty)
          'additional_notes': draft.additionalNotes.trim(),
        if (victimCount != null) 'victim_count': '$victimCount',
        if (draft.victimCondition?.trim().isNotEmpty == true)
          'victim_condition': draft.victimCondition!.trim(),
        for (final entry in draft.victimConditions.entries)
          'victim_conditions[${entry.key}]': '${entry.value}',
        for (final entry in draft.vulnerableGroups.entries)
          'vulnerable_groups[${entry.key}]': '${entry.value}',
        for (var index = 0; index < draft.needs.length; index++)
          if (draft.needs.elementAt(index).trim().isNotEmpty)
            'needs[$index]': draft.needs.elementAt(index).trim(),
        'location_address': draft.location!.trim(),
        'latitude': '${draft.coordinates!.latitude}',
        'longitude': '${draft.coordinates!.longitude}',
      },
      files: draft.photoFiles,
    );
    return ReportSubmissionResult(
      reportId: submitted.reportId,
      reportNumber: submitted.reportNumber,
      status: submitted.status,
      submittedAt: submitted.submittedAt,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _reportCanvas,
    body: Column(
      children: [
        ReportNavbar(onLogoTap: _goLanding, onHomeTap: _openHome),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => HomeFooterScrollView(
              padding: EdgeInsets.fromLTRB(
                constraints.maxWidth < 700 ? 18 : 60,
                32,
                constraints.maxWidth < 700 ? 18 : 60,
                36,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1320),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ReportHomeBackButton(onHomeTap: _openHome),
                      const SizedBox(height: 8),
                      const Text(
                        'Buat Laporan – Lokasi Kejadian',
                        style: TextStyle(
                          color: _reportBlue,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 22),
                      LayoutBuilder(
                        builder: (context, box) {
                          final narrow = box.maxWidth < 900;
                          final progress = _ProgressPanel(currentStep: 1);
                          final contentWidth = narrow
                              ? box.maxWidth
                              : box.maxWidth - 284;
                          final content = _locationForm(contentWidth);
                          if (narrow) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                progress,
                                const SizedBox(height: 18),
                                content,
                              ],
                            );
                          }
                          return IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(width: 260, child: progress),
                                const SizedBox(width: 24),
                                Expanded(child: content),
                              ],
                            ),
                          );
                        },
                      ),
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

  void _goLanding() => Navigator.of(context).popUntil((route) => route.isFirst);

  void _openHome() =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const HomePage()));

  String _coordinateLabel(ReportCoordinates coordinates) =>
      '${coordinates.latitude.toStringAsFixed(5)}, ${coordinates.longitude.toStringAsFixed(5)}';

  void _selectCoordinates(
    MapCoordinate coordinates, {
    String? label,
    int zoom = 14,
  }) {
    _reverseLookupTimer?.cancel();
    final version = ++_selectionVersion;
    setState(() {
      _coordinates = ReportCoordinates(
        latitude: coordinates.latitude,
        longitude: coordinates.longitude,
      );
      _locationLabel = label;
      _searchResults = const [];
      _draft.coordinates = _coordinates;
      _draft.location = label ?? _coordinateLabel(_coordinates!);
    });
    _mapController.moveTo(coordinates, zoom: zoom);

    if (label == null) {
      _reverseLookupTimer = Timer(const Duration(milliseconds: 700), () async {
        try {
          final address = await _geocodingService.reverse(coordinates);
          if (!mounted || version != _selectionVersion || address == null) {
            return;
          }
          setState(() {
            _locationLabel = address;
            _draft.location = address;
          });
        } catch (_) {
          // Koordinat tetap valid meski layanan reverse-geocoding tidak tersedia.
        }
      });
    }
  }

  Future<void> _searchLocation() async {
    if (_searching) return;
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      _showMessage('Masukkan alamat atau nama wilayah untuk dicari.');
      return;
    }
    setState(() => _searching = true);
    try {
      final results = await _geocodingService.search(query);
      if (!mounted) return;
      if (results.isEmpty) {
        setState(() => _searchResults = const []);
        _showMessage(
          'Lokasi tidak ditemukan. Coba kata kunci yang lebih spesifik.',
        );
        return;
      }
      setState(() => _searchResults = results);
    } catch (_) {
      _showMessage(
        'Pencarian gagal. Periksa koneksi atau pilih titik pada peta.',
      );
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _useDeviceLocation() async {
    setState(() => _gettingLocation = true);
    try {
      final coordinates = await _deviceLocationService.currentLocation();
      if (!mounted) return;
      _selectCoordinates(coordinates, zoom: 15);
      _showMessage('Lokasi perangkat berhasil dipilih.');
    } catch (error) {
      _showMessage(
        error is DeviceLocationPermissionDenied
            ? 'Izin lokasi ditolak. Izinkan akses lokasi di browser atau pilih titik pada peta.'
            : 'Lokasi perangkat tidak tersedia. Periksa izin browser atau pilih titik pada peta.',
      );
    } finally {
      if (mounted) setState(() => _gettingLocation = false);
    }
  }

  void _onMapTap(MapCoordinate coordinates) =>
      _selectCoordinates(coordinates, zoom: _mapController.zoom);

  Future<void> _openSelectedInGoogleMaps() async {
    final coordinates = _coordinates;
    if (coordinates == null ||
        !hasValidMapCoordinates(coordinates.latitude, coordinates.longitude)) {
      _showMessage('Pilih titik lokasi terlebih dahulu.');
      return;
    }
    final opened = await openGoogleMapsDirections(
      latitude: coordinates.latitude,
      longitude: coordinates.longitude,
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

  void _selectSearchResult(GeocodedLocation location) {
    _searchController.text = location.label;
    _selectCoordinates(location.coordinate, label: location.label, zoom: 15);
  }

  DisasterCategory? _categoryFor(String key) {
    final normalizedKey = key.toLowerCase();
    for (final category in _categories) {
      final slug = category.slug.toLowerCase();
      final name = category.name.toLowerCase();
      if (normalizedKey == 'banjir' &&
          (slug.contains('banjir') || name.contains('banjir'))) {
        return category;
      }
      if ((normalizedKey == 'longsor' || normalizedKey == 'tanah longsor') &&
          (slug.contains('longsor') || name.contains('tanah longsor'))) {
        return category;
      }
      if (normalizedKey == 'gempa' &&
          (slug.contains('gempa') || name.contains('gempa bumi'))) {
        return category;
      }
      if (normalizedKey == 'kebakaran' &&
          (slug.contains('kebakaran') || name.contains('kebakaran'))) {
        return category;
      }
      if (normalizedKey == 'angin kencang' &&
          (slug.contains('puting beliung') ||
              slug.contains('angin') ||
              name.contains('puting beliung') ||
              name.contains('angin kencang'))) {
        return category;
      }
    }
    return null;
  }

  Widget _locationForm(double availableWidth) {
    final contentWidth = math.min(availableWidth, 706.0);
    const tints = [
      Color(0xFFE4F3FC),
      Color(0xFFE8F3E7),
      Color(0xFFF2EDE6),
      Color(0xFFFFE8DF),
      Color(0xFFEAF1F5),
    ];
    const assets = [
      'assets/report_disaster_photos/flood.jpg',
      'assets/report_disaster_photos/landslide.jpg',
      'assets/report_disaster_photos/earthquake.jpg',
      'assets/report_disaster_photos/fire.jpg',
      'assets/report_disaster_photos/wind.jpg',
    ];
    const labels = [
      'Banjir',
      'Tanah Longsor',
      'Gempa',
      'Kebakaran',
      'Angin Kencang',
    ];
    if (_loadingCategories) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_categoryError != null) {
      return Column(
        children: [
          Text(_categoryError!),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _loadCategories,
            child: const Text('Coba lagi'),
          ),
        ],
      );
    }
    if (_categories.isEmpty) {
      return const Text('Belum ada kategori bencana aktif.');
    }
    final visibleCategories = [for (final label in labels) _categoryFor(label)];
    final missingCategories = [
      for (var index = 0; index < labels.length; index++)
        if (visibleCategories[index] == null) labels[index],
    ];
    final hazardCards = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++)
            if (visibleCategories[index] case final category?)
              Padding(
                padding: EdgeInsets.only(
                  right: index == labels.length - 1 ? 0 : 16,
                ),
                child: SizedBox(
                  width: 126,
                  child: _HazardChoice(
                    label: category.name,
                    tint: tints[index],
                    imageAsset: assets[index],
                    selected: _selectedCategoryId == category.id,
                    onTap: () => setState(() {
                      _selectedCategoryId = category.id;
                      _selectedHazard = category.name;
                    }),
                  ),
                ),
              ),
        ],
      ),
    );
    final hazardSection = missingCategories.isNotEmpty
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              hazardCards,
              const SizedBox(height: 8),
              Text(
                'Kategori tidak tersedia: ${missingCategories.join(', ')}.',
                style: const TextStyle(color: _reportMuted, fontSize: 12),
              ),
            ],
          )
        : hazardCards;
    final nextButton = SizedBox(
      width: 140,
      height: 50,
      child: FilledButton.icon(
        onPressed: _next,
        icon: const Text('Selanjutnya'),
        label: const Icon(Icons.arrow_forward, size: 17),
        iconAlignment: IconAlignment.end,
        style: FilledButton.styleFrom(
          backgroundColor: _reportBlue,
          padding: const EdgeInsets.symmetric(horizontal: 15),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: contentWidth,
            child: _SearchLocationField(
              controller: _searchController,
              onSearch: _searchLocation,
              searching: _searching,
              onQueryChanged: (_) {
                if (_searchResults.isNotEmpty) {
                  setState(() => _searchResults = const []);
                }
              },
            ),
          ),
        ),
        if (_searchResults.isNotEmpty) ...[
          const SizedBox(height: 6),
          SizedBox(
            width: contentWidth,
            child: Material(
              color: Colors.white,
              elevation: 2,
              borderRadius: BorderRadius.circular(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final result in _searchResults)
                    ListTile(
                      dense: true,
                      leading: const AppAssetIcon('common/location'),
                      title: Text(
                        result.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                      onTap: () => _selectSearchResult(result),
                    ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: contentWidth,
            child: OsmMapView(
              controller: _mapController,
              height: math.min(contentWidth * 492 / 706, 492).toDouble(),
              selectedLocation: _coordinates == null
                  ? null
                  : MapCoordinate(
                      _coordinates!.latitude,
                      _coordinates!.longitude,
                    ),
              onLocationSelected: _onMapTap,
              onSelectedLocationDragged: _onMapTap,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _gettingLocation ? null : _useDeviceLocation,
              icon: const AppAssetIcon('common/location', size: 20),
              label: Text(
                _gettingLocation ? 'Mencari lokasi...' : 'Gunakan Lokasi Saya',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _reportNavy,
                side: const BorderSide(color: _reportNavy),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                shape: const StadiumBorder(),
              ),
            ),
            OutlinedButton.icon(
              onPressed:
                  !hasValidMapCoordinates(
                    _coordinates?.latitude,
                    _coordinates?.longitude,
                  )
                  ? null
                  : _openSelectedInGoogleMaps,
              icon: const Icon(Icons.map_outlined, size: 20),
              label: const Text('Buka di Google Maps'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _reportNavy,
                side: const BorderSide(color: _reportNavy),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                shape: const StadiumBorder(),
              ),
            ),
          ],
        ),
        if (!hasValidMapCoordinates(
          _coordinates?.latitude,
          _coordinates?.longitude,
        )) ...[
          const SizedBox(height: 6),
          const Text(
            'Pilih titik lokasi untuk membuka Google Maps.',
            style: TextStyle(color: _reportMuted, fontSize: 12),
          ),
        ],
        if (hasValidMapCoordinates(
          _coordinates?.latitude,
          _coordinates?.longitude,
        )) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: contentWidth,
            child: Text(
              'Lokasi terpilih: ${_locationLabel ?? _coordinateLabel(_coordinates!)}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _reportMuted, fontSize: 12),
            ),
          ),
        ],
        const SizedBox(height: 18),
        const Text(
          'Jenis Bencana',
          style: TextStyle(
            color: _reportNavy,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        if (availableWidth >= 900)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              hazardSection,
              Expanded(
                child: Align(alignment: Alignment.topRight, child: nextButton),
              ),
            ],
          )
        else ...[
          hazardSection,
          const SizedBox(height: 22),
          Align(alignment: Alignment.centerRight, child: nextButton),
        ],
      ],
    );
  }
}

class ReportNavbar extends StatelessWidget {
  const ReportNavbar({
    required this.onLogoTap,
    required this.onHomeTap,
    this.activeMenu = 'Beranda',
    super.key,
  });

  final VoidCallback onLogoTap;
  final VoidCallback onHomeTap;
  final String activeMenu;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 850;
      return Container(
        height: 74,
        padding: EdgeInsets.symmetric(horizontal: compact ? 20 : 36),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: Color(0xFFE4EAF1))),
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: onLogoTap,
              child: Image.asset(
                'assets/lapor_bencana_logo.png',
                width: compact ? 190 : 205,
                height: 42,
                fit: BoxFit.contain,
              ),
            ),
            const Spacer(),
            if (!compact) ...[
              for (final label in [
                'Beranda',
                'Peta Bencana',
                'Riwayat',
                'Bantuan',
                'Profil',
              ])
                TextButton(
                  onPressed: label == activeMenu
                      ? null
                      : switch (label) {
                          'Beranda' => onHomeTap,
                          'Peta Bencana' => () => Navigator.of(
                            context,
                          ).pushNamed('/map'),
                          'Riwayat' => () => Navigator.of(
                            context,
                          ).pushNamed('/history'),
                          'Bantuan' => () => Navigator.of(
                            context,
                          ).pushNamed('/help'),
                          'Profil' => () => Navigator.of(
                            context,
                          ).pushNamed('/profile'),
                          _ => null,
                        },
                  child: Text(
                    label,
                    style: TextStyle(
                      color: label == activeMenu
                          ? _reportBlue
                          : const Color(0xFF65758B),
                      fontWeight: label == activeMenu
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
              const SizedBox(width: 26),
              IconButton(
                tooltip: 'Notifikasi',
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Belum ada notifikasi baru.')),
                ),
                icon: const Icon(
                  Icons.notifications_none_outlined,
                  color: _reportBlue,
                  size: 29,
                ),
              ),
              const SizedBox(width: 8),
              _ProfileNavIdentity(
                onTap: () => Navigator.of(context).pushNamed('/profile'),
              ),
            ] else
              Row(
                children: [
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.menu, color: _reportNavy),
                    onSelected: (label) {
                      switch (label) {
                        case 'Beranda':
                          onHomeTap();
                        case 'Peta Bencana':
                          Navigator.of(context).pushNamed('/map');
                        case 'Riwayat':
                          Navigator.of(context).pushNamed('/history');
                        case 'Bantuan':
                          Navigator.of(context).pushNamed('/help');
                        case 'Profil':
                          Navigator.of(context).pushNamed('/profile');
                      }
                    },
                    itemBuilder: (context) => [
                      for (final label in [
                        'Beranda',
                        'Peta Bencana',
                        'Riwayat',
                        'Bantuan',
                        'Profil',
                      ])
                        PopupMenuItem(value: label, child: Text(label)),
                    ],
                  ),
                  IconButton(
                    tooltip: 'Notifikasi',
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Belum ada notifikasi baru.'),
                      ),
                    ),
                    icon: const Icon(
                      Icons.notifications_none,
                      color: _reportBlue,
                      size: 24,
                    ),
                  ),
                  _ProfileNavIdentity(
                    compact: true,
                    onTap: () => Navigator.of(context).pushNamed('/profile'),
                  ),
                ],
              ),
          ],
        ),
      );
    },
  );
}

class _ProfileNavIdentity extends StatelessWidget {
  const _ProfileNavIdentity({required this.onTap, this.compact = false});

  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([
      AuthState.instance,
      LocalProfileState.instance,
    ]),
    builder: (context, _) {
      final profile = LocalProfileState.instance;
      final userName = AuthState.instance.user?.name.trim() ?? '';
      final displayName = userName.isEmpty ? profile.navigationName : userName;
      final initial = displayName.isEmpty ? 'A' : displayName[0].toUpperCase();
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 4 : 5,
            vertical: 4,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: compact ? 17 : 18,
                backgroundColor: _reportNavy,
                backgroundImage: profile.photoBytes != null
                    ? MemoryImage(profile.photoBytes!)
                    : profile.photoUrl == null || profile.photoUrl!.isEmpty
                    ? null
                    : NetworkImage(profile.photoUrl!),
                child:
                    profile.photoBytes == null &&
                        (profile.photoUrl == null || profile.photoUrl!.isEmpty)
                    ? Text(
                        initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
              ),
              if (!compact) ...[
                const SizedBox(width: 8),
                Text(
                  displayName,
                  style: const TextStyle(
                    color: _reportNavy,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _ProgressPanel extends StatelessWidget {
  const _ProgressPanel({required this.currentStep, this.card = true});

  final int currentStep;
  final bool card;

  @override
  Widget build(BuildContext context) {
    const labels = ['Lokasi Kejadian', 'Detail Korban', 'Foto & Keterangan'];
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 30, 18, 30),
      decoration: card
          ? BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFDCE5EF)),
              borderRadius: BorderRadius.circular(15),
            )
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            _ProgressStep(
              number: i + 1,
              label: labels[i],
              active: currentStep == i + 1,
              complete: currentStep > i + 1,
            ),
            if (i < labels.length - 1)
              Container(
                margin: const EdgeInsets.only(left: 16),
                width: 2,
                height: 22,
                color: currentStep > i + 1
                    ? const Color(0xFF35A866)
                    : const Color(0xFFD5DFEA),
              ),
          ],
        ],
      ),
    );
  }
}

class _SidebarCardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, 260, size.height),
      const Radius.circular(15),
    );
    canvas.drawRRect(rect, Paint()..color = Colors.white);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = const Color(0xFFDCE5EF)
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ProgressStep extends StatelessWidget {
  const _ProgressStep({
    required this.number,
    required this.label,
    required this.active,
    required this.complete,
  });

  final int number;
  final String label;
  final bool active;
  final bool complete;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CircleAvatar(
        radius: 17,
        backgroundColor: complete
            ? const Color(0xFFD9F7E6)
            : active
            ? _reportNavy
            : const Color(0xFFF0F4F8),
        child: complete
            ? const Icon(Icons.check, color: Color(0xFF128044), size: 20)
            : Text(
                '$number',
                style: TextStyle(
                  color: active ? Colors.white : _reportMuted,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
      const SizedBox(width: 12),
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          label,
          style: TextStyle(
            color: active ? _reportNavy : _reportMuted,
            fontSize: 14,
            fontWeight: active ? FontWeight.w800 : FontWeight.normal,
          ),
        ),
      ),
    ],
  );
}

class _SearchLocationField extends StatelessWidget {
  const _SearchLocationField({
    required this.controller,
    required this.onSearch,
    required this.searching,
    required this.onQueryChanged,
  });

  final TextEditingController controller;
  final VoidCallback onSearch;
  final bool searching;
  final ValueChanged<String> onQueryChanged;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    textInputAction: TextInputAction.search,
    onSubmitted: (_) => onSearch(),
    onChanged: onQueryChanged,
    decoration: InputDecoration(
      prefixIcon: const AppAssetIcon('common/location'),
      hintText: 'Pilih lokasi di peta atau cari alamat...',
      hintStyle: const TextStyle(color: _reportMuted, fontSize: 14),
      suffixIcon: searching
          ? const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : IconButton(
              onPressed: onSearch,
              tooltip: 'Cari lokasi',
              icon: const Icon(
                Icons.arrow_forward_ios,
                color: _reportBlue,
                size: 20,
              ),
            ),
      filled: true,
      fillColor: Colors.white,
      constraints: const BoxConstraints(minHeight: 63),
      contentPadding: const EdgeInsets.symmetric(vertical: 17),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD2DEEA)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _reportBlue, width: 1.5),
      ),
    ),
  );
}

class _HazardChoice extends StatelessWidget {
  const _HazardChoice({
    required this.label,
    required this.tint,
    required this.imageAsset,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color tint;
  final String imageAsset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected ? _reportBlue : const Color(0xFFDCE5EF),
            width: 2,
          ),
        ),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: SizedBox(
                height: 112,
                width: double.infinity,
                child: Image.asset(
                  imageAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: tint,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(6),
                    child: const Text(
                      'Foto gagal dimuat',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _reportMuted, fontSize: 10),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _reportBlue,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class ReportDraft {
  ReportSubmissionResult? submissionResult;
  bool isUserCreated = false;
  int? categoryId;
  String title = '';
  String description = '';
  String? reporterName;
  String? hazard;
  String? location;
  ReportCoordinates? coordinates;
  String? victimCount;
  String? victimCondition;
  final Map<String, int> victimConditions = <String, int>{};
  final Map<String, int> vulnerableGroups = <String, int>{};
  final Set<String> needs = <String>{};
  final List<String> photos = <String>[];
  final List<MultipartUploadFile> photoFiles = <MultipartUploadFile>[];
  String additionalNotes = '';
}

typedef ReportSubmitter = Future<ReportSubmissionResult> Function(
  ReportDraft draft,
);
typedef ReportStatusOpener = void Function(
  BuildContext context,
  String reportId,
);

class ReportSubmissionResult {
  const ReportSubmissionResult({
    required this.reportId,
    required this.reportNumber,
    this.isSimulation = false,
    this.status,
    this.submittedAt,
    this.timeline = const [],
  });

  final String reportId;
  final String reportNumber;
  final bool isSimulation;
  final String? status;
  final DateTime? submittedAt;
  final List<ReportTimelineUpdate> timeline;
}

@immutable
class ReportTimelineUpdate {
  const ReportTimelineUpdate({required this.stage, this.timestamp, this.note});

  final String stage;
  final DateTime? timestamp;
  final String? note;
}

/// Shared mapping and completion rules for the community report status timeline.
/// A milestone is complete only when its history event exists, except the
/// initial submission milestone, which is evidenced by the report creation
/// timestamp returned by the API.
extension ReportTimelineProgress on ReportSubmissionResult {
  ReportTimelineUpdate? eventForMilestone(int milestone) {
    ReportTimelineUpdate? earliest;
    for (final event in timeline) {
      if (reportTimelineMilestoneIndex(event.stage) != milestone) continue;
      if (earliest == null ||
          (event.timestamp != null &&
              (earliest.timestamp == null ||
                  event.timestamp!.isBefore(earliest.timestamp!)))) {
        earliest = event;
      }
    }
    return earliest;
  }

  bool milestoneWasReached(int milestone) =>
      eventForMilestone(milestone) != null ||
      (milestone == 0 && submittedAt != null);

  int get latestRecordedMilestone {
    ReportTimelineUpdate? latest;
    var latestIndex = -1;
    for (final event in timeline) {
      final milestone = reportTimelineMilestoneIndex(event.stage);
      if (milestone < 0) continue;
      if (latest == null ||
          (event.timestamp != null &&
              (latest.timestamp == null ||
                  event.timestamp!.isAfter(latest.timestamp!)))) {
        latest = event;
        latestIndex = milestone;
      }
    }
    if (latestIndex >= 0) return latestIndex;
    return submittedAt == null ? -1 : 0;
  }
}

int reportTimelineMilestoneIndex(String status) {
  final value = status.trim().toLowerCase();
  if (value == 'menunggu' || value.contains('laporan dikirim')) return 0;
  if (value == 'diverifikasi' || value.contains('verifik')) return 1;
  if (value == 'diproses' || value.contains('ditindaklanjuti')) return 2;
  if (value == 'selesai') return 3;
  // Rejected is terminal, but it is not one of the four normal milestones.
  return -1;
}

/// Shared in-memory source used by the report flow, history and status pages.
/// Replace this with a Laravel-backed repository when its API is available.
abstract final class ReportStore {
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static final Map<String, ReportDraft> _reports = <String, ReportDraft>{
    for (final report in ReportMapDataSource.reports)
      report.id: _draftFromMapReport(report),
  };

  static List<ReportDraft> get reports => _reports.values
      .where((draft) => draft.isUserCreated && draft.submissionResult != null)
      .toList()
      .reversed
      .toList();

  static ReportDraft? find(String reportId) => _reports[reportId];

  static ReportDraft _draftFromMapReport(DisasterMapReport report) {
    final draft = ReportDraft()
      ..reporterName = 'Pelapor simulasi'
      ..hazard = report.hazard
      ..location = report.location
      ..victimCount = '${report.victimCount}';
    final coordinate = report.coordinate;
    if (coordinate != null) {
      draft.coordinates = ReportCoordinates(
        latitude: coordinate.latitude,
        longitude: coordinate.longitude,
      );
    }
    final submittedAt = parseReportDateLabel(report.date);
    draft.submissionResult = ReportSubmissionResult(
      reportId: report.id,
      reportNumber: 'SIM-${report.id.toUpperCase()}',
      isSimulation: report.isSimulation,
      status: report.status,
      submittedAt: submittedAt,
    );
    return draft;
  }

  static void save(ReportDraft draft) {
    final id = draft.submissionResult?.reportId;
    if (id == null || id.isEmpty) return;
    _reports[id] = draft;
    revision.value++;
  }
}

class ReportCoordinates {
  const ReportCoordinates({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

class ReportDetailsPage extends StatefulWidget {
  const ReportDetailsPage({
    required this.draft,
    this.submitReport,
    this.openReportStatus,
    super.key,
  });

  final ReportDraft draft;
  final ReportSubmitter? submitReport;
  final ReportStatusOpener? openReportStatus;

  @override
  State<ReportDetailsPage> createState() => _ReportDetailsPageState();
}

class _ReportDetailsPageState extends State<ReportDetailsPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _victimCountController;
  late final TextEditingController _notesController;
  final Map<String, TextEditingController> _victimConditionControllers = {};
  final Map<String, TextEditingController> _vulnerableGroupControllers = {};
  String? _condition;

  static const _victimConditionLabels = {
    'baik': 'Aman / Baik',
    'luka_ringan': 'Luka Ringan',
    'luka_sedang': 'Luka Sedang',
    'luka_berat': 'Luka Berat / Kritis',
    'meninggal': 'Meninggal',
    'belum_diketahui': 'Belum Diketahui',
  };
  static const _vulnerableGroupLabels = {
    'anak_anak': 'Anak-anak',
    'bayi_balita': 'Bayi/Balita',
    'lansia': 'Lansia',
    'disabilitas': 'Penyandang Disabilitas',
    'ibu_hamil': 'Ibu Hamil',
  };
  static const _needs = [
    ['Makanan', 'Obat-obatan', 'Pakaian'],
    ['Air', 'Evakuasi', 'Selimut'],
  ];

  @override
  void initState() {
    super.initState();
    _victimCountController = TextEditingController(
      text: widget.draft.victimCount ?? '',
    );
    _notesController = TextEditingController(
      text: widget.draft.additionalNotes,
    );
    for (final key in _victimConditionLabels.keys) {
      _victimConditionControllers[key] = TextEditingController(
        text: '${widget.draft.victimConditions[key] ?? 0}',
      );
    }
    for (final key in _vulnerableGroupLabels.keys) {
      _vulnerableGroupControllers[key] = TextEditingController(
        text: '${widget.draft.vulnerableGroups[key] ?? 0}',
      );
    }
    _condition = widget.draft.victimCondition ?? 'Aman';
    widget.draft.victimCondition ??= _condition;
  }

  @override
  void dispose() {
    _victimCountController.dispose();
    _notesController.dispose();
    for (final controller in _victimConditionControllers.values) {
      controller.dispose();
    }
    for (final controller in _vulnerableGroupControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _continue() {
    if (!_formKey.currentState!.validate()) return;
    widget.draft.victimCount = _victimCountController.text.trim();
    widget.draft.victimCondition = _condition;
    _syncStructuredCounts();
    final victimCount = int.tryParse(widget.draft.victimCount ?? '');
    final conditionTotal = widget.draft.victimConditions.values.fold<int>(
      0,
      (sum, count) => sum + count,
    );
    if (victimCount == null || victimCount < 0) {
      _showMessage('Masukkan jumlah korban yang valid.');
      return;
    }
    if (conditionTotal != victimCount ||
        (victimCount > 0 && conditionTotal == 0)) {
      _showMessage(
        'Rincian kondisi korban harus berjumlah sama dengan jumlah korban.',
      );
      return;
    }
    if (widget.draft.victimConditions.values.any((count) => count < 0) ||
        widget.draft.vulnerableGroups.values.any((count) => count < 0)) {
      _showMessage('Jumlah korban tidak boleh bernilai negatif.');
      return;
    }
    if (conditionTotal > 0) {
      final highest = widget.draft.victimConditions.entries.reduce(
        (first, second) => first.value >= second.value ? first : second,
      );
      widget.draft.victimCondition = switch (highest.key) {
        'baik' => 'Aman',
        'luka_ringan' => 'Luka Ringan',
        'luka_sedang' => 'Luka Sedang',
        'luka_berat' => 'Kritis',
        'meninggal' => 'Meninggal',
        _ => 'Belum Diketahui',
      };
    }
    widget.draft.additionalNotes = _notesController.text;
    final location = widget.draft.location?.trim() ?? 'Lokasi tidak tersedia';
    final hazard = widget.draft.hazard?.trim() ?? 'Bencana';
    widget.draft.title = '$hazard di $location';
    widget.draft.description = [
      'Laporan $hazard di $location.',
      'Jumlah korban: ${widget.draft.victimCount ?? 'tidak disebutkan'}.',
      'Kondisi korban: ${widget.draft.victimCondition ?? 'tidak disebutkan'}.',
      if (widget.draft.needs.isNotEmpty)
        'Kebutuhan: ${widget.draft.needs.join(', ')}.',
    ].join(' ');
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReportUploadPage(
          draft: widget.draft,
          submitReport: widget.submitReport,
          openReportStatus: widget.openReportStatus,
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(
    text,
    style: const TextStyle(
      color: Color(0xFF202C3F),
      fontWeight: FontWeight.w800,
      fontSize: 15,
    ),
  );

  Widget _choiceColumn(List<String> values, {required bool radio}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final value in values)
        InkWell(
          onTap: () => setState(() {
            if (radio) {
              _condition = value;
              widget.draft.victimCondition = value;
            } else if (!widget.draft.needs.add(value)) {
              widget.draft.needs.remove(value);
            }
          }),
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Row(
              children: [
                if (radio)
                  Radio<String>(
                    value: value,
                    groupValue: _condition,
                    onChanged: (next) => setState(() {
                      _condition = next;
                      widget.draft.victimCondition = next;
                    }),
                    activeColor: _reportNavy,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  )
                else
                  Checkbox(
                    value: widget.draft.needs.contains(value),
                    onChanged: (checked) => setState(() {
                      if (checked == true) {
                        widget.draft.needs.add(value);
                      } else {
                        widget.draft.needs.remove(value);
                      }
                    }),
                    activeColor: _reportNavy,
                    visualDensity: VisualDensity.compact,
                  ),
                const SizedBox(width: 5),
                if (!radio) ...[
                  AppAssetIcon(needIconAsset(value), size: 22),
                  const SizedBox(width: 7),
                ],
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(color: _reportNavy, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _twoColumns(
    List<List<String>> values, {
    required bool radio,
    required bool compact,
  }) {
    if (compact) {
      return _choiceColumn(
        values.expand((column) => column).toList(),
        radio: radio,
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final column in values)
          Expanded(child: _choiceColumn(column, radio: radio)),
      ],
    );
  }

  int _count(TextEditingController controller) =>
      int.tryParse(controller.text.trim()) ?? 0;

  void _syncStructuredCounts() {
    widget.draft.victimConditions
      ..clear()
      ..addAll({
        for (final entry in _victimConditionControllers.entries)
          entry.key: _count(entry.value),
      });
    widget.draft.vulnerableGroups
      ..clear()
      ..addAll({
        for (final entry in _vulnerableGroupControllers.entries)
          entry.key: _count(entry.value),
      });
  }

  Widget _structuredCountFields(
    Map<String, String> labels,
    Map<String, TextEditingController> controllers, {
    required bool compact,
  }) {
    final fields = [
      for (final entry in labels.entries)
        Row(
          children: [
            _categoryIcon(entry.key),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                entry.value,
                style: const TextStyle(color: _reportNavy, fontSize: 14),
              ),
            ),
            _counterControl(controllers[entry.key]!),
          ],
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < fields.length; index++) ...[
          fields[index],
          if (index != fields.length - 1) const SizedBox(height: 9),
        ],
        if (labels == _victimConditionLabels) ...[
          const SizedBox(height: 10),
          Builder(
            builder: (context) {
              final total = _victimConditionControllers.values.fold<int>(
                0,
                (sum, controller) => sum + _count(controller),
              );
              final target = _count(_victimCountController);
              final valid = total == target;
              return Row(
                children: [
                  Icon(
                    valid ? Icons.check_circle : Icons.info_outline,
                    size: 17,
                    color: valid ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Total terdampak: $total dari $target orang',
                      style: TextStyle(
                        color: valid
                            ? Colors.green.shade700
                            : Colors.orange.shade800,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _categoryIcon(String key) => _victimConditionLabels.containsKey(key)
      ? AppAssetIcon('common/condition_$key', size: 24)
      : Icon(
          _categoryMaterialIcon(key),
          size: 18,
          color: _categoryIconColor(key),
        );

  IconData _categoryMaterialIcon(String key) => switch (key) {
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

  Color _categoryIconColor(String key) => switch (key) {
    'baik' => const Color(0xFF2E9B67),
    'luka_ringan' => const Color(0xFFE0A12B),
    'luka_sedang' => const Color(0xFFE47B2C),
    'luka_berat' => const Color(0xFFD14B4B),
    'meninggal' => const Color(0xFF586579),
    'belum_diketahui' => const Color(0xFF7D5BB8),
    'anak_anak' => const Color(0xFF3D82C4),
    'bayi_balita' => const Color(0xFF7D72C8),
    'lansia' => const Color(0xFF75849A),
    'disabilitas' => const Color(0xFF3D82C4),
    'ibu_hamil' => const Color(0xFFC35C8F),
    _ => _reportBlue,
  };

  Widget _counterControl(TextEditingController controller) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        onPressed: () {
          final next = (_count(controller) - 1).clamp(0, 999999);
          controller.text = '$next';
          setState(_syncStructuredCounts);
        },
        icon: const Icon(Icons.remove, size: 17),
        visualDensity: VisualDensity.compact,
        color: _reportNavy,
      ),
      SizedBox(
        width: 34,
        child: Text(
          '${_count(controller)}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _reportNavy,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      IconButton(
        onPressed: () {
          controller.text = '${_count(controller) + 1}';
          setState(_syncStructuredCounts);
        },
        icon: const Icon(Icons.add, size: 17),
        visualDensity: VisualDensity.compact,
        color: _reportBlue,
      ),
    ],
  );

  Widget _victimDataCard({
    required String title,
    required String subtitle,
    required Map<String, String> labels,
    required Map<String, TextEditingController> controllers,
    required bool compact,
  }) => Container(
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
            color: _reportNavy,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: _reportMuted,
            fontSize: 10,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 10),
        _structuredCountFields(labels, controllers, compact: compact),
        if (labels == _vulnerableGroupLabels) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.add, size: 15),
            label: const Text('Tambahkan Detail Korban (Opsional)'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _reportNavy,
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
          ),
        ],
      ],
    ),
  );

  Widget _formPanel({
    required bool compact,
    required bool stackFields,
    required bool compactChoices,
  }) => Container(
    padding: EdgeInsets.all(compact ? 20 : 34),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFDCE5EF)),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (stackFields)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _locationSummary(),
                const SizedBox(height: 16),
                _hazardSummary(),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _locationSummary()),
                const SizedBox(width: 20),
                Expanded(child: _hazardSummary()),
              ],
            ),
          const Divider(height: 36, color: Color(0xFFEDF1F6)),
          const Text(
            'Data Korban dan Kondisi',
            style: TextStyle(
              color: _reportNavy,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Lengkapi informasi korban dan bantuan yang dibutuhkan.',
            style: TextStyle(color: _reportMuted),
          ),
          const SizedBox(height: 18),
          _victimCountField(),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final sideBySide = constraints.maxWidth >= 760;
              final conditionCard = _victimDataCard(
                title: 'Kondisi orang terdampak',
                subtitle: 'Masukkan jumlah orang pada setiap kondisi. Total harus sama dengan jumlah terdampak.',
                labels: _victimConditionLabels,
                controllers: _victimConditionControllers,
                compact: compactChoices,
              );
              final groupCard = _victimDataCard(
                title: 'Kelompok Rentan (Opsional)',
                subtitle: 'Jumlah tidak harus sama dengan jumlah terdampak karena satu orang dapat termasuk lebih dari satu kategori.',
                labels: _vulnerableGroupLabels,
                controllers: _vulnerableGroupControllers,
                compact: compactChoices,
              );
              if (!sideBySide) {
                return Column(
                  children: [
                    conditionCard,
                    const SizedBox(height: 12),
                    groupCard,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: conditionCard),
                  const SizedBox(width: 14),
                  Expanded(child: groupCard),
                ],
              );
            },
          ),
          const Divider(height: 28, color: Color(0xFFEDF1F6)),
          _sectionTitle('Kebutuhan Korban'),
          const SizedBox(height: 8),
          _twoColumns(_needs, radio: false, compact: compactChoices),
          const Divider(height: 28, color: Color(0xFFEDF1F6)),
          _sectionTitle('Catatan Tambahan (opsional)'),
          const SizedBox(height: 10),
          TextFormField(
            controller: _notesController,
            maxLines: 4,
            onChanged: (value) => widget.draft.additionalNotes = value,
            decoration: _fieldDecoration('Tambahkan detail lain jika perlu...'),
          ),
          const SizedBox(height: 30),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 16,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back, size: 17),
                  label: const Text('Kembali'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _reportNavy,
                    side: const BorderSide(color: _reportNavy),
                    minimumSize: const Size(152, 50),
                    shape: const StadiumBorder(),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _continue,
                  icon: const Text('Selanjutnya'),
                  label: const Icon(Icons.arrow_forward, size: 17),
                  iconAlignment: IconAlignment.end,
                  style: FilledButton.styleFrom(
                    backgroundColor: _reportBlue,
                    minimumSize: const Size(160, 50),
                    shape: const StadiumBorder(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _locationSummary() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _sectionTitle('Lokasi Kejadian'),
      const SizedBox(height: 5),
      Container(
        constraints: const BoxConstraints(minHeight: 53),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F7FF),
          border: Border.all(color: const Color(0xFFB9D6FF)),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          children: [
            const AppAssetIcon('common/location'),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.draft.location ?? 'Lokasi tidak tersedia',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _reportNavy,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (widget.draft.coordinates case final coordinates?)
                    Text(
                      '${coordinates.latitude.toStringAsFixed(5)}, ${coordinates.longitude.toStringAsFixed(5)}',
                      style: const TextStyle(color: _reportMuted, fontSize: 12),
                    ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                foregroundColor: _reportNavy,
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              child: const Text('Ubah →'),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _hazardSummary() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _sectionTitle('Jenis Bencana'),
      const SizedBox(height: 5),
      Container(
        constraints: const BoxConstraints(minHeight: 53),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FBFF),
          border: Border.all(color: const Color(0xFFD2DEEA)),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          children: [
            AppAssetIcon(
              disasterIconAsset(widget.draft.hazard ?? ''),
              size: 30,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                widget.draft.hazard ?? 'Jenis bencana belum dipilih',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _reportNavy,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _victimCountField() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _sectionTitle('Jumlah Orang Terdampak'),
      const SizedBox(height: 5),
      FormField<String>(
        initialValue: _victimCountController.text,
        validator: (value) {
          final count = int.tryParse(_victimCountController.text.trim());
          if (count == null || count < 0) {
            return 'Masukkan jumlah korban.';
          }
          return null;
        },
        builder: (field) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F7FF),
                border: Border.all(color: const Color(0xFFB9D6FF)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _counterControl(_victimCountController),
                  const Text(' orang', style: TextStyle(color: _reportNavy)),
                ],
              ),
            ),
            if (field.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 5, left: 12),
                child: Text(
                  field.errorText!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    ],
  );

  InputDecoration _fieldDecoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: _reportMuted, fontSize: 14),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: Color(0xFFD2DEEA)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: Color(0xFFD2DEEA)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: _reportBlue, width: 1.5),
    ),
  );

  @override
  Widget build(BuildContext context) => _ReportStepScaffold(
    title: 'Buat Laporan – Detail Korban',
    currentStep: 2,
    content: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 900;
        final progress = _ProgressPanel(currentStep: 2, card: false);
        final panelWidth = compact
            ? constraints.maxWidth
            : constraints.maxWidth - 284;
        final panelPadding = panelWidth < 700 ? 20.0 : 34.0;
        final formWidth = panelWidth - panelPadding * 2;
        final panel = _formPanel(
          compact: panelWidth < 700,
          stackFields: formWidth < 650,
          compactChoices: formWidth < 520,
        );
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [progress, const SizedBox(height: 18), panel],
          );
        }
        return CustomPaint(
          painter: _SidebarCardPainter(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 260, child: progress),
              const SizedBox(width: 24),
              Expanded(child: panel),
            ],
          ),
        );
      },
    ),
  );
}

class _ReportStepScaffold extends StatelessWidget {
  const _ReportStepScaffold({
    required this.title,
    required this.currentStep,
    required this.content,
  });

  final String title;
  final int currentStep;
  final Widget content;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _reportCanvas,
    body: Column(
      children: [
        ReportNavbar(
          onLogoTap: () =>
              Navigator.of(context).popUntil((route) => route.isFirst),
          onHomeTap: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const HomePage())),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => HomeFooterScrollView(
              padding: EdgeInsets.fromLTRB(
                constraints.maxWidth < 700 ? 18 : 60,
                26,
                constraints.maxWidth < 700 ? 18 : 60,
                36,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1320),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ReportHomeBackButton(
                        onHomeTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const HomePage(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        style: const TextStyle(
                          color: _reportBlue,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 32),
                      content,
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
}

class _ReportHomeBackButton extends StatelessWidget {
  const _ReportHomeBackButton({required this.onHomeTap});

  final VoidCallback onHomeTap;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onHomeTap,
    icon: const Icon(Icons.arrow_back, size: 17),
    label: const Text('Kembali ke Beranda'),
    style: TextButton.styleFrom(padding: EdgeInsets.zero),
  );
}

class ReportUploadPage extends StatefulWidget {
  const ReportUploadPage({
    required this.draft,
    this.submitReport,
    this.openReportStatus,
    super.key,
  });

  final ReportDraft draft;
  final ReportSubmitter? submitReport;
  final ReportStatusOpener? openReportStatus;

  @override
  State<ReportUploadPage> createState() => _ReportUploadPageState();
}

class _ReportUploadPageState extends State<ReportUploadPage> {
  bool _submitting = false;
  bool _submittedSuccessfully = false;

  bool _isCoordinateOnlyLocation(String location) =>
      RegExp(r'^\s*[+-]?\d+(?:\.\d+)?\s*,\s*[+-]?\d+(?:\.\d+)?\s*$')
          .hasMatch(location);

  @override
  void initState() {
    super.initState();
    _submittedSuccessfully = widget.draft.submissionResult != null;
  }

  Future<void> _submitReport() async {
    if (_submitting) return;
    final previousResult = widget.draft.submissionResult;
    if (previousResult != null) {
      setState(() => _submittedSuccessfully = true);
      await _openSuccessPage(previousResult);
      return;
    }
    final draft = widget.draft;
    final victimCount = int.tryParse(draft.victimCount ?? '');
    if (draft.description.trim().isEmpty) {
      _showMessage('Deskripsi laporan wajib diisi.');
      return;
    }
    final categoryId = draft.categoryId;
    if (categoryId == null || categoryId <= 0 || draft.hazard == null) {
      _showMessage('Pilih jenis bencana terlebih dahulu.');
      return;
    }
    if (draft.title.trim().isEmpty) {
      _showMessage('Judul laporan wajib diisi.');
      return;
    }
    final location = draft.location?.trim() ?? '';
    if (location.isEmpty || _isCoordinateOnlyLocation(location)) {
      _showMessage(
        'Alamat lokasi belum berhasil diperoleh. Pilih lokasi atau coba dapatkan alamat kembali.',
      );
      return;
    }
    final coordinates = draft.coordinates;
    if (coordinates == null ||
        !coordinates.latitude.isFinite ||
        !coordinates.longitude.isFinite ||
        coordinates.latitude < -90 ||
        coordinates.latitude > 90 ||
        coordinates.longitude < -180 ||
        coordinates.longitude > 180) {
      _showMessage('Koordinat lokasi belum valid. Pilih titik lokasi kembali.');
      return;
    }
    if (victimCount == null || victimCount < 0) {
      _showMessage('Periksa kembali jumlah korban pada tahap Detail Korban.');
      return;
    }
    final conditionTotal = draft.victimConditions.values.fold<int>(
      0,
      (sum, count) => sum + count,
    );
    if (conditionTotal != victimCount ||
        (victimCount > 0 && conditionTotal == 0)) {
      _showMessage(
        'Rincian kondisi korban harus berjumlah sama dengan jumlah korban.',
      );
      return;
    }
    if (draft.victimConditions.values.any((count) => count < 0) ||
        draft.vulnerableGroups.values.any((count) => count < 0)) {
      _showMessage('Jumlah korban tidak boleh bernilai negatif.');
      return;
    }
    if (draft.photos.length > 10) {
      _showMessage('Maksimal 10 foto dapat dikirim.');
      return;
    }

    setState(() => _submitting = true);
    ReportSubmissionResult? result;
    try {
      final submitReport = widget.submitReport;
      if (submitReport == null) {
        throw const ApiException('Pengiriman laporan belum dikonfigurasi.');
      }
      result = await submitReport(draft);
      if (!mounted) return;
      if (result.reportId.trim().isEmpty ||
          result.reportNumber.trim().isEmpty) {
        _showMessage(
          'Server belum mengembalikan ID dan nomor laporan. Laporan belum dikonfirmasi.',
        );
        return;
      }
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) {
        _showMessage(
          'Laporan gagal dikirim. Data tetap tersedia untuk dicoba kembali.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
    if (!mounted || result == null) return;

    draft.reporterName ??= 'Aya';
    draft.submissionResult = result;
    draft.isUserCreated = true;
    ReportStore.save(draft);
    setState(() => _submittedSuccessfully = true);
    await _openSuccessPage(result);
  }

  Future<void> _openSuccessPage(ReportSubmissionResult result) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ReportSuccessPage(
            result: result,
            openReportStatus: widget.openReportStatus,
          ),
        ),
      );

  Future<void> _choosePhotos() async {
    final input = html.FileUploadInputElement()
      ..accept = 'image/jpeg,image/png,image/webp'
      ..multiple = true;
    input.click();
    await input.onChange.first;
    final files = input.files ?? <html.File>[];
    if (files.isEmpty || !mounted) return;

    final remaining = 10 - widget.draft.photos.length;
    if (remaining <= 0) {
      _showMessage('Maksimal 10 foto dapat ditambahkan.');
      return;
    }
    var added = 0;
    for (final file in files.take(remaining)) {
      if (file.size > 5 * 1024 * 1024) {
        _showMessage('${file.name} melebihi batas 5 MB.');
        continue;
      }
      if (file.type != 'image/jpeg' &&
          file.type != 'image/png' &&
          file.type != 'image/webp') {
        _showMessage('${file.name} bukan file JPG, PNG, atau WEBP.');
        continue;
      }
      final reader = html.FileReader()..readAsDataUrl(file);
      await reader.onLoad.first;
      final result = reader.result;
      if (result is String) {
        widget.draft.photos.add(result);
        widget.draft.photoFiles.add(
          MultipartUploadFile(
            bytes: base64Decode(result.split(',').last),
            filename: file.name,
            contentType: file.type,
          ),
        );
        added++;
      }
    }
    if (mounted) {
      setState(() {});
      if (added > 0) _showMessage('$added foto ditambahkan sementara.');
    }
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) => _ReportStepScaffold(
    title: 'Buat Laporan – Foto & Keterangan',
    currentStep: 3,
    content: LayoutBuilder(
      builder: (context, constraints) {
        final progress = _ProgressPanel(currentStep: 3);
        final panel = Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFDCE5EF)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Foto Kondisi Bencana',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _reportNavy,
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: _choosePhotos,
                borderRadius: BorderRadius.circular(13),
                child: Container(
                  width: double.infinity,
                  height: 210,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F2FF),
                    border: Border.all(color: const Color(0xFF9FC7FF)),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const AppAssetIcon('common/photo', size: 34),
                      const SizedBox(height: 12),
                      const Text(
                        'Pilih foto kondisi bencana dari perangkat',
                        style: TextStyle(color: _reportNavy),
                      ),
                      const SizedBox(height: 9),
                      FilledButton(
                        onPressed: _choosePhotos,
                        style: FilledButton.styleFrom(
                          backgroundColor: _reportBlue,
                          shape: const StadiumBorder(),
                        ),
                        child: const Text('Tambah Foto'),
                      ),
                      const Text(
                        'Maks. 10 foto (JPG/PNG/WEBP, maks. 5 MB per foto)',
                        style: TextStyle(color: _reportMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.draft.photos.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    for (
                      var index = 0;
                      index < widget.draft.photos.length;
                      index++
                    )
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.memory(
                              base64Decode(
                                widget.draft.photos[index].split(',').last,
                              ),
                              width: 110,
                              height: 92,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 3,
                            right: 3,
                            child: IconButton(
                              onPressed: () => setState(() {
                                widget.draft.photos.removeAt(index);
                                widget.draft.photoFiles.removeAt(index);
                              }),
                              visualDensity: VisualDensity.compact,
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.close, size: 16),
                            ),
                          ),
                        ],
                      ),
                    if (widget.draft.photos.length < 10)
                      OutlinedButton(
                        onPressed: _choosePhotos,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(92, 92),
                          side: const BorderSide(color: Color(0xFFD2DEEA)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Icon(Icons.add, color: _reportMuted),
                      ),
                  ],
                ),
              ],
              const Divider(height: 34, color: Color(0xFFEDF1F6)),
              const Text(
                'Keterangan',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _reportNavy,
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                initialValue: widget.draft.additionalNotes,
                maxLength: 500,
                maxLines: 5,
                onChanged: (value) => widget.draft.additionalNotes = value,
                decoration: InputDecoration(
                  hintText: 'Jelaskan kondisi bencana, jumlah korban, dan kebutuhan yang diperlukan...',
                  hintStyle: const TextStyle(color: _reportMuted),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 16,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, size: 17),
                      label: const Text('Kembali'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _reportNavy,
                        side: const BorderSide(color: _reportNavy),
                        minimumSize: const Size(152, 50),
                        shape: const StadiumBorder(),
                      ),
                    ),
                    FilledButton(
                      onPressed: _submitting ? null : _submitReport,
                      style: FilledButton.styleFrom(
                        backgroundColor: _reportBlue,
                        minimumSize: const Size(220, 50),
                        shape: const StadiumBorder(),
                      ),
                      child: _submitting
                          ? const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Text('Mengirim...'),
                              ],
                            )
                          : Text(
                              _submittedSuccessfully
                                  ? 'Lihat Konfirmasi'
                                  : 'Kirim Laporan',
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
        if (constraints.maxWidth < 900) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [progress, const SizedBox(height: 18), panel],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 260, child: progress),
              const SizedBox(width: 24),
              Expanded(child: panel),
            ],
          ),
        );
      },
    ),
  );
}

class ReportSuccessPage extends StatelessWidget {
  const ReportSuccessPage({
    required this.result,
    this.openReportStatus,
    super.key,
  });

  final ReportSubmissionResult result;
  final ReportStatusOpener? openReportStatus;

  void _goLanding(BuildContext context) =>
      Navigator.of(context).popUntil((route) => route.isFirst);

  void _goHome(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const HomePage()),
      (route) => route.isFirst,
    );
  }

  void _viewStatus(BuildContext context) {
    final openStatus = openReportStatus;
    if (openStatus != null && !result.isSimulation) {
      openStatus(context, result.reportId);
      return;
    }
    Navigator.of(context)
        .pushNamed('/report/status', arguments: result.reportId);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _reportCanvas,
    body: Column(
      children: [
        ReportNavbar(
          activeMenu: 'Riwayat',
          onLogoTap: () => _goLanding(context),
          onHomeTap: () => _goHome(context),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => HomeFooterScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: constraints.maxWidth < 600 ? 16 : 32,
                vertical: 24,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(
                      constraints.maxWidth < 600 ? 24 : 40,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xFFDCE5EF)),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: _confirmationContent(context),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _confirmationContent(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 128,
        height: 128,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFE5F2FF),
          border: Border.all(color: const Color(0xFF1685E8), width: 4),
        ),
        alignment: Alignment.center,
        child: Container(
          width: 82,
          height: 82,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF1C9D45),
          ),
          child: const Icon(Icons.check_rounded, color: Colors.white, size: 56),
        ),
      ),
      const SizedBox(height: 22),
      const Text(
        'Laporan Berhasil Terkirim',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: _reportNavy,
          fontSize: 25,
          height: 1.2,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 14),
      Text(
        result.isSimulation
            ? 'Simulasi berhasil dibuat. Data laporan ini belum dikirim atau tersimpan di server.'
            : 'Terima kasih. Laporan Anda akan segera diverifikasi oleh petugas.',
        textAlign: TextAlign.center,
        style: const TextStyle(color: _reportMuted, fontSize: 14, height: 1.6),
      ),
      const SizedBox(height: 28),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 338),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFE5F0FC),
            border: Border.all(color: const Color(0xFFC7DDF7)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              const Text(
                'Nomor Laporan',
                style: TextStyle(color: _reportMuted, fontSize: 14),
              ),
              const SizedBox(height: 8),
              SelectableText(
                result.reportNumber,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _reportNavy,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
      if (result.isSimulation) ...[
        const SizedBox(height: 12),
        Container(
          constraints: const BoxConstraints(maxWidth: 338),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF4D8),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.info_outline, color: Color(0xFF805500), size: 18),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'NOMOR SIMULASI · Belum tersimpan di server',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF805500),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 32),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 338),
        child: SizedBox(
          width: double.infinity,
          height: 60,
          child: FilledButton(
            onPressed: () => _viewStatus(context),
            style: FilledButton.styleFrom(
              backgroundColor: _reportBlue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Lihat Status Laporan'),
          ),
        ),
      ),
      const SizedBox(height: 14),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 338),
        child: SizedBox(
          width: double.infinity,
          height: 60,
          child: OutlinedButton(
            onPressed: () => _goHome(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: _reportBlue,
              side: const BorderSide(color: _reportBlue, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Kembali ke Beranda'),
          ),
        ),
      ),
    ],
  );
}
