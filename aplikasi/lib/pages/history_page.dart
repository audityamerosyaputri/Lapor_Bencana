part of '../main.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({
    super.key,
    required this.reports,
    this.onBack,
    this.onViewMap,
    this.isLoading = false,
    this.error,
    this.onRefresh,
  });
  final List<ReportData> reports;
  final VoidCallback? onBack;
  final ValueChanged<ReportData>? onViewMap;
  final bool isLoading;
  final String? error;
  final Future<void> Function()? onRefresh;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  String filter = 'Semua';
  String query = '';
  static const filters = ['Semua', 'Banjir', 'Longsor', 'Gempa'];

  bool _matchesFilter(ReportData report) {
    if (filter == 'Semua') return true;
    return report.kind.toLowerCase().contains(filter.toLowerCase());
  }

  bool _matchesQuery(ReportData report) {
    final value = query.trim().toLowerCase();
    if (value.isEmpty) return true;
    return report.kind.toLowerCase().contains(value) ||
        report.title.toLowerCase().contains(value) ||
        report.location.toLowerCase().contains(value) ||
        report.number.toLowerCase().contains(value) ||
        report.status.toLowerCase().contains(value) ||
        _displayReportStatus(report.status).toLowerCase().contains(value);
  }

  @override
  Widget build(BuildContext context) {
    final reports = widget.reports
        .where((report) => _matchesFilter(report) && _matchesQuery(report))
        .toList();
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 16, 10),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Kembali',
                  onPressed:
                      widget.onBack ??
                      () {
                        if (Navigator.canPop(context)) Navigator.pop(context);
                      },
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 19,
                    color: navy,
                  ),
                ),
                const Expanded(
                  child: Text(
                    'Riwayat Laporan',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: navy,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (value) => setState(() => query = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded, color: muted),
                hintText: 'Cari laporan...',
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: line),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: blue, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final value = filters[index];
                final selected = filter == value;
                return ChoiceChip(
                  label: Text(value),
                  selected: selected,
                  onSelected: (_) => setState(() => filter = value),
                  selectedColor: blue,
                  backgroundColor: Colors.white,
                  side: BorderSide(color: selected ? blue : line),
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          if (widget.isLoading && reports.isNotEmpty)
            const LinearProgressIndicator(minHeight: 2),
          if (widget.error != null && reports.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Text(
                widget.error!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: muted, fontSize: 11),
              ),
            ),
          Expanded(
            child: reports.isEmpty
                ? RefreshIndicator(
                    onRefresh: widget.onRefresh ?? () async {},
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: SizedBox(
                          height: constraints.maxHeight,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: widget.isLoading
                                  ? const CircularProgressIndicator()
                                  : widget.error != null
                                  ? Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          widget.error!,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: muted,
                                            height: 1.4,
                                          ),
                                        ),
                                        if (widget.onRefresh != null)
                                          TextButton(
                                            onPressed: widget.onRefresh,
                                            child: const Text(
                                              'Coba muat ulang',
                                            ),
                                          ),
                                      ],
                                    )
                                  : Text(
                                      query.isEmpty && filter == 'Semua'
                                          ? 'Belum ada laporan.'
                                          : 'Tidak ada laporan yang cocok dengan pencarian atau filter.',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: muted,
                                        height: 1.4,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: widget.onRefresh ?? () async {},
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                      itemCount: reports.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final report = reports[index];
                        return _ReportTile(
                          report: report,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ReportDetailPage(
                                report: report,
                                onViewMap: widget.onViewMap == null
                                    ? null
                                    : () => widget.onViewMap!(report),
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
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.report, required this.onTap});
  final ReportData report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(15),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: line),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            _HistoryPhoto(report: report),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          report.kind,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: navy,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _ReportStatusBadge(status: report.status),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: muted,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          report.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: muted, fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
                  if (report.eventDate.isNotEmpty ||
                      report.eventTime.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: muted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${report.eventDate} ${report.eventTime}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: muted,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    '${report.victims > 0 ? '${report.victims} korban  •  ' : ''}${report.number}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: muted, fontSize: 10.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 5),
            const Icon(Icons.chevron_right_rounded, color: muted, size: 22),
          ],
        ),
      ),
    ),
  );
}

class _HistoryPhoto extends StatelessWidget {
  const _HistoryPhoto({required this.report});
  final ReportData report;

  @override
  Widget build(BuildContext context) {
    final image = report.photos.isNotEmpty
        ? Image.memory(
            report.photos.first,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _placeholder(),
          )
        : report.photoPaths.isNotEmpty
        ? Image(
            image: _reportImageProvider(report.photoPaths.first),
            fit: BoxFit.cover,
            errorBuilder: (_, error, _) => _reportPhotoError(
              report.photoPaths.first,
              error,
              _placeholder(),
            ),
          )
        : null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: SizedBox(width: 74, height: 74, child: image ?? _placeholder()),
    );
  }

  Widget _placeholder() => Container(
    color: paleBlue,
    alignment: Alignment.center,
    child: const Icon(
      Icons.add_photo_alternate_outlined,
      color: blue,
      size: 27,
    ),
  );
}
