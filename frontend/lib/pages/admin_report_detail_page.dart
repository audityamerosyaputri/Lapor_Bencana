import 'package:flutter/material.dart';

import '../models/admin_report_detail.dart';
import '../services/admin_reports_repository.dart';
import '../services/admin_session.dart';
import '../widgets/admin_osm_map.dart';
import '../widgets/admin_sidebar.dart';
import '../widgets/admin_notification_bell.dart';

class AdminReportDetailPage extends StatefulWidget {
  const AdminReportDetailPage({
    required this.reportId,
    required this.session,
    super.key,
  });

  final int reportId;
  final AdminSession session;

  @override
  State<AdminReportDetailPage> createState() => _AdminReportDetailPageState();
}

class _AdminReportDetailPageState extends State<AdminReportDetailPage> {
  final _repository = AdminReportsRepository();
  late Future<AdminReportDetail> _detailFuture;
  late Future<List<ReportStatusHistory>> _statusHistoryFuture;
  String? _updatingStatus;
  bool _savingPriority = false;

  @override
  void initState() {
    super.initState();
    _detailFuture = _loadDetail();
    _statusHistoryFuture = _loadStatusHistory();
  }

  Future<AdminReportDetail> _loadDetail() {
    final token = widget.session.token;
    if (token == null) {
      return Future.error(const FormatException('Sesi Admin tidak tersedia.'));
    }
    return _repository.fetchReportDetail(
      token: token,
      reportId: widget.reportId,
    );
  }

  Future<List<ReportStatusHistory>> _loadStatusHistory() {
    final token = widget.session.token;
    if (token == null) {
      return Future.error(const FormatException('Sesi Admin tidak tersedia.'));
    }
    return _repository.fetchReportStatuses(
      token: token,
      reportId: widget.reportId,
    );
  }

  Future<void> _reload() async {
    final future = _loadDetail();
    setState(() => _detailFuture = future);
    try {
      await future;
    } catch (_) {
      // FutureBuilder presents the load error in the page.
    }
  }

  void _reloadStatusHistory() {
    setState(() => _statusHistoryFuture = _loadStatusHistory());
  }

