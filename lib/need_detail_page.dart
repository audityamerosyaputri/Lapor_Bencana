import 'dart:convert';

import 'package:flutter/material.dart';

import 'widgets/app_asset_icon.dart';

import 'home_page.dart' show HomeFooterScrollView;
import 'map_navigation_utils.dart';
import 'need_map_page.dart';
import 'map/map_models.dart';
import 'map/osm_map_view.dart';
import 'report_flow_page.dart' show ReportDraft, ReportNavbar, ReportStore;

const _detailBlue = Color(0xFF1768C1);
const _detailNavy = Color(0xFF17385D);
const _detailMuted = Color(0xFF8193AA);
const _detailBorder = Color(0xFFDCE5EF);

class NeedDetailPage extends StatelessWidget {
  const NeedDetailPage({
    required this.region,
    this.report,
    this.returnToDisasterMap = false,
    super.key,
  });

  final NeedRegion? region;
  final DisasterMapReport? report;
  final bool returnToDisasterMap;

  void _goHome(BuildContext context) =>
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/home', (route) => route.isFirst);

  void _goMap(BuildContext context) {
    final selected = region;
    if (selected == null) {
      if (returnToDisasterMap) Navigator.of(context).pushNamed('/map');
      return;
    }
    Navigator.of(context).pushNamed(
      returnToDisasterMap ? '/map' : '/needs/map',
      arguments: returnToDisasterMap ? null : selected.id,
    );
  }

  void _openNeedMap(BuildContext context) {
    final selectedReport = report;
    if (selectedReport != null) {
      Navigator.of(context).pushNamed(
        '/needs/map/from-disaster',
        arguments: NeedMapArguments(report: selectedReport),
      );
      return;
    }
    final selectedRegion = region;
    if (selectedRegion != null) {
      Navigator.of(context)
          .pushNamed('/needs/map', arguments: selectedRegion.id);
    }
  }

  Future<void> _openGoogleMaps(
    BuildContext context,
    NeedRegion selected,
  ) async {
    final coordinate = report?.coordinate ?? selected.coordinate;
    if (!hasValidMapCoordinates(coordinate.latitude, coordinate.longitude)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Koordinat lokasi belum tersedia.')),
      );
      return;
    }
    final opened = await openGoogleMapsDirections(
      latitude: coordinate.latitude,
      longitude: coordinate.longitude,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          opened
              ? 'Titik tujuan simulasi. Pastikan lokasi dan rute dengan petugas.'
              : 'Google Maps gagal dibuka. Izinkan pop-up lalu coba lagi.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF3F6FA),
    body: Column(
      children: [
        ReportNavbar(
          activeMenu: 'Peta Bencana',
          onLogoTap: () => _goHome(context),
          onHomeTap: () => _goHome(context),
        ),
        Expanded(
          child: HomeFooterScrollView(
            child: region == null
                ? report == null
                      ? _notFound(context)
                      : _reportWithoutNeeds(context, report!)
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final mobile = constraints.maxWidth < 900;
                      final selected = region!;
                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          mobile ? 18 : 32,
                          20,
                          mobile ? 18 : 32,
                          56,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1360),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _breadcrumb(context, selected),
                                const SizedBox(height: 6),
                                const Text(
                                  'Peta Kebutuhan — Detail Kebutuhan',
                                  style: TextStyle(
                                    color: _detailBlue,
                                    fontSize: 25,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (report != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    '${report!.hazard} · ${report!.location} · ${report!.id}',
                                    style: const TextStyle(color: _detailMuted),
                                  ),
                                ],
                                const SizedBox(height: 28),
                                if (mobile)
                                  Column(
                                    children: [
                                      _regionSummary(context, selected),
                                      const SizedBox(height: 20),
                                      _needCardColumn(context, selected),
                                    ],
                                  )
                                else
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 1,
                                        child: _regionSummary(
                                          context,
                                          selected,
                                        ),
                                      ),
                                      const SizedBox(width: 32),
                                      Expanded(
                                        flex: 1,
                                        child: _needCardColumn(
                                          context,
                                          selected,
                                        ),
                                      ),
                                    ],
                                  ),
                                const SizedBox(height: 20),
                                _simulationNotice(selected),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    ),
  );

