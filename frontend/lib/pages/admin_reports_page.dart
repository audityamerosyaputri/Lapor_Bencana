import 'package:flutter/material.dart';

import '../core/routing/admin_router.dart';
import '../models/admin_report.dart';
import '../models/admin_report_listing.dart';
import '../services/admin_reports_repository.dart';
import '../services/admin_session.dart';
import '../widgets/admin_sidebar.dart';
import '../widgets/admin_notification_bell.dart';

class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({required this.session, super.key});

  final AdminSession session;

  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends State<AdminReportsPage> {
  final _repository = AdminReportsRepository();
  final _searchController = TextEditingController();
  late Future<AdminReportListing> _reportsFuture;
  String _search = '';
  String _status = 'all';
  String _category = 'all';
  String _priority = 'all';
  String _sort = 'recent';
  int _page = 1;

  static const _statuses = <(String, String)>[
    ('all', 'Semua'),
    ('menunggu', 'Menunggu'),
    ('diverifikasi', 'Diverifikasi'),
    ('diproses', 'Diproses'),
    ('selesai', 'Selesai'),
    ('ditolak', 'Ditolak'),
  ];

  @override
  void initState() {
    super.initState();
    _reportsFuture = _loadReports();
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

  void _reload() => setState(() => _reportsFuture = _loadReports());

  Future<void> _logout() async {
    await widget.session.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  void _showDetailPlaceholder(AdminReport report) {
    Navigator.of(context).pushNamed(AdminRoutes.reportDetail(report.id));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Scaffold(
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
                    _ReportsTopBar(session: widget.session, onLogout: _logout),
                    Expanded(
                      child: FutureBuilder<AdminReportListing>(
                        future: _reportsFuture,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const _ReportsLoading();
                          }
                          if (snapshot.hasError) {
                            return _ReportsError(
                              message: snapshot.error.toString(),
                              onRetry: _reload,
                            );
                          }
                          final listing = snapshot.data;
                          if (listing == null) {
                            return _ReportsError(
                              message: 'Data laporan tidak tersedia.',
                              onRetry: _reload,
                            );
                          }
                          return _ReportsContent(
                            listing: listing,
                            searchController: _searchController,
                            search: _search,
                            status: _status,
                            category: _category,
                            priority: _priority,
                            sort: _sort,
                            page: _page,
                            onSearchChanged: (value) => setState(() {
                              _search = value.trim().toLowerCase();
                              _page = 1;
                            }),
                            onStatusChanged: (value) => setState(() {
                              _status = value ?? 'all';
                              _page = 1;
                            }),
                            onCategoryChanged: (value) => setState(() {
                              _category = value ?? 'all';
                              _page = 1;
                            }),
                            onPriorityChanged: (value) => setState(() {
                              _priority = value ?? 'all';
                              _page = 1;
                            }),
                            onSortChanged: (value) => setState(() {
                              _sort = value ?? 'recent';
                              _page = 1;
                            }),
                            onPageChanged: (value) =>
                                setState(() => _page = value),
                            onReload: _reload,
                            onDetail: _showDetailPlaceholder,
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

class _ReportsTopBar extends StatelessWidget {
  const _ReportsTopBar({required this.session, required this.onLogout});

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
          Text('Laporan', style: Theme.of(context).textTheme.titleMedium),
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

class _ReportsContent extends StatelessWidget {
  const _ReportsContent({
    required this.listing,
    required this.searchController,
    required this.search,
    required this.status,
    required this.category,
    required this.priority,
    required this.sort,
    required this.page,
    required this.onSearchChanged,
    required this.onStatusChanged,
    required this.onCategoryChanged,
    required this.onPriorityChanged,
    required this.onSortChanged,
    required this.onPageChanged,
    required this.onReload,
    required this.onDetail,
  });

  final AdminReportListing listing;
  final TextEditingController searchController;
  final String search;
  final String status;
  final String category;
  final String priority;
  final String sort;
  final int page;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onStatusChanged;
  final ValueChanged<String?> onCategoryChanged;
  final ValueChanged<String?> onPriorityChanged;
  final ValueChanged<String?> onSortChanged;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onReload;
  final ValueChanged<AdminReport> onDetail;

  @override
  Widget build(BuildContext context) {
    final categories =
        listing.reports
            .map((report) => report.categoryName)
            .where(
              (name) => name.isNotEmpty && name != 'Kategori tidak tersedia',
            )
            .toSet()
            .toList()
          ..sort();
    final filtered = listing.reports.where((report) {
      final matchesSearch =
          search.isEmpty ||
          report.reportNumber.toLowerCase().contains(search) ||
          report.categoryName.toLowerCase().contains(search) ||
          report.locationAddress.toLowerCase().contains(search);
      final matchesStatus = status == 'all' || report.status == status;
      final matchesCategory =
          category == 'all' || report.categoryName == category;
      final matchesPriority = priority == 'all' || report.priority == priority;
      return matchesSearch &&
          matchesStatus &&
          matchesCategory &&
          matchesPriority;
    }).toList();
    if (sort == 'priority') {
      filtered.sort((a, b) {
        final byPriority = _priorityRank(b.priority)
            .compareTo(_priorityRank(a.priority));
        if (byPriority != 0) return byPriority;
        return (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0));
      });
    }

    final perPage = listing.perPage;
    final hasFilters =
        search.isNotEmpty ||
        status != 'all' ||
        category != 'all' ||
        priority != 'all';
    final pageCount = filtered.isEmpty
        ? 1
        : hasFilters
        ? (filtered.length / perPage).ceil()
        : listing.lastPage;
    final safePage = page.clamp(1, pageCount);
    final startIndex = filtered.isEmpty ? 0 : (safePage - 1) * perPage;
    final endIndex = (startIndex + perPage).clamp(0, filtered.length);
    final visible = filtered.sublist(startIndex, endIndex);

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
                      'Manajemen Laporan',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Tinjau dan pantau laporan bencana yang masuk.',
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
            ],
          ),
          const SizedBox(height: 22),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const Icon(
                    Icons.assignment_outlined,
                    color: Color(0xFF1769AA),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Jumlah total laporan',
                      style: TextStyle(color: Color(0xFF667085)),
                    ),
                  ),
                  Text(
                    '${listing.total}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          _ReportsFilters(
            searchController: searchController,
            status: status,
            category: category,
            priority: priority,
            sort: sort,
            categories: categories,
            onSearchChanged: onSearchChanged,
            onStatusChanged: onStatusChanged,
            onCategoryChanged: onCategoryChanged,
            onPriorityChanged: onPriorityChanged,
            onSortChanged: onSortChanged,
          ),
          const SizedBox(height: 16),
          _ReportsTable(
            reports: visible,
            isEmpty: filtered.isEmpty,
            onDetail: onDetail,
          ),
          if (filtered.isNotEmpty) ...[
            const SizedBox(height: 14),
            _ReportsPagination(
              from: startIndex + 1,
              to: endIndex,
              total: hasFilters ? filtered.length : listing.total,
              page: safePage,
              pageCount: pageCount,
              onPageChanged: onPageChanged,
            ),
          ],
        ],
      ),
    );
  }
}

class _ReportsFilters extends StatelessWidget {
  const _ReportsFilters({
    required this.searchController,
    required this.status,
    required this.category,
    required this.priority,
    required this.sort,
    required this.categories,
    required this.onSearchChanged,
    required this.onStatusChanged,
    required this.onCategoryChanged,
    required this.onPriorityChanged,
    required this.onSortChanged,
  });

  final TextEditingController searchController;
  final String status;
  final String category;
  final String priority;
  final String sort;
  final List<String> categories;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onStatusChanged;
  final ValueChanged<String?> onCategoryChanged;
  final ValueChanged<String?> onPriorityChanged;
  final ValueChanged<String?> onSortChanged;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 1000;
          final singleColumn = constraints.maxWidth < 520;
          final search = TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: const InputDecoration(
              hintText: 'Cari nomor, kategori, atau lokasi',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
          );
          final statusDropdown = DropdownButtonFormField<String>(
            initialValue: status,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Status',
              isDense: true,
            ),
            items: [
              for (final item in _AdminReportsPageState._statuses)
                DropdownMenuItem(value: item.$1, child: Text(item.$2)),
            ],
            onChanged: onStatusChanged,
          );
          final categoryDropdown = DropdownButtonFormField<String>(
            initialValue: category,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Kategori',
              isDense: true,
            ),
            items: [
              const DropdownMenuItem(
                value: 'all',
                child: Text('Semua kategori'),
              ),
              for (final item in categories)
                DropdownMenuItem(
                  value: item,
                  child: Text(item, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: onCategoryChanged,
          );
          final priorityDropdown = DropdownButtonFormField<String>(
            initialValue: priority,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Prioritas',
              isDense: true,
            ),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('Semua Prioritas')),
              DropdownMenuItem(value: 'rendah', child: Text('Rendah')),
              DropdownMenuItem(value: 'sedang', child: Text('Sedang')),
              DropdownMenuItem(value: 'tinggi', child: Text('Tinggi')),
              DropdownMenuItem(value: 'kritis', child: Text('Kritis')),
            ],
            onChanged: onPriorityChanged,
          );
          final sortDropdown = DropdownButtonFormField<String>(
            initialValue: sort,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Urutkan',
              isDense: true,
            ),
            items: const [
              DropdownMenuItem(value: 'recent', child: Text('Terbaru')),
              DropdownMenuItem(
                value: 'priority',
                child: Text('Prioritas tertinggi'),
              ),
            ],
            onChanged: onSortChanged,
          );

          if (stacked) {
            return Column(
              children: [
                search,
                const SizedBox(height: 12),
                if (singleColumn) ...[
                  statusDropdown,
                  const SizedBox(height: 12),
                  categoryDropdown,
                  const SizedBox(height: 12),
                  priorityDropdown,
                  const SizedBox(height: 12),
                  sortDropdown,
                ] else ...[
                  Row(
                    children: [
                      Expanded(child: statusDropdown),
                      const SizedBox(width: 12),
                      Expanded(child: categoryDropdown),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: priorityDropdown),
                      const SizedBox(width: 12),
                      Expanded(child: sortDropdown),
                    ],
                  ),
                ],
              ],
            );
          }
          return Row(
            children: [
              Expanded(flex: 5, child: search),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: statusDropdown),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: categoryDropdown),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: priorityDropdown),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: sortDropdown),
            ],
          );
        },
      ),
    ),
  );
}