  Future<void> _savePriority(String priority) async {
    if (_savingPriority) return;
    setState(() => _savingPriority = true);
    try {
      final token = widget.session.token;
      if (token == null) {
        throw const FormatException('Sesi Admin tidak tersedia.');
      }
      await _repository.updateReportPriority(
        token: token,
        reportId: widget.reportId,
        priority: priority,
      );
      final future = _loadDetail();
      setState(() => _detailFuture = future);
      await future;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Prioritas berhasil diubah ke ${_priorityLabel(priority)}.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Perubahan prioritas gagal: $error')),
      );
    } finally {
      if (mounted) setState(() => _savingPriority = false);
    }
  }

  Future<void> _requestStatusChange(String status) async {
    final noteController = TextEditingController();
    String? note;
    try {
      note = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          String? validationError;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(_statusConfirmationTitle(status)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_statusConfirmationMessage(status)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    maxLength: 2000,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: status == 'ditolak'
                          ? 'Alasan penolakan'
                          : 'Catatan (opsional)',
                      errorText: validationError,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () {
                    final value = noteController.text.trim();
                    if (status == 'ditolak' && value.isEmpty) {
                      setDialogState(
                        () => validationError = 'Alasan penolakan wajib diisi.',
                      );
                      return;
                    }
                    Navigator.of(dialogContext).pop(value);
                  },
                  child: Text(_statusConfirmationButton(status)),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      noteController.dispose();
    }
    if (note == null || !mounted) return;

    setState(() => _updatingStatus = status);
    try {
      final token = widget.session.token;
      if (token == null) {
        throw const FormatException('Sesi Admin tidak tersedia.');
      }
      await _repository.updateReportStatus(
        token: token,
        reportId: widget.reportId,
        status: status,
        note: note,
      );
      await _reload();
      _reloadStatusHistory();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Status laporan berhasil diubah ke ${_statusLabel(status)}.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Perubahan status gagal: $error')));
    } finally {
      if (mounted) setState(() => _updatingStatus = null);
    }
  }

  Future<void> _logout() async {
    await widget.session.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  void _backToReports() {
    Navigator.of(context).pushNamedAndRemoveUntil('/reports', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Scaffold(
        body: Row(
          children: [
            AdminSidebar(
              compact: constraints.maxWidth < 1120,
              selectedItem: 'reports',
              onLogout: _logout,
            ),
            Expanded(
              child: Column(
                children: [
                  _DetailTopBar(session: widget.session, onLogout: _logout),
                  Expanded(
                    child: FutureBuilder<AdminReportDetail>(
                      future: _detailFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const _DetailLoading();
                        }
                        if (snapshot.hasError) {
                          return _DetailError(
                            message: snapshot.error.toString(),
                            onRetry: _reload,
                            onBack: _backToReports,
                          );
                        }
                        final detail = snapshot.data;
                        if (detail == null) {
                          return _DetailError(
                            message: 'Data detail laporan tidak tersedia.',
                            onRetry: _reload,
                            onBack: _backToReports,
                          );
                        }
                        return _DetailContent(
                          detail: detail,
                          onBack: _backToReports,
                          onStatusChange: _requestStatusChange,
                          updatingStatus: _updatingStatus,
                          statusHistory: _statusHistoryFuture,
                          onRetryStatusHistory: _reloadStatusHistory,
                          savingPriority: _savingPriority,
                          onPriorityChange: _savePriority,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailTopBar extends StatelessWidget {
  const _DetailTopBar({required this.session, required this.onLogout});

  final AdminSession session;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final user = session.user;
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE6EAF0))),
      ),
      child: Row(
        children: [
          Text(
            'Detail Laporan',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Spacer(),
          if (user != null) ...[
            CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFFEAF3FB),
              child: Text(
                user.name.isEmpty
                    ? 'A'
                    : user.name.substring(0, 1).toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF1769AA),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  user.email,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF667085),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
          ],
          AdminNotificationBell(session: session),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Logout',
            onPressed: onLogout,
            icon: const Icon(Icons.logout, size: 20),
          ),
        ],
      ),
    );
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({
    required this.detail,
    required this.onBack,
    required this.onStatusChange,
    required this.updatingStatus,
    required this.statusHistory,
    required this.onRetryStatusHistory,
    required this.savingPriority,
    required this.onPriorityChange,
  });

  final AdminReportDetail detail;
  final VoidCallback onBack;
  final ValueChanged<String> onStatusChange;
  final String? updatingStatus;
  final Future<List<ReportStatusHistory>> statusHistory;
  final VoidCallback onRetryStatusHistory;
  final bool savingPriority;
  final ValueChanged<String> onPriorityChange;

  @override
  Widget build(BuildContext context) {
    final report = detail.report;
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 1000;
        final left = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _IncidentInformation(
              detail: detail,
              savingPriority: savingPriority,
              onPriorityChange: onPriorityChange,
            ),
            const SizedBox(height: 16),
            _VictimInformation(detail: detail),
            const SizedBox(height: 16),
            _VulnerableGroups(detail: detail),
            const SizedBox(height: 16),
            _AidNeeds(detail: detail),
            const SizedBox(height: 16),
            _DescriptionCard(detail: detail),
            const SizedBox(height: 16),
            _ReportPhotos(photos: detail.photos),
          ],
        );
        final right = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _LocationCard(detail: detail, reportId: report.id),
            const SizedBox(height: 16),
            _ReporterCard(owner: detail.owner),
          ],
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Kembali ke Laporan'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF1769AA),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Detail Laporan',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 18),
              _ReportIdentity(detail: detail),
              const SizedBox(height: 12),
              _ReportStatusTimeline(
                statusHistory: statusHistory,
                currentStatus: report.status,
                onRetry: onRetryStatusHistory,
                updatingStatus: updatingStatus,
                onStatusChange: onStatusChange,
              ),
              const SizedBox(height: 18),
              if (desktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: left),
                    const SizedBox(width: 18),
                    Expanded(flex: 4, child: right),
                  ],
                )
              else ...[
                left,
                const SizedBox(height: 16),
                right,
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ReportIdentity extends StatelessWidget {
  const _ReportIdentity({required this.detail});

  final AdminReportDetail detail;

  @override
  Widget build(BuildContext context) {
    final report = detail.report;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 14,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Nomor Laporan',
                  style: TextStyle(fontSize: 12, color: Color(0xFF667085)),
                ),
                const SizedBox(height: 4),
                Text(
                  report.reportNumber,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: const Color(0xFF1769AA),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (detail.title?.isNotEmpty == true) ...[
                  const SizedBox(height: 5),
                  Text(
                    detail.title!,
                    style: const TextStyle(color: Color(0xFF667085)),
                  ),
                ],
              ],
            ),
            _DetailStatusBadge(status: report.status),
          ],
        ),
      ),
    );
  }
}