  Widget _breadcrumb(BuildContext context, NeedRegion selected) => Wrap(
    children: [
      InkWell(
        onTap: () => _goHome(context),
        child: const Text('Beranda', style: TextStyle(color: _detailMuted)),
      ),
      const Text(' / ', style: TextStyle(color: _detailMuted)),
      InkWell(
        onTap: () => _goMap(context),
        child: Text(
          returnToDisasterMap ? 'Peta Bencana' : 'Peta Kebutuhan',
          style: const TextStyle(color: _detailMuted),
        ),
      ),
      Text(
        ' / ${selected.name}',
        style: const TextStyle(color: _detailNavy, fontWeight: FontWeight.bold),
      ),
    ],
  );

  Widget _regionSummary(BuildContext context, NeedRegion selected) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
        decoration: BoxDecoration(
          color: const Color(0xFFE1EDFC),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFCCDEF6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const AppAssetIcon('common/location', size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    selected.name,
                    style: const TextStyle(
                      color: _detailNavy,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 34, top: 4),
              child: Text(
                selected.address,
                style: const TextStyle(color: _detailMuted),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _stat(
                    '${report?.victimCount ?? selected.affectedPeople}',
                    'Terdampak',
                  ),
                ),
                _statDivider(),
                Expanded(
                  child: _stat('${selected.displacedPeople}', 'Mengungsi'),
                ),
                _statDivider(),
                Expanded(
                  child: _stat(
                    '${selected.emergencyCases}',
                    'Darurat',
                    valueColor: Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      OsmMapView(
        initialCenter: report?.coordinate ?? selected.coordinate,
        initialZoom: 11,
        height: 245,
        borderRadius: 16,
        selectedLocation: report?.coordinate ?? selected.coordinate,
        selectedLocationLabel: report == null
            ? '${selected.name} · titik representatif'
            : '${report!.hazard} · ${report!.location}',
      ),
      const SizedBox(height: 36),
      const Text(
        'Kebutuhan Prioritas',
        style: TextStyle(color: _detailNavy, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 26),
      if (selected.needs.isEmpty)
        _emptyNeed()
      else
        _needCard(selected.needs.first),
      const SizedBox(height: 22),
      OutlinedButton.icon(
        onPressed: () => _openGoogleMaps(context, selected),
        icon: const Icon(Icons.directions_outlined),
        label: const Text('Buka di Google Maps'),
        style: OutlinedButton.styleFrom(foregroundColor: _detailBlue),
      ),
    ],
  );

  Widget _needCardColumn(BuildContext context, NeedRegion selected) => Column(
    children: [
      for (final item in selected.needs.skip(1)) ...[
        _needCard(item),
        const SizedBox(height: 22),
      ],
      if (selected.needs.length <= 1) _emptyNeed(),
      for (final category in [
        NeedCategory.evacuation,
        NeedCategory.clothing,
      ]) ...[_unavailableNeed(category), const SizedBox(height: 22)],
      const SizedBox(height: 22),
      Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'Diperbarui ${selected.updatedAt} oleh ${selected.officer}',
          style: const TextStyle(color: _detailMuted),
        ),
      ),
      const SizedBox(height: 40),
      SizedBox(
        width: double.infinity,
        height: 60,
        child: FilledButton(
          onPressed: () => _openNeedMap(context),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF123E78),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('Lihat Peta'),
        ),
      ),
    ],
  );