class _ReportsTable extends StatelessWidget {
  const _ReportsTable({
    required this.reports,
    required this.isEmpty,
    required this.onDetail,
  });

  final List<AdminReport> reports;
  final bool isEmpty;
  final ValueChanged<AdminReport> onDetail;

  @override
  Widget build(BuildContext context) => Card(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final tableWidth = constraints.maxWidth < 950
            ? 950.0
            : constraints.maxWidth;
        if (isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 52, horizontal: 20),
            child: Center(
              child: Column(
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 36,
                    color: Color(0xFF98A2B3),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Tidak ada laporan yang cocok dengan pencarian atau filter.',
                  ),
                ],
              ),
            ),
          );
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableWidth,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const _ReportHeaderRow(),
                  const Divider(height: 20),
                  for (final report in reports) ...[
                    _ReportDataRow(
                      report: report,
                      onDetail: () => onDetail(report),
                    ),
                    if (report != reports.last) const Divider(height: 1),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _ReportHeaderRow extends StatelessWidget {
  const _ReportHeaderRow();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Expanded(flex: 2, child: _HeaderCell('ID / Nomor Laporan')),
      Expanded(flex: 2, child: _HeaderCell('Kategori')),
      Expanded(flex: 3, child: _HeaderCell('Lokasi')),
      Expanded(flex: 1, child: _HeaderCell('Terdampak')),
      Expanded(flex: 2, child: _HeaderCell('Tanggal')),
      Expanded(flex: 1, child: _HeaderCell('Status')),
      Expanded(flex: 1, child: _HeaderCell('Prioritas')),
      SizedBox(width: 118, child: _HeaderCell('Aksi')),
    ],
  );
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(
      color: Color(0xFF667085),
      fontSize: 11,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _ReportDataRow extends StatelessWidget {
  const _ReportDataRow({required this.report, required this.onDetail});

  final AdminReport report;
  final VoidCallback onDetail;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      children: [
        Expanded(
          flex: 2,
          child: _ReportCell(report.reportNumber, primary: true),
        ),
        Expanded(flex: 2, child: _ReportCell(report.categoryName)),
        Expanded(flex: 3, child: _ReportCell(report.locationAddress)),
        Expanded(
          flex: 1,
          child: _ReportCell(
            report.victimCount == null ? '—' : '${report.victimCount} orang',
          ),
        ),
        Expanded(flex: 2, child: _ReportCell(_formatDate(report.createdAt))),
        Expanded(flex: 1, child: _ReportStatusBadge(status: report.status)),
        Expanded(
          flex: 1,
          child: _ReportPriorityBadge(priority: report.priority),
        ),
        SizedBox(
          width: 118,
          child: TextButton(
            onPressed: onDetail,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text('Lihat Detail', maxLines: 1),
          ),
        ),
      ],
    ),
  );
}