String _statusConfirmationTitle(String status) => switch (status) {
  'diverifikasi' => 'Verifikasi laporan?',
  'diproses' => 'Mulai proses laporan?',
  'selesai' => 'Selesaikan laporan?',
  'ditolak' => 'Tolak laporan?',
  _ => 'Ubah status laporan?',
};

String _statusConfirmationMessage(String status) => switch (status) {
  'selesai' =>
    'Laporan akan menjadi status final “selesai” dan tidak dapat diubah lagi.',
  'ditolak' =>
    'Laporan akan ditolak. Masukkan alasan penolakan untuk melanjutkan.',
  _ => 'Status laporan akan diubah menjadi ${_statusLabel(status)}.',
};

String _statusConfirmationButton(String status) => switch (status) {
  'selesai' => 'Ya, Selesaikan',
  'ditolak' => 'Ya, Tolak Laporan',
  'diverifikasi' => 'Ya, Verifikasi',
  'diproses' => 'Ya, Mulai Diproses',
  _ => 'Konfirmasi',
};

class _ReportStatusTimeline extends StatelessWidget {
  const _ReportStatusTimeline({
    required this.statusHistory,
    required this.currentStatus,
    required this.onRetry,
    required this.updatingStatus,
    required this.onStatusChange,
  });

  final Future<List<ReportStatusHistory>> statusHistory;
  final String currentStatus;
  final VoidCallback onRetry;
  final String? updatingStatus;
  final ValueChanged<String> onStatusChange;

  @override
  Widget build(BuildContext context) => _DetailCard(
    title: 'Riwayat Status',
    icon: Icons.timeline_outlined,
    child: FutureBuilder<List<ReportStatusHistory>>(
      future: statusHistory,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        final entries = snapshot.data ?? const <ReportStatusHistory>[];
        const normalStatuses = [
          'menunggu',
          'diverifikasi',
          'diproses',
          'selesai',
        ];
        final canReject =
            currentStatus == 'menunggu' || currentStatus == 'diverifikasi';
        final nextStatus = switch (currentStatus) {
          'menunggu' => 'diverifikasi',
          'diverifikasi' => 'diproses',
          'diproses' => 'selesai',
          _ => null,
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (snapshot.hasError) ...[
              _InlineHistoryMessage(
                icon: Icons.cloud_off_outlined,
                message: 'Riwayat status gagal dimuat.',
                action: TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 17),
                  label: const Text('Coba lagi'),
                ),
              ),
              const SizedBox(height: 12),
            ] else if (entries.isEmpty) ...[
              const _InlineHistoryMessage(
                icon: Icons.history,
                message: 'Belum ada riwayat perubahan status.',
              ),
              const SizedBox(height: 12),
            ],
            for (var index = 0; index < normalStatuses.length; index++)
              _ProgressStatusEntry(
                status: normalStatuses[index],
                entry: _latestEntryFor(entries, normalStatuses[index]),
                completed:
                    _latestEntryFor(entries, normalStatuses[index]) != null,
                isCurrent: normalStatuses[index] == currentStatus,
                isNext:
                    normalStatuses[index] == nextStatus &&
                    updatingStatus == null,
                isLast:
                    index == normalStatuses.length - 1 &&
                    currentStatus != 'ditolak',
                updating: updatingStatus == normalStatuses[index],
                onTap: () => onStatusChange(normalStatuses[index]),
              ),
            if (currentStatus == 'ditolak')
              _RejectedStatusEntry(
                entry: _latestEntryFor(entries, 'ditolak'),
                isLast: true,
              ),
            if (canReject) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: updatingStatus == null
                      ? () => onStatusChange('ditolak')
                      : null,
                  icon: updatingStatus == 'ditolak'
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.block_outlined, size: 18),
                  label: const Text('Tolak Laporan'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFB42318),
                    side: const BorderSide(color: Color(0xFFD92D20)),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}

