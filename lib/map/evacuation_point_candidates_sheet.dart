import 'package:flutter/material.dart';

import '../repositories/evacuation_point_candidates_repository.dart';
import '../services/api_client.dart';
import 'evacuation_point_candidate.dart';

const _candidateNavy = Color(0xFF17385D);
const _candidateBlue = Color(0xFF1768C1);
const _candidateMuted = Color(0xFF8193AA);

class EvacuationPointCandidatesSheet extends StatefulWidget {
  const EvacuationPointCandidatesSheet({required this.repository, super.key});

  final EvacuationPointCandidatesRepository repository;

  @override
  State<EvacuationPointCandidatesSheet> createState() =>
      _EvacuationPointCandidatesSheetState();
}

class _EvacuationPointCandidatesSheetState
    extends State<EvacuationPointCandidatesSheet> {
  static const _perPage = 20;

  EvacuationPointCandidatePage? _result;
  String? _type;
  String? _error;
  int _page = 1;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({int? page, String? type, bool changeType = false}) async {
    final requestedPage = page ?? _page;
    final requestedType = changeType ? type : _type;
    setState(() {
      _page = requestedPage;
      _type = requestedType;
      _loading = true;
      _error = null;
    });

    try {
      final result = await widget.repository.fetchCandidates(
        page: requestedPage,
        perPage: _perPage,
        type: requestedType,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _page = result.currentPage;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Data kandidat tidak dapat diproses.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.84,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Kandidat TES/TEA',
                    style: TextStyle(
                      color: _candidateNavy,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E8),
              border: Border.all(color: const Color(0xFFEAD9AA)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: Color(0xFF8A6718), size: 20),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Data kandidat berasal dari dokumen sumber dan belum tentu merupakan lokasi evakuasi aktif. Kandidat tidak ditampilkan sebagai marker peta.',
                    style: TextStyle(color: _candidateNavy, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              children: [
                _typeFilter('Semua', null),
                _typeFilter('TES', 'TES'),
                _typeFilter('TEA', 'TEA'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _buildList()),
          _pagination(),
        ],
      ),
    ),
  );

  Widget _typeFilter(String label, String? value) => FilterChip(
    label: Text(label),
    selected: _type == value,
    onSelected: _loading
        ? null
        : (_) => _load(page: 1, type: value, changeType: true),
  );

  Widget _buildList() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return _stateMessage(
        icon: Icons.cloud_off,
        message: _error!,
        action: OutlinedButton.icon(
          onPressed: () => _load(),
          icon: const Icon(Icons.refresh),
          label: const Text('Coba lagi'),
        ),
      );
    }
    final result = _result;
    if (result == null || result.items.isEmpty) {
      return _stateMessage(
        icon: Icons.location_searching,
        message: 'Tidak ada kandidat pada filter ini.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      itemCount: result.items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 4),
      itemBuilder: (context, index) => _candidateTile(result.items[index]),
    );
  }

  Widget _stateMessage({
    required IconData icon,
    required String message,
    Widget? action,
  }) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _candidateMuted),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 12), action],
        ],
      ),
    ),
  );

  Widget _candidateTile(EvacuationPointCandidate candidate) => Card(
    margin: EdgeInsets.zero,
    elevation: 0,
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: const BorderSide(color: Color(0xFFE4EAF1)),
    ),
    child: ListTile(
      onTap: () => _openDetail(candidate),
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFEAF2FC),
        child: Text(
          candidate.locationType,
          style: const TextStyle(
            color: _candidateBlue,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      title: Text(
        candidate.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: _candidateNavy,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [
                if (candidate.sourceCode != null)
                  'Kode ${candidate.sourceCode}',
                if (candidate.sector != null) 'Sektor ${candidate.sector}',
                if (candidate.zone != null) 'Zona ${candidate.zone}',
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _candidateMuted, fontSize: 12),
            ),
            Text(
              'Koordinat: ${candidate.coordinateVerificationStatus.replaceAll('_', ' ')} · '
              'Data: ${candidate.dataVerificationStatus.replaceAll('_', ' ')}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _candidateMuted, fontSize: 12),
            ),
            Text(
              [
                'Operasional: ${candidate.operationalStatus.replaceAll('_', ' ')}',
                if (candidate.recommendedCapacity != null)
                  'Rekomendasi ${candidate.recommendedCapacity} orang',
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _candidateMuted, fontSize: 12),
            ),
          ],
        ),
      ),
      trailing: const Icon(Icons.chevron_right, color: _candidateMuted),
    ),
  );

  Widget _pagination() {
    final result = _result;
    if (_loading || result == null || result.total == 0) {
      return const SizedBox(height: 12);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        children: [
          Text(
            'Halaman ${result.currentPage}/${result.lastPage} · ${result.total} kandidat',
            style: const TextStyle(color: _candidateMuted, fontSize: 12),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Halaman sebelumnya',
            onPressed: _loading || result.currentPage <= 1
                ? null
                : () => _load(page: result.currentPage - 1),
            icon: const Icon(Icons.chevron_left),
          ),
          IconButton(
            tooltip: 'Halaman berikutnya',
            onPressed: _loading || result.currentPage >= result.lastPage
                ? null
                : () => _load(page: result.currentPage + 1),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }

  Future<void> _openDetail(EvacuationPointCandidate candidate) =>
      showDialog<void>(
        context: context,
        builder: (_) => _CandidateDetailDialog(
          repository: widget.repository,
          candidateId: candidate.id,
        ),
      );
}

class _CandidateDetailDialog extends StatefulWidget {
  const _CandidateDetailDialog({
    required this.repository,
    required this.candidateId,
  });

  final EvacuationPointCandidatesRepository repository;
  final int candidateId;

  @override
  State<_CandidateDetailDialog> createState() => _CandidateDetailDialogState();
}

class _CandidateDetailDialogState extends State<_CandidateDetailDialog> {
  late Future<EvacuationPointCandidate> _request;

  @override
  void initState() {
    super.initState();
    _request = widget.repository.fetchCandidate(widget.candidateId);
  }

  void _retry() => setState(
    () => _request = widget.repository.fetchCandidate(widget.candidateId),
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Detail Kandidat Evakuasi'),
    content: SizedBox(
      width: 520,
      child: FutureBuilder<EvacuationPointCandidate>(
        future: _request,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SizedBox(
              height: 100,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  snapshot.error is ApiException
                      ? (snapshot.error! as ApiException).message
                      : 'Detail kandidat tidak dapat dimuat.',
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _retry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ],
            );
          }
          return _detailContent(snapshot.data!);
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
    ],
  );

  Widget _detailContent(
    EvacuationPointCandidate candidate,
  ) => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          candidate.name,
          style: const TextStyle(
            color: _candidateNavy,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        _detailRow('Jenis lokasi', candidate.locationType),
        _detailRow('Kode sumber', candidate.sourceCode ?? 'Belum tersedia'),
        _detailRow(
          'Sektor / zona',
          [
                if (candidate.sector != null) candidate.sector!,
                if (candidate.zone != null) 'Zona ${candidate.zone}',
              ].join(' / ').isEmpty
              ? 'Belum tersedia'
              : [
                  if (candidate.sector != null) candidate.sector!,
                  if (candidate.zone != null) 'Zona ${candidate.zone}',
                ].join(' / '),
        ),
        _detailRow(
          'Status/peruntukan sumber',
          candidate.sourceStatus ?? 'Belum diketahui',
        ),
        _detailRow('Alamat', candidate.address ?? 'Belum tersedia'),
        _detailRow(
          'Koordinat',
          candidate.latitude == null || candidate.longitude == null
              ? 'Koordinat belum diverifikasi.'
              : '${candidate.latitude}, ${candidate.longitude}',
        ),
        _detailRow(
          'Kapasitas rekomendasi',
          candidate.recommendedCapacity == null
              ? 'Belum tersedia'
              : '${candidate.recommendedCapacity} orang (rekomendasi dokumen)',
        ),
        _detailRow(
          'Kapasitas aktual',
          candidate.actualCapacity == null
              ? 'Kapasitas aktual belum tersedia.'
              : '${candidate.actualCapacity} orang',
        ),
        _detailRow(
          'Verifikasi koordinat',
          _statusLabel(candidate.coordinateVerificationStatus),
        ),
        _detailRow(
          'Verifikasi data',
          _statusLabel(candidate.dataVerificationStatus),
        ),
        _detailRow(
          'Status operasional',
          candidate.operationalStatus == 'belum_dikonfirmasi'
              ? 'Status operasional belum dikonfirmasi.'
              : _statusLabel(candidate.operationalStatus),
        ),
        _detailRow(
          'Sumber dokumen',
          candidate.sourceDocument ?? 'Belum tersedia',
        ),
        _detailRow('Halaman sumber', candidate.sourcePage ?? 'Belum tersedia'),
        if (candidate.notes != null) _detailRow('Catatan', candidate.notes!),
      ],
    ),
  );

  Widget _detailRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _candidateMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(color: _candidateNavy, fontSize: 13),
        ),
      ],
    ),
  );

  String _statusLabel(String status) => status.replaceAll('_', ' ');
}