class _ReportCell extends StatelessWidget {
  const _ReportCell(this.value, {this.primary = false});
  final String value;
  final bool primary;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 10),
    child: Text(
      value,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        color: primary ? const Color(0xFF1769AA) : const Color(0xFF344054),
        fontWeight: primary ? FontWeight.w600 : FontWeight.w400,
      ),
    ),
  );
}

class _ReportStatusBadge extends StatelessWidget {
  const _ReportStatusBadge({required this.status});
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
    final label = switch (status) {
      'menunggu' => 'Menunggu',
      'diverifikasi' => 'Diverifikasi',
      'diproses' => 'Diproses',
      'selesai' => 'Selesai',
      'ditolak' => 'Ditolak',
      _ => status,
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
          label,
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

class _ReportPriorityBadge extends StatelessWidget {
  const _ReportPriorityBadge({required this.priority});
  final String? priority;

  @override
  Widget build(BuildContext context) {
    final colors = switch (priority) {
      'rendah' => (const Color(0xFFF0F2F5), const Color(0xFF475467)),
      'sedang' => (const Color(0xFFEAF3FB), const Color(0xFF1769AA)),
      'tinggi' => (const Color(0xFFFFF5E6), const Color(0xFF9A5B00)),
      'kritis' => (const Color(0xFFFFEFEE), const Color(0xFFB42318)),
      _ => (const Color(0xFFF0F2F5), const Color(0xFF667085)),
    };
    final label = switch (priority) {
      'rendah' => 'Rendah',
      'sedang' => 'Sedang',
      'tinggi' => 'Tinggi',
      'kritis' => 'Kritis',
      _ => 'Belum ditetapkan',
    };
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: colors.$1,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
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

class _ReportsPagination extends StatelessWidget {
  const _ReportsPagination({
    required this.from,
    required this.to,
    required this.total,
    required this.page,
    required this.pageCount,
    required this.onPageChanged,
  });

  final int from;
  final int to;
  final int total;
  final int page;
  final int pageCount;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final firstPage = (page - 2).clamp(1, pageCount);
    final lastPage = (firstPage + 4).clamp(1, pageCount);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 10,
      children: [
        Text(
          'Menampilkan $from–$to dari $total laporan',
          style: const TextStyle(fontSize: 12, color: Color(0xFF667085)),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Halaman sebelumnya',
              onPressed: page > 1 ? () => onPageChanged(page - 1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            for (var number = firstPage; number <= lastPage; number++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: number == page
                      ? FilledButton(
                          onPressed: null,
                          style: FilledButton.styleFrom(
                            padding: EdgeInsets.zero,
                          ),
                          child: Text('$number'),
                        )
                      : TextButton(
                          onPressed: () => onPageChanged(number),
                          style: TextButton.styleFrom(padding: EdgeInsets.zero),
                          child: Text('$number'),
                        ),
                ),
              ),
            IconButton(
              tooltip: 'Halaman berikutnya',
              onPressed: page < pageCount
                  ? () => onPageChanged(page + 1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }
}

class _ReportsLoading extends StatelessWidget {
  const _ReportsLoading();

  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 30, height: 30, child: CircularProgressIndicator()),
        SizedBox(height: 14),
        Text('Memuat laporan...'),
      ],
    ),
  );
}

class _ReportsError extends StatelessWidget {
  const _ReportsError({required this.message, required this.onRetry});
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
                  'Laporan gagal dimuat',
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

int _priorityRank(String? priority) => switch (priority) {
  'kritis' => 4,
  'tinggi' => 3,
  'sedang' => 2,
  'rendah' => 1,
  _ => 0,
};