ReportStatusHistory? _latestEntryFor(
  List<ReportStatusHistory> entries,
  String status,
) {
  for (final entry in entries.reversed) {
    if (entry.status == status) return entry;
  }
  return null;
}

String _progressStatusLabel(String status) => switch (status) {
  'menunggu' => 'Laporan Diterima',
  'diverifikasi' => 'Diverifikasi',
  'diproses' => 'Diproses',
  'selesai' => 'Selesai',
  'ditolak' => 'Ditolak',
  _ => status,
};

class _ProgressStatusEntry extends StatelessWidget {
  const _ProgressStatusEntry({
    required this.status,
    required this.entry,
    required this.completed,
    required this.isCurrent,
    required this.isNext,
    required this.isLast,
    required this.updating,
    required this.onTap,
  });

  final String status;
  final ReportStatusHistory? entry;
  final bool completed;
  final bool isCurrent;
  final bool isNext;
  final bool isLast;
  final bool updating;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isCurrent
        ? const Color(0xFF1769AA)
        : completed
        ? const Color(0xFF159455)
        : const Color(0xFF98A2B3);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 38,
            child: Column(
              children: [
                SizedBox(
                  width: 30,
                  height: 34,
                  child: updating
                      ? const Padding(
                          padding: EdgeInsets.all(7),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Checkbox(
                          value: completed,
                          activeColor: color,
                          onChanged: isNext ? (_) => onTap() : null,
                          visualDensity: VisualDensity.compact,
                        ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(width: 2, color: const Color(0xFFD0D5DD)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: isNext ? onTap : null,
              borderRadius: BorderRadius.circular(9),
              child: Container(
                margin: EdgeInsets.only(bottom: isLast ? 0 : 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isCurrent
                      ? const Color(0xFFF0F7FC)
                      : isNext
                      ? const Color(0xFFF8FBFE)
                      : const Color(0xFFFAFAFB),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isCurrent
                        ? const Color(0xFFB2D7F0)
                        : isNext
                        ? const Color(0xFFB2D7F0)
                        : const Color(0xFFEAECF0),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _progressStatusLabel(status),
                            style: TextStyle(
                              fontWeight: isCurrent
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: isCurrent
                                  ? const Color(0xFF175B91)
                                  : const Color(0xFF344054),
                            ),
                          ),
                        ),
                        if (isCurrent)
                          const Text(
                            'Saat ini',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF1769AA),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    if (completed && entry != null) ...[
                      Text(
                        entry!.createdAt == null
                            ? 'Waktu belum tersedia'
                            : _formatDateTime(entry!.createdAt),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF667085),
                        ),
                      ),
                      if (entry!.changedByName?.trim().isNotEmpty == true) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Diperbarui oleh ${entry!.changedByName}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF667085),
                          ),
                        ),
                      ],
                      if (entry!.note?.trim().isNotEmpty == true) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Catatan: ${entry!.note}',
                          style: const TextStyle(fontSize: 12, height: 1.4),
                        ),
                      ],
                    ] else if (completed)
                      const Text(
                        'Waktu belum tersedia',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF667085),
                        ),
                      )
                    else
                      const Text(
                        'Belum dilakukan',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF667085),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RejectedStatusEntry extends StatelessWidget {
  const _RejectedStatusEntry({required this.entry, required this.isLast});

  final ReportStatusHistory? entry;
  final bool isLast;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 38,
          child: Column(
            children: [
              const SizedBox(
                width: 30,
                height: 34,
                child: Icon(Icons.block_outlined, color: Color(0xFFB42318)),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: const Color(0xFFD0D5DD)),
                ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            margin: EdgeInsets.only(bottom: isLast ? 0 : 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF5F4),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ditolak',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFB42318),
                  ),
                ),
                if (entry?.createdAt != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    _formatDateTime(entry!.createdAt),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF667085),
                    ),
                  ),
                ],
                if (entry?.changedByName?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Diperbarui oleh ${entry!.changedByName}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF667085),
                    ),
                  ),
                ],
                if (entry?.note?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Catatan: ${entry!.note}',
                    style: const TextStyle(fontSize: 12, height: 1.4),
                  ),
                ],
                if (entry == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 5),
                    child: Text(
                      'Detail penolakan belum tersedia.',
                      style: TextStyle(fontSize: 11, color: Color(0xFF667085)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _InlineHistoryMessage extends StatelessWidget {
  const _InlineHistoryMessage({
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF9FAFB),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      children: [
        Icon(icon, size: 20, color: const Color(0xFF98A2B3)),
        const SizedBox(height: 6),
        Text(
          message,
          style: const TextStyle(fontSize: 12, color: Color(0xFF667085)),
        ),
        ?action,
      ],
    ),
  );
}

class _IncidentInformation extends StatelessWidget {
  const _IncidentInformation({
    required this.detail,
    required this.savingPriority,
    required this.onPriorityChange,
  });

  final AdminReportDetail detail;
  final bool savingPriority;
  final ValueChanged<String> onPriorityChange;

  @override
  Widget build(BuildContext context) => _DetailCard(
    title: 'Informasi Kejadian',
    icon: Icons.info_outline,
    child: Column(
      children: [
        _InfoRow(label: 'Kategori Bencana', value: detail.report.categoryName),
        _InfoRow(
          label: 'Tanggal Kejadian',
          value: _formatDateTime(detail.incidentDate),
        ),
        _InfoRow(
          label: 'Tanggal Laporan',
          value: _formatDateTime(detail.report.createdAt),
        ),
        _InfoRow(label: 'Status', value: _statusLabel(detail.report.status)),
        const Divider(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Expanded(
              flex: 4,
              child: Text(
                'Prioritas',
                style: TextStyle(fontSize: 12, color: Color(0xFF667085)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 6,
              child: _PriorityEditor(
                priority: detail.report.priority,
                saving: savingPriority,
                onSave: onPriorityChange,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _PriorityEditor extends StatefulWidget {
  const _PriorityEditor({
    required this.priority,
    required this.saving,
    required this.onSave,
  });

  final String? priority;
  final bool saving;
  final ValueChanged<String> onSave;

  @override
  State<_PriorityEditor> createState() => _PriorityEditorState();
}

class _PriorityEditorState extends State<_PriorityEditor> {
  late String _selected = _priorityOption(widget.priority);

  @override
  void didUpdateWidget(covariant _PriorityEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.priority != widget.priority) {
      _selected = _priorityOption(widget.priority);
    }
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      SizedBox(
        width: 140,
        child: DropdownButtonFormField<String>(
          key: ValueKey(widget.priority),
          initialValue: _selected,
          isExpanded: true,
          decoration: const InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(
              value: _unsetPriority,
              child: Text('Belum ditetapkan'),
            ),
            DropdownMenuItem(value: 'rendah', child: Text('Rendah')),
            DropdownMenuItem(value: 'sedang', child: Text('Sedang')),
            DropdownMenuItem(value: 'tinggi', child: Text('Tinggi')),
            DropdownMenuItem(value: 'kritis', child: Text('Kritis')),
          ],
          onChanged: widget.saving
              ? null
              : (value) => setState(() => _selected = value ?? _selected),
        ),
      ),
      FilledButton(
        onPressed:
            widget.saving ||
                !_validPriority(_selected) ||
                _selected == _priorityOption(widget.priority)
            ? null
            : () => widget.onSave(_selected),
        child: widget.saving
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Simpan'),
      ),
    ],
  );
}

const _unsetPriority = '__belum_ditetapkan__';

String _priorityOption(String? priority) =>
    _validPriority(priority) ? priority! : _unsetPriority;

bool _validPriority(String? priority) =>
    const {'rendah', 'sedang', 'tinggi', 'kritis'}.contains(priority);

String _priorityLabel(String priority) => switch (priority) {
  'rendah' => 'Rendah',
  'sedang' => 'Sedang',
  'tinggi' => 'Tinggi',
  'kritis' => 'Kritis',
  _ => priority,
};

class _VictimInformation extends StatelessWidget {
  const _VictimInformation({required this.detail});

  final AdminReportDetail detail;

  @override
  Widget build(BuildContext context) => _DetailCard(
    title: 'Data Korban dan Kondisi',
    icon: Icons.groups_outlined,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _InfoRow(
          label: 'Jumlah Terdampak / Korban',
          value: detail.report.victimCount == null
              ? '-'
              : '${detail.report.victimCount} orang',
        ),
        if (detail.legacyVictimCondition?.isNotEmpty == true)
          _InfoRow(
            label: 'Kondisi Ringkas',
            value: detail.legacyVictimCondition!,
          ),
        if (detail.victimConditions.isNotEmpty) ...[
          const Divider(height: 24),
          const _SectionCaption('Rincian Kondisi'),
          const SizedBox(height: 10),
          for (final item in detail.victimConditions)
            _InfoRow(
              label: _conditionLabel(item.condition),
              value: item.count == null ? '-' : '${item.count} orang',
            ),
        ] else
          const _EmptyNote('Rincian kondisi korban tidak tersedia.'),
      ],
    ),
  );
}

class _VulnerableGroups extends StatelessWidget {
  const _VulnerableGroups({required this.detail});

  final AdminReportDetail detail;

  @override
  Widget build(BuildContext context) => _DetailCard(
    title: 'Kelompok Rentan',
    icon: Icons.accessibility_new_outlined,
    child: detail.vulnerableGroups.isEmpty
        ? const _EmptyNote('Data kelompok rentan tidak tersedia.')
        : Column(
            children: [
              for (final item in detail.vulnerableGroups)
                _InfoRow(
                  label: _groupLabel(item.group),
                  value: item.count == null ? '-' : '${item.count} orang',
                ),
            ],
          ),
  );
}

class _AidNeeds extends StatelessWidget {
  const _AidNeeds({required this.detail});

  final AdminReportDetail detail;

  @override
  Widget build(BuildContext context) => _DetailCard(
    title: 'Kebutuhan Bantuan',
    icon: Icons.inventory_2_outlined,
    child: detail.needs.isEmpty
        ? const _EmptyNote('Tidak ada data kebutuhan bantuan.')
        : Column(
            children: [
              for (final item in detail.needs)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.checklist_outlined,
                        size: 18,
                        color: Color(0xFF1769AA),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.itemName?.isNotEmpty == true
                                  ? item.itemName!
                                  : '-',
                            ),
                            if (item.description?.isNotEmpty == true)
                              Text(
                                item.description!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF667085),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(_needQuantity(item)),
                      if (item.status?.isNotEmpty == true) ...[
                        const SizedBox(width: 8),
                        Text(
                          _statusLabel(item.status!),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF667085),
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

class _DescriptionCard extends StatelessWidget {
  const _DescriptionCard({required this.detail});

  final AdminReportDetail detail;

  @override
  Widget build(BuildContext context) => _DetailCard(
    title: 'Keterangan Laporan',
    icon: Icons.notes_outlined,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (detail.description?.isNotEmpty == true)
          Text(detail.description!, style: const TextStyle(height: 1.5))
        else
          const _EmptyNote('Deskripsi tidak tersedia.'),
        if (detail.additionalNotes?.isNotEmpty == true) ...[
          const Divider(height: 24),
          const _SectionCaption('Catatan Tambahan'),
          const SizedBox(height: 6),
          Text(detail.additionalNotes!, style: const TextStyle(height: 1.5)),
        ],
      ],
    ),
  );
}

class _ReportPhotos extends StatelessWidget {
  const _ReportPhotos({required this.photos});

  final List<ReportPhoto> photos;

  @override
  Widget build(BuildContext context) => _DetailCard(
    title: 'Foto Laporan',
    icon: Icons.photo_library_outlined,
    child: photos.isEmpty
        ? const _EmptyNote('Tidak ada foto pada laporan ini.')
        : LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 620 ? 3 : 2;
              final gap = 10.0;
              final width =
                  (constraints.maxWidth - (columns - 1) * gap) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final photo in photos)
                    SizedBox(
                      width: width,
                      child: _PhotoTile(photo: photo),
                    ),
                ],
              );
            },
          ),
  );
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.photo});

  final ReportPhoto photo;

  @override
  Widget build(BuildContext context) {
    final photoUrl = photo.url;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 1.45,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: photoUrl == null || photoUrl.isEmpty
                ? const _PhotoUnavailable()
                : Image.network(
                    photoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const _PhotoUnavailable(),
                  ),
          ),
        ),
        if (photo.originalName?.isNotEmpty == true) ...[
          const SizedBox(height: 5),
          Text(
            photo.originalName!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: Color(0xFF667085)),
          ),
        ],
      ],
    );
  }
}

