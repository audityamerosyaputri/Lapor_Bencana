import 'package:flutter/material.dart';

import '../core/theme/admin_theme.dart';
import '../models/admin_report.dart';
import '../models/admin_report_listing.dart';
import '../services/admin_reports_repository.dart';
import '../services/admin_session.dart';
import '../widgets/admin_sidebar.dart';
import '../widgets/admin_notification_bell.dart';

const _aidNeedStatuses = <(String, String)>[
  ('all', 'Semua status'),
  ('dibutuhkan', 'Dibutuhkan'),
  ('diproses', 'Diproses'),
  ('terpenuhi', 'Terpenuhi'),
  ('dibatalkan', 'Dibatalkan'),
];

class AdminAidNeedsPage extends StatefulWidget {
  const AdminAidNeedsPage({required this.session, super.key});

  final AdminSession session;

  @override
  State<AdminAidNeedsPage> createState() => _AdminAidNeedsPageState();
}

class _AdminAidNeedsPageState extends State<AdminAidNeedsPage> {
  final _repository = AdminReportsRepository();
  final _searchController = TextEditingController();
  late Future<AdminReportListing> _listingFuture;
  String _search = '';
  String _status = 'all';
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _listingFuture = _loadReports();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<AdminReportListing> _loadReports() {
    final token = widget.session.token;
    if (token == null) {
      return Future.error(const FormatException('Sesi Admin tidak tersedia.'));
    }
    return _repository.fetchAllReports(token);
  }

  void _reload() => setState(() => _listingFuture = _loadReports());

  Future<void> _logout() async {
    await widget.session.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  Future<void> _openForm({
    required List<AdminReport> reports,
    AdminAidNeed? need,
  }) async {
    final token = widget.session.token;
    if (token == null) {
      _notify('Sesi Admin tidak tersedia.', error: true);
      return;
    }
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _AidNeedFormDialog(reports: reports, need: need, token: token),
    );
    if (saved == true && mounted) {
      _reload();
      _notify(
        need == null
            ? 'Kebutuhan berhasil ditambahkan.'
            : 'Kebutuhan berhasil diperbarui.',
      );
    }
  }