  Widget _needCard(NeedItem item) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _detailBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 45,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F0FD),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: AppAssetIcon(item.category.iconAsset, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.category.label,
                      style: const TextStyle(
                        color: _detailNavy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${item.people} orang membutuhkan',
                      style: const TextStyle(color: _detailMuted),
                    ),
                  ],
                ),
              ),
              _urgencyBadge(item.urgency),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: item.fulfilledPercent / 100,
              minHeight: 10,
              backgroundColor: const Color(0xFFE4EAF1),
              color: const Color(0xFF22A447),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Terpenuhi ${item.fulfilledPercent}%',
                style: const TextStyle(
                  color: Color(0xFF16913A),
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                'Sisa ${item.remainingPercent}%',
                style: const TextStyle(color: _detailMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _unavailableNeed(NeedCategory category) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _detailBorder),
    ),
    child: Row(
      children: [
        Container(
          width: 45,
          height: 50,
          decoration: BoxDecoration(
            color: const Color(0xFFE5F0FD),
            borderRadius: BorderRadius.circular(10),
          ),
          child: AppAssetIcon(category.iconAsset, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                category.label,
                style: const TextStyle(
                  color: _detailNavy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Text(
                'Data jumlah dan pemenuhan belum tersedia',
                style: TextStyle(color: _detailMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _urgencyBadge(String urgency) {
    final urgent = urgency == 'Sangat Dibutuhkan';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: urgent ? const Color(0xFFE60000) : const Color(0xFF123E78),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Text(
        '● $urgency',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _stat(String value, String label, {Color valueColor = _detailNavy}) =>
      Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontWeight: FontWeight.w800,
              fontSize: 25,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: _detailMuted, fontSize: 12),
          ),
        ],
      );

  Widget _statDivider() => Container(
    height: 62,
    width: 1,
    color: const Color(0xFFCCDAED),
    margin: const EdgeInsets.symmetric(horizontal: 8),
  );

  Widget _emptyNeed([
    String message = 'Data kebutuhan belum tersedia untuk laporan ini.',
  ]) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _detailBorder),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(message, style: const TextStyle(color: _detailMuted)),
  );

  Widget _simulationNotice(NeedRegion selected) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF5D9),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      selected.isSimulation
          ? 'DATA SIMULASI — Angka mengikuti contoh desain; titik peta hanya representatif dan bukan lokasi kejadian terverifikasi.'
          : 'Data lokasi diperbarui ${selected.updatedAt} oleh ${selected.officer}.',
      style: const TextStyle(color: Color(0xFF795A12), fontSize: 12),
    ),
  );

  Widget _reportWithoutNeeds(BuildContext context, DisasterMapReport selected) {
    final draft = ReportStore.find(selected.id);
    final location = draft?.location ?? selected.location;
    final hazard = draft?.hazard ?? selected.hazard;
    final victimCount = draft?.victimCount?.trim();
    final needs = draft?.needs.toList(growable: false) ?? const <String>[];
    final coordinate = draft?.coordinates == null
        ? selected.coordinate
        : MapCoordinate(
            draft!.coordinates!.latitude,
            draft.coordinates!.longitude,
          );
    final submittedAt = draft?.submissionResult?.submittedAt;
    final mobile = MediaQuery.of(context).size.width < 900;
    final googleMapsButton = OutlinedButton.icon(
      onPressed: () => _openReportGoogleMaps(context, coordinate),
      icon: const Icon(Icons.directions_outlined),
      label: const Text('Buka di Google Maps'),
      style: OutlinedButton.styleFrom(foregroundColor: _detailBlue),
    );
    final overview = _reportOverview(
      location: location,
      hazard: hazard,
      victimCount: victimCount,
      draft: draft,
    );
    final needsColumn = _reportNeedsColumn(
      needs,
      submittedAt,
      onMapTap: () => _openNeedMap(context),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(mobile ? 18 : 24, 16, mobile ? 18 : 24, 56),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _reportBreadcrumb(context),
              const SizedBox(height: 6),
              const Text(
                'Peta Kebutuhan — Detail Kebutuhan',
                style: TextStyle(
                  color: _detailBlue,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 24),
              if (mobile)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _reportMapPanel(coordinate, location, hazard),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: googleMapsButton,
                    ),
                    const SizedBox(height: 22),
                    overview,
                    const SizedBox(height: 20),
                    needsColumn,
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _reportMapPanel(coordinate, location, hazard),
                          const SizedBox(height: 12),
                          googleMapsButton,
                        ],
                      ),
                    ),
                    const SizedBox(width: 32),
                    Expanded(
                      flex: 4,
                      child: Column(
                        children: [
                          overview,
                          const SizedBox(height: 18),
                          needsColumn,
                        ],
                      ),
                    ),
                  ],
                ),
              if (coordinate == null)
                const Padding(
                  padding: EdgeInsets.only(top: 14),
                  child: Text(
                    'Koordinat laporan belum tersedia; peta tidak dapat memusatkan marker.',
                    style: TextStyle(color: _detailMuted, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reportMapPanel(
    MapCoordinate? coordinate,
    String location,
    String hazard,
  ) => ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: coordinate == null
        ? Container(
            height: 520,
            color: const Color(0xFFE5F0FD),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(24),
            child: const Text(
              'Koordinat laporan belum tersedia.',
              style: TextStyle(color: _detailMuted),
            ),
          )
        : OsmMapView(
            initialCenter: coordinate,
            initialZoom: 11,
            height: 520,
            borderRadius: 18,
            selectedLocation: coordinate,
            selectedLocationLabel: '$hazard · $location',
          ),
  );

  Future<void> _openReportGoogleMaps(
    BuildContext context,
    MapCoordinate? coordinate,
  ) async {
    if (coordinate == null ||
        !hasValidMapCoordinates(coordinate.latitude, coordinate.longitude)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Koordinat lokasi belum tersedia.')),
      );
      return;
    }
    final opened = await openGoogleMapsDirections(
      latitude: coordinate.latitude,
      longitude: coordinate.longitude,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          opened
              ? 'Google Maps dibuka menggunakan koordinat laporan terpilih.'
              : 'Google Maps gagal dibuka. Izinkan pop-up lalu coba lagi.',
        ),
      ),
    );
  }

  Widget _reportOverview({
    required String location,
    required String hazard,
    required String? victimCount,
    required ReportDraft? draft,
  }) => Column(
    children: [
      _reportSummary(location, hazard, victimCount),
      if (draft?.victimCondition?.trim().isNotEmpty == true ||
          draft?.additionalNotes.trim().isNotEmpty == true) ...[
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _detailBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (draft?.victimCondition?.trim().isNotEmpty == true)
                Text(
                  'Kondisi korban: ${draft!.victimCondition}',
                  style: const TextStyle(color: _detailNavy),
                ),
              if (draft?.additionalNotes.trim().isNotEmpty == true) ...[
                if (draft?.victimCondition?.trim().isNotEmpty == true)
                  const SizedBox(height: 8),
                Text(
                  draft!.additionalNotes,
                  style: const TextStyle(color: _detailMuted),
                ),
              ],
            ],
          ),
        ),
      ],
      if (draft?.photos.isNotEmpty == true) ...[
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final photo in draft!.photos.take(4)) _reportPhoto(photo),
            ],
          ),
        ),
      ],
    ],
  );

  Widget _reportPhoto(String dataUrl) {
    try {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(
          base64Decode(dataUrl.split(',').last),
          width: 78,
          height: 68,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _unavailablePhoto(),
        ),
      );
    } on FormatException {
      return _unavailablePhoto();
    }
  }

  Widget _unavailablePhoto() => Container(
    width: 78,
    height: 68,
    decoration: BoxDecoration(
      color: const Color(0xFFE5F0FD),
      borderRadius: BorderRadius.circular(10),
    ),
    child: const Icon(Icons.broken_image_outlined, color: _detailMuted),
  );

  Widget _reportBreadcrumb(BuildContext context) => Wrap(
    children: [
      InkWell(
        onTap: () => _goHome(context),
        child: const Text('Beranda', style: TextStyle(color: _detailMuted)),
      ),
      const Text(' / ', style: TextStyle(color: _detailMuted)),
      InkWell(
        onTap: () => Navigator.of(context).pushNamed('/map'),
        child: const Text(
          'Peta Bencana',
          style: TextStyle(color: _detailMuted),
        ),
      ),
      const Text(' / ', style: TextStyle(color: _detailMuted)),
      const Text(
        'Detail Kebutuhan',
        style: TextStyle(color: _detailNavy, fontWeight: FontWeight.bold),
      ),
    ],
  );

  Widget _reportSummary(String location, String hazard, String? victimCount) =>
      Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 225),
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
        decoration: BoxDecoration(
          color: const Color(0xFFE1EDFC),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFCCDEF6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const AppAssetIcon('common/location', size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    location,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _detailNavy,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 34, top: 4),
              child: Text(hazard, style: const TextStyle(color: _detailMuted)),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _stat(
                    victimCount?.isNotEmpty == true ? victimCount! : '—',
                    'Terdampak',
                  ),
                ),
                _statDivider(),
                Expanded(child: _stat('—', 'Mengungsi')),
                _statDivider(),
                Expanded(child: _stat('—', 'Darurat')),
              ],
            ),
          ],
        ),
      );

  Widget _reportNeedsColumn(
    List<String> needs,
    DateTime? submittedAt, {
    required VoidCallback onMapTap,
    bool showEmpty = false,
  }) => Column(
    children: [
      if (needs.isEmpty)
        _emptyNeed(
          showEmpty
              ? 'Belum ada kebutuhan yang dicatat pada laporan ini.'
              : 'Tidak ada kebutuhan lain pada laporan ini.',
        )
      else
        for (final need in needs) ...[
          _reportNeedCard(need),
          const SizedBox(height: 32),
        ],
      const SizedBox(height: 18),
      Align(
        alignment: Alignment.centerLeft,
        child: Text(
          _reportUpdatedLabel(submittedAt),
          style: const TextStyle(color: _detailMuted),
        ),
      ),
      const SizedBox(height: 46),
      SizedBox(
        width: double.infinity,
        height: 60,
        child: FilledButton(
          onPressed: onMapTap,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF123E78),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('Lihat Peta'),
        ),
      ),
    ],
  );

  String _reportUpdatedLabel(DateTime? timestamp) {
    if (timestamp == null) return 'Waktu pembaruan belum tersedia';
    final elapsed = DateTime.now().difference(timestamp.toLocal());
    if (elapsed.inMinutes < 1) return 'Diperbarui baru saja';
    if (elapsed.inHours < 1) {
      return 'Diperbarui ${elapsed.inMinutes} menit lalu';
    }
    if (elapsed.inDays < 1) {
      return 'Diperbarui ${elapsed.inHours} jam lalu';
    }
    return 'Diperbarui ${elapsed.inDays} hari lalu';
  }

  Widget _reportNeedCard(String value) {
    final category = switch (value.trim().toLowerCase()) {
      'air' || 'air bersih' => NeedCategory.water,
      'makanan' => NeedCategory.food,
      'obat-obatan' || 'obat obatan' => NeedCategory.medicine,
      'evakuasi' => NeedCategory.evacuation,
      'pakaian' => NeedCategory.clothing,
      _ => null,
    };
    final label = category?.label ?? value;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _detailBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 45,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F0FD),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: category == null
                    ? const Icon(Icons.help_outline, color: _detailNavy)
                    : AppAssetIcon(category.iconAsset, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: _detailNavy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      'Jumlah kebutuhan belum tersedia',
                      style: TextStyle(color: _detailMuted),
                    ),
                  ],
                ),
              ),
              _unavailableBadge(),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: const LinearProgressIndicator(
              value: 0,
              minHeight: 10,
              backgroundColor: Color(0xFFE4EAF1),
              color: Color(0xFFE4EAF1),
            ),
          ),
          const SizedBox(height: 8),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Data pemenuhan belum tersedia',
              style: TextStyle(color: _detailMuted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _unavailableBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xFFF0F4F8),
      borderRadius: BorderRadius.circular(22),
    ),
    child: const Text(
      'Status belum tersedia',
      style: TextStyle(
        color: _detailMuted,
        fontWeight: FontWeight.bold,
        fontSize: 11,
      ),
    ),
  );
  Widget _notFound(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Data wilayah tidak ditemukan.'),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pushReplacementNamed('/needs/map'),
          child: const Text('Kembali ke Peta Kebutuhan'),
        ),
      ],
    ),
  );
}
