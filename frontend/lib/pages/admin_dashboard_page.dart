import 'package:flutter/material.dart';

import '../core/routing/admin_router.dart';
import '../models/admin_dashboard_data.dart';
import '../models/admin_report.dart';
import '../services/admin_reports_repository.dart';
import '../services/admin_session.dart';
import '../widgets/admin_notification_bell.dart';
import '../widgets/admin_sidebar.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({required this.session, super.key});

  final AdminSession session;

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  final _repository = AdminReportsRepository();
  late Future<AdminDashboardData> _dashboardFuture;

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _loadDashboard();
  }

  Future<AdminDashboardData> _loadDashboard() {
    final token = widget.session.token;
    if (token == null) {
      return Future.error(const FormatException('Sesi Admin tidak tersedia.'));
    }
    return _repository.fetchDashboardData(token);
  }

  void _refresh() {
    setState(() => _dashboardFuture = _loadDashboard());
  }

  Future<void> _logout() async {
    await widget.session.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compactSidebar = constraints.maxWidth < 1120;
        return Scaffold(
          body: Row(
            children: [
              AdminSidebar(
                compact: compactSidebar,
                selectedItem: 'dashboard',
                onLogout: _logout,
              ),
              Expanded(
                child: Column(
                  children: [
                    _TopBar(session: widget.session, onLogout: _logout),
                    Expanded(
                      child: FutureBuilder<AdminDashboardData>(
                        future: _dashboardFuture,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const _LoadingState();
                          }
                          if (snapshot.hasError) {
                            return _ErrorState(
                              message: snapshot.error.toString(),
                              onRetry: _refresh,
                            );
                          }
                          final dashboard = snapshot.data;
                          if (dashboard == null) {
                            return _ErrorState(
                              message: 'Data dashboard tidak tersedia.',
                              onRetry: _refresh,
                            );
                          }
                          return _DashboardContent(
                            data: dashboard,
                            onRefresh: _refresh,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.session, required this.onLogout});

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
          Text('Dashboard', style: Theme.of(context).textTheme.titleMedium),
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

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.data, required this.onRefresh});

  final AdminDashboardData data;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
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
                      'Dashboard',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Pantau dan kelola laporan bencana',
                      style: TextStyle(color: Color(0xFF667085)),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Muat ulang'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _StatisticsGrid(data: data),
          const SizedBox(height: 20),
          _StatusChart(counts: data.statusCounts),
          const SizedBox(height: 20),
          _PriorityReports(reports: data.reports),
          const SizedBox(height: 20),
          _LatestReports(reports: data.latestReports),
        ],
      ),
    );
  }
}

class _PriorityReports extends StatelessWidget {
  const _PriorityReports({required this.reports});

  final List<AdminReport> reports;

  @override
  Widget build(BuildContext context) {
    final criticalCount = reports
        .where((report) => report.priority == 'kritis')
        .length;
    final highCount = reports
        .where((report) => report.priority == 'tinggi')
        .length;
    final prioritized =
        reports
            .where(
              (report) =>
                  report.priority == 'kritis' || report.priority == 'tinggi',
            )
            .toList()
          ..sort((a, b) {
            final priorityOrder = _priorityRank(b.priority)
                .compareTo(_priorityRank(a.priority));
            if (priorityOrder != 0) return priorityOrder;
            return (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
                .compareTo(
                  a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0),
                );
          });
    final visibleReports = prioritized.take(5).toList(growable: false);

    return _Panel(
      title: 'Prioritas Laporan',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _PriorityCount(
                label: 'Kritis',
                count: criticalCount,
                priority: 'kritis',
              ),
              _PriorityCount(
                label: 'Tinggi',
                count: highCount,
                priority: 'tinggi',
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (visibleReports.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.task_alt_outlined,
                      color: Color(0xFF98A2B3),
                      size: 28,
                    ),
                    SizedBox(height: 8),
                    Text('Tidak ada laporan prioritas Kritis atau Tinggi.'),
                  ],
                ),
              ),
            )
          else
            for (var index = 0; index < visibleReports.length; index++) ...[
              _PriorityReportRow(report: visibleReports[index]),
              if (index != visibleReports.length - 1) const Divider(height: 1),
            ],
        ],
      ),
    );
  }
}

class _PriorityCount extends StatelessWidget {
  const _PriorityCount({
    required this.label,
    required this.count,
    required this.priority,
  });

  final String label;
  final int count;
  final String priority;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _PriorityBadge(priority: priority),
      const SizedBox(width: 8),
      Text(
        '$count laporan',
        style: const TextStyle(fontSize: 12, color: Color(0xFF667085)),
      ),
    ],
  );
}

class _PriorityReportRow extends StatelessWidget {
  const _PriorityReportRow({required this.report});

  final AdminReport report;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () =>
        Navigator.of(context).pushNamed(AdminRoutes.reportDetail(report.id)),
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              report.reportNumber,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF1769AA),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              report.categoryName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              report.locationAddress,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Color(0xFF667085)),
            ),
          ),
          _PriorityBadge(priority: report.priority!),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right, size: 18, color: Color(0xFF98A2B3)),
        ],
      ),
    ),
  );
}

class _PriorityBadge extends StatelessWidget {
  const _PriorityBadge({required this.priority});