class _PhotoUnavailable extends StatelessWidget {
  const _PhotoUnavailable();

  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xFFF2F4F7),
    child: const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.broken_image_outlined, color: Color(0xFF98A2B3), size: 28),
          SizedBox(height: 5),
          Text(
            'Foto tidak dapat dimuat',
            style: TextStyle(fontSize: 11, color: Color(0xFF667085)),
          ),
        ],
      ),
    ),
  );
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.detail, required this.reportId});

  final AdminReportDetail detail;
  final int reportId;

  @override
  Widget build(BuildContext context) {
    final latitude = detail.latitude;
    final longitude = detail.longitude;
    final hasCoordinates =
        latitude != null &&
        longitude != null &&
        latitude.isFinite &&
        longitude.isFinite;
    return _DetailCard(
      title: 'Lokasi Kejadian',
      icon: Icons.location_on_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            detail.report.locationAddress.isNotEmpty
                ? detail.report.locationAddress
                : '-',
            style: const TextStyle(height: 1.45),
          ),
          const SizedBox(height: 12),
          if (hasCoordinates) ...[
            SizedBox(
              height: 250,
              child: AdminOsmMap(
                latitude: latitude,
                longitude: longitude,
                viewId: reportId.toString(),
              ),
            ),
            const SizedBox(height: 9),
            Text(
              'Koordinat: ${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}',
              style: const TextStyle(fontSize: 11, color: Color(0xFF667085)),
            ),
          ] else
            const _EmptyNote('Koordinat lokasi tidak tersedia.'),
        ],
      ),
    );
  }
}