  Future<void> _changeStatus(AdminAidNeed need, String nextStatus) async {
    final reportId = need.reportId;
    final needId = need.id;
    final token = widget.session.token;
    if (reportId == null || needId == null || token == null) {
      _notify(
        'Data kebutuhan tidak lengkap sehingga status tidak dapat diubah.',
        error: true,
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah status kebutuhan?'),
        content: Text(
          'Status kebutuhan akan diubah menjadi “${_statusLabel(nextStatus)}”.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, ubah status'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _repository.updateAidNeedStatus(
        token: token,
        reportId: reportId,
        aidNeedId: needId,
        status: nextStatus,
      );
      if (!mounted) return;
      _reload();
      _notify('Status kebutuhan berhasil diperbarui.');
    } catch (error) {
      if (mounted) _notify('Gagal mengubah status: $error', error: true);
    }
  }

  Future<void> _deleteNeed(AdminAidNeed need) async {
    final reportId = need.reportId;
    final needId = need.id;
    final token = widget.session.token;
    if (reportId == null || needId == null || token == null) {
      _notify(
        'Data kebutuhan tidak lengkap sehingga tidak dapat dihapus.',
        error: true,
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus kebutuhan?'),
        content: Text(
          'Kebutuhan “${_display(need.itemName)}” akan dihapus dari laporan ${_display(need.reportNumber)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _repository.deleteAidNeed(
        token: token,
        reportId: reportId,
        aidNeedId: needId,
      );
      if (!mounted) return;
      _reload();
      _notify('Kebutuhan berhasil dihapus.');
    } catch (error) {
      if (mounted) _notify('Gagal menghapus kebutuhan: $error', error: true);
    }
  }

  void _notify(String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? const Color(0xFFB42318) : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Scaffold(
      body: Row(
        children: [
          AdminSidebar(
            compact: constraints.maxWidth < 1120,
            selectedItem: 'aid-needs',
            onLogout: _logout,
          ),
          Expanded(
            child: Column(
              children: [
                _AidNeedsTopBar(session: widget.session, onLogout: _logout),
                Expanded(
                  child: FutureBuilder<AdminReportListing>(
                    future: _listingFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return _AidNeedsError(
                          message: snapshot.error.toString(),
                          onRetry: _reload,
                        );
                      }
                      final listing = snapshot.data;
                      if (listing == null) {
                        return _AidNeedsError(
                          message: 'Data kebutuhan tidak tersedia.',
                          onRetry: _reload,
                        );
                      }
                      return _AidNeedsContent(
                        reports: listing.reports,
                        searchController: _searchController,
                        search: _search,
                        status: _status,
                        page: _page,
                        onSearch: (value) => setState(() {
                          _search = value.trim().toLowerCase();
                          _page = 1;
                        }),
                        onStatus: (value) => setState(() {
                          _status = value ?? 'all';
                          _page = 1;
                        }),
                        onPage: (value) => setState(() => _page = value),
                        onReload: _reload,
                        onAdd: () => _openForm(reports: listing.reports),
                        onEdit: (need) =>
                            _openForm(reports: listing.reports, need: need),
                        onStatusChange: _changeStatus,
                        onDelete: _deleteNeed,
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

class _AidNeedsTopBar extends StatelessWidget {
  const _AidNeedsTopBar({required this.session, required this.onLogout});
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
            'Kebutuhan Bantuan',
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
                  color: AdminTheme.primary,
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

class _AidNeedsContent extends StatelessWidget {
  const _AidNeedsContent({
    required this.reports,
    required this.searchController,
    required this.search,
    required this.status,
    required this.page,
    required this.onSearch,
    required this.onStatus,
    required this.onPage,
    required this.onReload,
    required this.onAdd,
    required this.onEdit,
    required this.onStatusChange,
    required this.onDelete,
  });

  final List<AdminReport> reports;
  final TextEditingController searchController;
  final String search;
  final String status;
  final int page;
  final ValueChanged<String> onSearch;
  final ValueChanged<String?> onStatus;
  final ValueChanged<int> onPage;
  final VoidCallback onReload;
  final VoidCallback onAdd;
  final ValueChanged<AdminAidNeed> onEdit;
  final void Function(AdminAidNeed, String) onStatusChange;
  final ValueChanged<AdminAidNeed> onDelete;

  @override
  Widget build(BuildContext context) {
    final needs = reports
        .expand((report) => report.needs)
        .toList(growable: false);
    final reportsById = {for (final report in reports) report.id: report};
    final needsByReportId = <int, List<AdminAidNeed>>{};
    for (final need in needs) {
      final reportId = need.reportId;
      if (reportId != null && reportsById.containsKey(reportId)) {
        needsByReportId.putIfAbsent(reportId, () => []).add(need);
      }
    }
    final filteredGroups = <_ReportNeedsGroup>[];
    for (final report in reports) {
      final reportNeeds = needsByReportId[report.id];
      if (reportNeeds == null || reportNeeds.isEmpty) continue;
      final reportMatches =
          search.isEmpty ||
          report.reportNumber.toLowerCase().contains(search) ||
          report.locationAddress.toLowerCase().contains(search);
      final matchingNeeds = reportNeeds
          .where((need) {
            final itemMatches =
                search.isEmpty ||
                (need.itemName ?? '').toLowerCase().contains(search) ||
                (need.description ?? '').toLowerCase().contains(search);
            return (reportMatches || itemMatches) &&
                (status == 'all' || need.status == status);
          })
          .toList(growable: false);
      if (matchingNeeds.isNotEmpty) {
        filteredGroups.add(_ReportNeedsGroup(report, matchingNeeds));
      }
    }
    const pageSize = 6;
    final pageCount = filteredGroups.isEmpty
        ? 1
        : (filteredGroups.length / pageSize).ceil();
    final safePage = page.clamp(1, pageCount);
    final start = (safePage - 1) * pageSize;
    final end = (start + pageSize).clamp(0, filteredGroups.length);
    final visibleGroups = filteredGroups.sublist(start, end);
    final statusCounts = <String, int>{
      for (final key in ['dibutuhkan', 'diproses', 'terpenuhi', 'dibatalkan'])
        key: 0,
    };
    for (final need in needs) {
      if (statusCounts.containsKey(need.status)) {
        statusCounts[need.status!] = statusCounts[need.status]! + 1;
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kebutuhan Bantuan',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Kelola kebutuhan bantuan yang tercatat pada laporan masyarakat.',
                      style: TextStyle(color: Color(0xFF667085)),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: onReload,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Muat ulang'),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: reports.isEmpty ? null : onAdd,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah Kebutuhan'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder: (context, constraints) {
              final cards = <Widget>[
                _StatCard(
                  label: 'Total Kebutuhan',
                  value: needs.length,
                  icon: Icons.inventory_2_outlined,
                  color: AdminTheme.primary,
                ),
                _StatCard(
                  label: 'Dibutuhkan',
                  value: statusCounts['dibutuhkan']!,
                  icon: Icons.pending_actions_outlined,
                  color: const Color(0xFFB54708),
                ),
                _StatCard(
                  label: 'Diproses',
                  value: statusCounts['diproses']!,
                  icon: Icons.sync_outlined,
                  color: const Color(0xFF175CD3),
                ),
                _StatCard(
                  label: 'Terpenuhi',
                  value: statusCounts['terpenuhi']!,
                  icon: Icons.task_alt_outlined,
                  color: const Color(0xFF067647),
                ),
              ];
              final columns = constraints.maxWidth < 700 ? 2 : 4;
              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: columns,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: constraints.maxWidth < 700 ? 2.4 : 2.1,
                children: cards,
              );
            },
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final searchField = TextField(
                    controller: searchController,
                    onChanged: onSearch,
                    decoration: const InputDecoration(
                      hintText: 'Cari kebutuhan, nomor laporan, atau lokasi',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                  );
                  final statusField = DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      isDense: true,
                    ),
                    items: [
                      for (final item in _aidNeedStatuses)
                        DropdownMenuItem(value: item.$1, child: Text(item.$2)),
                    ],
                    onChanged: onStatus,
                  );
                  if (constraints.maxWidth < 690) {
                    return Column(
                      children: [
                        searchField,
                        const SizedBox(height: 12),
                        statusField,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(flex: 4, child: searchField),
                      const SizedBox(width: 12),
                      Expanded(flex: 1, child: statusField),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (filteredGroups.isEmpty)
            const _NeedsEmptyState()
          else
            for (final group in visibleGroups)
              _ReportNeedsCard(
                group: group,
                onEdit: onEdit,
                onStatusChange: onStatusChange,
                onDelete: onDelete,
              ),
          if (filteredGroups.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  'Menampilkan ${start + 1}–$end dari ${filteredGroups.length} laporan',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF667085),
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: safePage > 1 ? () => onPage(safePage - 1) : null,
                  tooltip: 'Halaman sebelumnya',
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  '$safePage / $pageCount',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                IconButton(
                  onPressed: safePage < pageCount
                      ? () => onPage(safePage + 1)
                      : null,
                  tooltip: 'Halaman berikutnya',
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 21, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF667085),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$value',
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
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

class _ReportNeedsGroup {
  const _ReportNeedsGroup(this.report, this.needs);

  final AdminReport report;
  final List<AdminAidNeed> needs;
}

class _NeedsEmptyState extends StatelessWidget {
  const _NeedsEmptyState();

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      child: Center(
        child: Column(
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              size: 38,
              color: Color(0xFF98A2B3),
            ),
            const SizedBox(height: 10),
            Text(
              'Belum ada kebutuhan bantuan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 5),
            const Text(
              'Kebutuhan yang tercatat pada laporan akan tampil di sini.',
              style: TextStyle(color: Color(0xFF667085)),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReportNeedsCard extends StatelessWidget {
  const _ReportNeedsCard({
    required this.group,
    required this.onEdit,
    required this.onStatusChange,
    required this.onDelete,
  });

  final _ReportNeedsGroup group;
  final ValueChanged<AdminAidNeed> onEdit;
  final void Function(AdminAidNeed, String) onStatusChange;
  final ValueChanged<AdminAidNeed> onDelete;

  @override
  Widget build(BuildContext context) {
    final report = group.report;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AdminTheme.primary.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.assignment_outlined,
            color: AdminTheme.primary,
          ),
        ),
        title: Text(
          report.reportNumber,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                report.locationAddress,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF667085)),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  Text(
                    '${report.victimCount?.toString() ?? '-'} orang terdampak',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF667085),
                    ),
                  ),
                  Text(
                    'Status laporan: ${_reportStatusLabel(report.status)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF667085),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        children: [
          const Divider(height: 1),
          LayoutBuilder(
            builder: (context, constraints) {
              final tableWidth = constraints.maxWidth < 760
                  ? 760.0
                  : constraints.maxWidth;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: tableWidth,
                  child: DataTable(
                    headingRowColor: const WidgetStatePropertyAll(
                      Color(0xFFF8FAFC),
                    ),
                    columns: const [
                      DataColumn(label: Text('KEBUTUHAN')),
                      DataColumn(label: Text('JUMLAH')),
                      DataColumn(label: Text('STATUS')),
                      DataColumn(label: Text('AKSI')),
                    ],
                    rows: [
                      for (final need in group.needs)
                        DataRow(
                          cells: [
                            DataCell(
                              SizedBox(
                                width: tableWidth * .38,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _display(need.itemName),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (need.description?.trim().isNotEmpty ==
                                        true)
                                      Text(
                                        need.description!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF667085),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                '${_displayNumber(need.quantity)}${need.unit?.trim().isNotEmpty == true ? ' ${need.unit}' : ''}',
                              ),
                            ),
                            DataCell(_StatusBadge(status: need.status)),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Edit kebutuhan',
                                    onPressed: () => onEdit(need),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    tooltip: 'Ubah status',
                                    enabled: _nextStatuses(need.status)
                                        .isNotEmpty,
                                    onSelected: (value) =>
                                        onStatusChange(need, value),
                                    itemBuilder: (context) => [
                                      for (final value in _nextStatuses(
                                        need.status,
                                      ))
                                        PopupMenuItem(
                                          value: value,
                                          child: Text(
                                            'Ubah ke ${_statusLabel(value)}',
                                          ),
                                        ),
                                    ],
                                    icon: const Icon(Icons.sync_alt, size: 18),
                                  ),
                                  IconButton(
                                    tooltip: 'Hapus kebutuhan',
                                    onPressed: () => onDelete(need),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: Color(0xFFB42318),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String? status;
  @override
  Widget build(BuildContext context) {
    final normalized = status ?? '';
    final color = switch (normalized) {
      'dibutuhkan' => const Color(0xFFB54708),
      'diproses' => const Color(0xFF175CD3),
      'terpenuhi' => const Color(0xFF067647),
      'dibatalkan' => const Color(0xFF667085),
      _ => const Color(0xFF667085),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _statusLabel(normalized),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AidNeedsError extends StatelessWidget {
  const _AidNeedsError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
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
                  'Kebutuhan bantuan gagal dimuat',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF667085)),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _AidNeedFormDialog extends StatefulWidget {
  const _AidNeedFormDialog({
    required this.reports,
    required this.token,
    this.need,
  });
  final List<AdminReport> reports;
  final String token;
  final AdminAidNeed? need;
  @override
  State<_AidNeedFormDialog> createState() => _AidNeedFormDialogState();
}

class _AidNeedFormDialogState extends State<_AidNeedFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _itemName;
  late final TextEditingController _description;
  late final TextEditingController _quantity;
  late final TextEditingController _unit;
  int? _reportId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final need = widget.need;
    _itemName = TextEditingController(text: need?.itemName ?? '');
    _description = TextEditingController(text: need?.description ?? '');
    _quantity = TextEditingController(text: need?.quantity?.toString() ?? '');
    _unit = TextEditingController(text: need?.unit ?? '');
    _reportId =
        need?.reportId ??
        (widget.reports.length == 1 ? widget.reports.first.id : null);
  }

  @override
  void dispose() {
    _itemName.dispose();
    _description.dispose();
    _quantity.dispose();
    _unit.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value?.trim().isNotEmpty == true ? null : 'Bagian ini wajib diisi.';
  String? _quantityValidator(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = num.tryParse(value.trim());
    return parsed == null || parsed < 0
        ? 'Masukkan jumlah nol atau lebih.'
        : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_reportId == null) {
      setState(() => _error = 'Pilih laporan terlebih dahulu.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    String? optional(String value) =>
        value.trim().isEmpty ? null : value.trim();
    final quantity = optional(_quantity.text);
    final payload = <String, dynamic>{
      'item_name': _itemName.text.trim(),
      'description': optional(_description.text),
      'quantity': quantity == null ? null : num.parse(quantity),
      'unit': optional(_unit.text),
    };
    try {
      final repository = AdminReportsRepository();
      if (widget.need == null) {
        await repository.createAidNeed(
          token: widget.token,
          reportId: _reportId!,
          values: payload,
        );
      } else {
        final needId = widget.need!.id;
        if (needId == null) throw StateError('ID kebutuhan tidak tersedia.');
        await repository.updateAidNeed(
          token: widget.token,
          reportId: _reportId!,
          aidNeedId: needId,
          values: payload,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.need == null
                        ? 'Tambah Kebutuhan Bantuan'
                        : 'Edit Kebutuhan Bantuan',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: _saving
                      ? null
                      : () => Navigator.pop(context, false),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: _reportId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Laporan terkait',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        for (final report in widget.reports)
                          DropdownMenuItem(
                            value: report.id,
                            child: Text(
                              '${report.reportNumber} · ${report.locationAddress}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _saving || widget.need != null
                          ? null
                          : (value) => setState(() => _reportId = value),
                      validator: (value) =>
                          value == null ? 'Pilih laporan.' : null,
                    ),
                    const SizedBox(height: 14),
                    _NeedFormField(
                      controller: _itemName,
                      label: 'Nama kebutuhan',
                      validator: _required,
                    ),
                    _NeedFormField(
                      controller: _description,
                      label: 'Deskripsi',
                      maxLines: 3,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _NeedFormField(
                            controller: _quantity,
                            label: 'Jumlah',
                            validator: _quantityValidator,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _NeedFormField(
                            controller: _unit,
                            label: 'Satuan',
                          ),
                        ),
                      ],
                    ),
                    if (_error != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            _error!,
                            style: const TextStyle(color: Color(0xFFB42318)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => Navigator.pop(context, false),
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined, size: 18),
                  label: Text(_saving ? 'Menyimpan...' : 'Simpan'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _NeedFormField extends StatelessWidget {
  const _NeedFormField({
    required this.controller,
    required this.label,
    this.validator,
    this.maxLines = 1,
    this.keyboardType,
  });
  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;
  final int maxLines;
  final TextInputType? keyboardType;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      validator: validator,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    ),
  );
}

List<String> _nextStatuses(String? status) => switch (status) {
  'dibutuhkan' => const ['diproses', 'dibatalkan'],
  'diproses' => const ['terpenuhi', 'dibatalkan'],
  _ => const [],
};

String _statusLabel(String? status) => switch (status) {
  'dibutuhkan' => 'Dibutuhkan',
  'diproses' => 'Diproses',
  'terpenuhi' => 'Terpenuhi',
  'dibatalkan' => 'Dibatalkan',
  _ => 'Tidak diketahui',
};

String _reportStatusLabel(String status) => switch (status) {
  'menunggu' => 'Menunggu Verifikasi',
  'diverifikasi' => 'Diverifikasi',
  'diproses' => 'Diproses',
  'selesai' => 'Selesai',
  'ditolak' => 'Ditolak',
  _ => status,
};

String _display(String? value) =>
    value?.trim().isNotEmpty == true ? value!.trim() : '-';
String _displayNumber(num? value) => value == null ? '-' : value.toString();