  final String priority;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, label) = switch (priority) {
      'kritis' => (const Color(0xFFFFEFEE), const Color(0xFFB42318), 'Kritis'),
      _ => (const Color(0xFFFFF5E6), const Color(0xFF9A5B00), 'Tinggi'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

int _priorityRank(String? priority) => switch (priority) {
  'kritis' => 2,
  'tinggi' => 1,
  _ => 0,
};

class _StatisticsGrid extends StatelessWidget {
  const _StatisticsGrid({required this.data});

  final AdminDashboardData data;

  @override
  Widget build(BuildContext context) {
    final items = [
      _StatItem(
        'Total Laporan',
        data.totalReports,
        Icons.description_outlined,
        const Color(0xFF1769AA),
      ),
      _StatItem(
        'Menunggu Verifikasi',
        data.statusCounts['menunggu'] ?? 0,
        Icons.pending_actions_outlined,
        const Color(0xFFCC7A00),
      ),
      _StatItem(
        'Sedang Diproses',
        data.statusCounts['diproses'] ?? 0,
        Icons.sync_outlined,
        const Color(0xFF6554C0),
      ),
      _StatItem(
        'Selesai',
        data.statusCounts['selesai'] ?? 0,
        Icons.check_circle_outline,
        const Color(0xFF25875A),
      ),
      _StatItem(
        'Ditolak',
        data.statusCounts['ditolak'] ?? 0,
        Icons.cancel_outlined,
        const Color(0xFFC43D3D),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1250
            ? 5
            : constraints.maxWidth >= 760
            ? 3
            : 2;
        final width = (constraints.maxWidth - (columns - 1) * 14) / columns;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: _StatCard(item: item),
              ),
          ],
        );
      },
    );
  }
}

class _StatItem {
  const _StatItem(this.label, this.value, this.icon, this.color);
  final String label;
  final int value;
  final IconData icon;
  final Color color;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.item});
  final _StatItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: item.color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(item.icon, color: item.color, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF667085),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item.value.toString(),
                    style: const TextStyle(
                      fontSize: 22,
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
}

class _StatusChart extends StatelessWidget {
  const _StatusChart({required this.counts});

  final Map<String, int> counts;

  static const _statusInfo = <String, (String, Color)>{
    'menunggu': ('Menunggu', Color(0xFFCC7A00)),
    'diverifikasi': ('Diverifikasi', Color(0xFF1769AA)),
    'diproses': ('Diproses', Color(0xFF6554C0)),
    'selesai': ('Selesai', Color(0xFF25875A)),
    'ditolak': ('Ditolak', Color(0xFFC43D3D)),
  };

  @override
  Widget build(BuildContext context) {
    final maxCount = counts.values.fold<int>(
      0,
      (max, value) => value > max ? value : max,
    );
    return _Panel(
      title: 'Laporan berdasarkan Status',
      child: Column(
        children: [
          for (final entry in _statusInfo.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 118,
                    child: Text(
                      entry.value.$1,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        minHeight: 9,
                        value: maxCount == 0
                            ? 0
                            : (counts[entry.key] ?? 0) / maxCount,
                        color: entry.value.$2,
                        backgroundColor: const Color(0xFFF0F2F5),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text(
                      '${counts[entry.key] ?? 0}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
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

class _LatestReports extends StatelessWidget {
  const _LatestReports({required this.reports});

  final List<AdminReport> reports;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Laporan Terbaru',
      child: reports.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Text('Belum ada laporan.'),
            )
          : Column(
              children: [
                const _ReportTableHeader(),
                const Divider(height: 20),
                for (final report in reports) ...[
                  _ReportTableRow(report: report),
                  if (report != reports.last) const Divider(height: 1),
                ],
              ],
            ),
    );
  }
}

class _ReportTableHeader extends StatelessWidget {
  const _ReportTableHeader();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Expanded(flex: 2, child: _TableLabel('Nomor Laporan')),
      Expanded(flex: 2, child: _TableLabel('Kategori')),
      Expanded(flex: 4, child: _TableLabel('Lokasi')),
      Expanded(flex: 2, child: _TableLabel('Tanggal')),
      Expanded(flex: 2, child: _TableLabel('Status')),
    ],
  );
}

class _TableLabel extends StatelessWidget {
  const _TableLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(
      color: Color(0xFF667085),
      fontSize: 11,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _ReportTableRow extends StatelessWidget {
  const _ReportTableRow({required this.report});
  final AdminReport report;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 13),
    child: Row(
      children: [
        Expanded(
          flex: 2,
          child: _CellText(report.reportNumber, emphasized: true),
        ),
        Expanded(flex: 2, child: _CellText(report.categoryName)),
        Expanded(flex: 4, child: _CellText(report.locationAddress)),
        Expanded(flex: 2, child: _CellText(_formatDate(report.createdAt))),
        Expanded(flex: 2, child: _StatusBadge(status: report.status)),
      ],
    ),
  );
}

class _CellText extends StatelessWidget {
  const _CellText(this.text, {this.emphasized = false});
  final String text;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 10),
    child: Text(
      text,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        color: emphasized ? const Color(0xFF1769AA) : const Color(0xFF344054),
        fontWeight: emphasized ? FontWeight.w600 : FontWeight.w400,
      ),
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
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
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: colors.$1,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          _statusLabel(status),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: colors.$2,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 18),
          child,
        ],
      ),
    ),
  );
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 30, height: 30, child: CircularProgressIndicator()),
        SizedBox(height: 14),
        Text('Memuat data laporan...'),
      ],
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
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
                  'Data dashboard gagal dimuat',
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

String _formatDate(DateTime? date) {
  if (date == null) return '—';
  final local = date.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  return '$day/$month/${local.year}';
}

String _statusLabel(String status) => switch (status) {
  'menunggu' => 'Menunggu Verifikasi',
  'diverifikasi' => 'Diverifikasi',
  'diproses' => 'Diproses',
  'selesai' => 'Selesai',
  'ditolak' => 'Ditolak',
  _ => status,
};