class _ReporterCard extends StatelessWidget {
  const _ReporterCard({required this.owner});

  final ReportOwner? owner;

  @override
  Widget build(BuildContext context) => _DetailCard(
    title: 'Informasi Pelapor',
    icon: Icons.person_outline,
    child: owner == null
        ? const _EmptyNote('Informasi pelapor tidak tersedia.')
        : Column(
            children: [
              _InfoRow(label: 'Nama', value: _display(owner!.name)),
              _InfoRow(label: 'Email', value: _display(owner!.email)),
              _InfoRow(label: 'Nomor Telepon', value: _display(owner!.phone)),
            ],
          ),
  );
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(19),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: const Color(0xFF1769AA)),
              const SizedBox(width: 9),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF667085)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 6,
          child: Text(
            value,
            style: const TextStyle(fontSize: 12, color: Color(0xFF344054)),
          ),
        ),
      ],
    ),
  );
}

class _SectionCaption extends StatelessWidget {
  const _SectionCaption(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
  );
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Text(
    message,
    style: const TextStyle(fontSize: 12, color: Color(0xFF98A2B3)),
  );
}

class _DetailStatusBadge extends StatelessWidget {
  const _DetailStatusBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = switch (status) {
      'menunggu' => (const Color(0xFFFFF5E6), const Color(0xFF9A5B00)),
      'diverifikasi' => (const Color(0xFFEAF3FB), const Color(0xFF1769AA)),
      'diproses' => (const Color(0xFFF0EDFF), const Color(0xFF5543A8)),
      'selesai' => (const Color(0xFFEAF7EF), const Color(0xFF1F7049)),
      'ditolak' => (const Color(0xFFFFEFEE), const Color(0xFFB42318)),
      _ => (const Color(0xFFF0F2F5), const Color(0xFF475467)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(
          color: colors.$2,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _DetailLoading extends StatelessWidget {
  const _DetailLoading();

  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 30, height: 30, child: CircularProgressIndicator()),
        SizedBox(height: 14),
        Text('Memuat detail laporan...'),
      ],
    ),
  );
}

class _DetailError extends StatelessWidget {
  const _DetailError({
    required this.message,
    required this.onRetry,
    required this.onBack,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 500),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_outlined,
                  color: Color(0xFFB42318),
                  size: 34,
                ),
                const SizedBox(height: 12),
                Text(
                  'Detail laporan gagal dimuat',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF667085)),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onBack,
                      icon: const Icon(Icons.arrow_back, size: 18),
                      label: const Text('Kembali ke Laporan'),
                    ),
                    FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

String _display(String? value) =>
    value?.trim().isNotEmpty == true ? value!.trim() : '-';

String _formatDateTime(DateTime? value) {
  if (value == null) return '-';
  final date = value.toLocal();
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$day/$month/${date.year} · $hour:$minute';
}

String _conditionLabel(String value) => switch (value) {
  'baik' => 'Aman / Baik',
  'luka_ringan' => 'Luka Ringan',
  'luka_sedang' => 'Luka Sedang',
  'luka_berat' => 'Luka Berat / Kritis',
  'meninggal' => 'Meninggal',
  'belum_diketahui' => 'Belum Diketahui',
  _ => value,
};

String _groupLabel(String value) => switch (value) {
  'anak_anak' => 'Anak-anak',
  'bayi_balita' => 'Bayi / Balita',
  'lansia' => 'Lansia',
  'disabilitas' => 'Disabilitas',
  'ibu_hamil' => 'Ibu Hamil',
  _ => value,
};

String _needQuantity(ReportAidNeed need) {
  final quantity = need.quantity;
  final unit = need.unit;
  if (quantity == null) return '-';
  return [quantity.toString(), if (unit?.isNotEmpty == true) unit!].join(' ');
}

String _statusLabel(String value) => switch (value) {
  'menunggu' => 'Menunggu Verifikasi',
  'diverifikasi' => 'Diverifikasi',
  'diproses' => 'Diproses',
  'selesai' => 'Selesai',
  'ditolak' => 'Ditolak',
  'dibutuhkan' => 'Dibutuhkan',
  'terpenuhi' => 'Terpenuhi',
  'dibatalkan' => 'Dibatalkan',
  _ => value,
};
