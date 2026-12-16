import 'package:flutter/material.dart';

import '../core/theme/admin_theme.dart';
import '../models/admin_evacuation_point.dart';
import '../models/admin_report.dart';
import '../models/admin_report_listing.dart';
import '../services/admin_evacuation_points_repository.dart';
import '../services/admin_reports_repository.dart';
import '../services/admin_session.dart';
import '../widgets/admin_notification_bell.dart';
import '../widgets/admin_sidebar.dart';

enum _AnalyticsPeriod { days7, days30, months3, year1 }

class AdminAnalyticsPage extends StatefulWidget {
  const AdminAnalyticsPage({required this.session, super.key});

  final AdminSession session;

  @override
  State<AdminAnalyticsPage> createState() => _AdminAnalyticsPageState();
}

class _AdminAnalyticsPageState extends State<AdminAnalyticsPage> {
  final _reportsRepository = AdminReportsRepository();
  final _pointsRepository = AdminEvacuationPointsRepository();
  _AnalyticsPeriod _period = _AnalyticsPeriod.days30;
  late Future<AdminReportListing> _reportsFuture;
  late Future<List<AdminEvacuationPoint>> _pointsFuture;

  @override
  void initState() {
    super.initState();
    _reportsFuture = _loadReports();
    _pointsFuture = _loadPoints();
  }

  Future<AdminReportListing> _loadReports() {
    final token = widget.session.token;
    if (token == null) {
      return Future.error(const FormatException('Sesi Admin tidak tersedia.'));
    }
    return _reportsRepository.fetchAllReports(token);
  }

  Future<List<AdminEvacuationPoint>> _loadPoints() {
    final token = widget.session.token;
    if (token == null) {
      return Future.error(const FormatException('Sesi Admin tidak tersedia.'));
    }
    return _pointsRepository.fetchAllPoints(token);
  }

  void _reload() => setState(() {
    _reportsFuture = _loadReports();
    _pointsFuture = _loadPoints();
  });

  void _reloadReports() => setState(() => _reportsFuture = _loadReports());

  void _reloadPoints() => setState(() => _pointsFuture = _loadPoints());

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
                selectedItem: 'analytics',
                onLogout: _logout,
              ),
              Expanded(
                child: Column(
                  children: [
                    _AnalyticsTopBar(
                      session: widget.session,
                      onLogout: _logout,
                    ),
                    Expanded(
                      child: _AnalyticsContent(
                        reportsFuture: _reportsFuture,
                        pointsFuture: _pointsFuture,
                        period: _period,
                        onPeriodChanged: (period) =>
                            setState(() => _period = period),
                        onRefresh: _reload,
                        onRetryReports: _reloadReports,
                        onRetryPoints: _reloadPoints,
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

class _AnalyticsContent extends StatelessWidget {
  const _AnalyticsContent({
    required this.reportsFuture,
    required this.pointsFuture,
    required this.period,
    required this.onPeriodChanged,
    required this.onRefresh,
    required this.onRetryReports,
    required this.onRetryPoints,
  });

  final Future<AdminReportListing> reportsFuture;
  final Future<List<AdminEvacuationPoint>> pointsFuture;
  final _AnalyticsPeriod period;
  final ValueChanged<_AnalyticsPeriod> onPeriodChanged;
  final VoidCallback onRefresh;
  final VoidCallback onRetryReports;
  final VoidCallback onRetryPoints;

  @override
  Widget build(BuildContext context) => FutureBuilder<AdminReportListing>(
    future: reportsFuture,
    builder: (context, reportSnapshot) =>
        FutureBuilder<List<AdminEvacuationPoint>>(
          future: pointsFuture,
          builder: (context, pointSnapshot) =>
              _buildContent(context, reportSnapshot, pointSnapshot),
        ),
  );

  Widget _buildContent(
    BuildContext context,
    AsyncSnapshot<AdminReportListing> reportSnapshot,
    AsyncSnapshot<List<AdminEvacuationPoint>> pointSnapshot,
  ) {
    final now = DateTime.now();
    final range = _PeriodRange.forPeriod(period, now);
    final allReports = reportSnapshot.data?.reports;
    final reports = (allReports ?? <AdminReport>[])
        .where((report) {
          final createdAt = report.createdAt?.toLocal();
          return createdAt != null &&
              !createdAt.isBefore(range.start) &&
              !createdAt.isAfter(now);
        })
        .toList(growable: false);
    final totalVictims = reports
        .where((report) => report.victimCount != null)
        .fold<int>(0, (total, report) => total + report.victimCount!);
    final missingVictimCount = reports
        .where((report) => report.victimCount == null)
        .length;
    final urgentReports = reports
        .where(
          (report) =>
              report.priority == 'kritis' || report.priority == 'tinggi',
        )
        .length;
    final conditions = <String, int>{};
    for (final report in reports) {
      for (final condition in report.victimConditions) {
        final name = condition.condition;
        final count = condition.count;
        if (name != null && count != null) {
          conditions.update(
            name,
            (value) => value + count,
            ifAbsent: () => count,
          );
        }
      }
    }
    final categories = _countBy(reports, (report) => report.categoryName);
    final statuses = _countBy(reports, (report) => report.status);
    final priorities = _countBy(
      reports,
      (report) => report.priority ?? 'Belum ditetapkan',
    );
    final trend = _buildTrend(reports, range, now);
    final needs = reports
        .expand((report) => report.needs)
        .toList(growable: false);
    final needStatuses = _countBy(
      needs,
      (need) => need.status ?? 'Status tidak tersedia',
    );
    final needItems = _countBy(
      needs,
      (need) => need.itemName?.trim().isNotEmpty == true
          ? need.itemName!.trim()
          : 'Nama tidak tersedia',
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1500),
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
                          'Analitik',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Ringkasan data laporan, korban, bantuan, dan evakuasi.',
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
              const SizedBox(height: 20),
              _PeriodFilter(value: period, onChanged: onPeriodChanged),
              const SizedBox(height: 18),
              if (reportSnapshot.connectionState == ConnectionState.waiting)
                const _AnalyticsLoading(message: 'Memuat data laporan…')
              else if (reportSnapshot.hasError || allReports == null)
                _AnalyticsError(
                  message:
                      reportSnapshot.error?.toString() ??
                      'Data laporan tidak tersedia.',
                  onRetry: onRetryReports,
                )
              else ...[
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    _MetricCard(
                      title: 'Total Laporan',
                      value: '${reports.length}',
                      icon: Icons.assignment_outlined,
                    ),
                    _MetricCard(
                      title: 'Korban/Terdampak Terdata',
                      value: '$totalVictims',
                      icon: Icons.people_outline,
                    ),
                    _MetricCard(
                      title: 'Laporan Selesai',
                      value: '${statuses['selesai'] ?? 0}',
                      icon: Icons.task_alt_outlined,
                      accent: const Color(0xFF18864B),
                    ),
                    _MetricCard(
                      title: 'Prioritas Kritis/Tinggi',
                      value: '$urgentReports',
                      icon: Icons.priority_high_rounded,
                      accent: const Color(0xFFB54708),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _Panel(
                  title: 'Tren Jumlah Laporan',
                  subtitle:
                      '${_periodLabel(period)} · ${reports.length} laporan dalam periode',
                  child: trend.isEmpty
                      ? const _EmptyState(
                          message: 'Belum ada data laporan pada periode ini.',
                        )
                      : _TrendBars(points: trend),
                ),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 850) {
                      return Column(
                        children: [
                          _DistributionPanel(
                            title: 'Laporan berdasarkan Kategori',
                            counts: categories,
                            labels: const {},
                          ),
                          const SizedBox(height: 18),
                          _DistributionPanel(
                            title: 'Laporan berdasarkan Status',
                            counts: statuses,
                            labels: _statusLabels,
                          ),
                          const SizedBox(height: 18),
                          _DistributionPanel(
                            title: 'Laporan berdasarkan Prioritas',
                            counts: priorities,
                            labels: _priorityLabels,
                          ),
                          const SizedBox(height: 18),
                          _VictimPanel(
                            total: totalVictims,
                            missingCount: missingVictimCount,
                            conditions: conditions,
                          ),
                          const SizedBox(height: 18),
                          _NeedsPanel(
                            total: needs.length,
                            statuses: needStatuses,
                            items: needItems,
                          ),
                          const SizedBox(height: 18),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _DistributionPanel(
                                title: 'Laporan berdasarkan Kategori',
                                counts: categories,
                                labels: const {},
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: _DistributionPanel(
                                title: 'Laporan berdasarkan Status',
                                counts: statuses,
                                labels: _statusLabels,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _DistributionPanel(
                                title: 'Laporan berdasarkan Prioritas',
                                counts: priorities,
                                labels: _priorityLabels,
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: _VictimPanel(
                                total: totalVictims,
                                missingCount: missingVictimCount,
                                conditions: conditions,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: _NeedsPanel(
                                total: needs.length,
                                statuses: needStatuses,
                                items: needItems,
                              ),
                            ),
                            const SizedBox(width: 18),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ],
              const SizedBox(height: 18),
              if (pointSnapshot.connectionState == ConnectionState.waiting)
                const _AnalyticsLoading(message: 'Memuat titik evakuasi…')
              else if (pointSnapshot.hasError || pointSnapshot.data == null)
                _AnalyticsError(
                  message:
                      pointSnapshot.error?.toString() ??
                      'Data titik evakuasi tidak tersedia.',
                  onRetry: onRetryPoints,
                )
              else
                _EvacuationPanel(
                  total: pointSnapshot.data!.length,
                  active: pointSnapshot.data!
                      .where((point) => point.isActive)
                      .length,
                  inactive: pointSnapshot.data!
                      .where((point) => !point.isActive)
                      .length,
                  capacity: pointSnapshot.data!.fold<int>(
                    0,
                    (total, point) => total + (point.capacity ?? 0),
                  ),
                  occupancy: pointSnapshot.data!.fold<int>(
                    0,
                    (total, point) => total + (point.currentOccupancy ?? 0),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

const _statusLabels = {
  'menunggu': 'Menunggu',
  'diverifikasi': 'Diverifikasi',
  'diproses': 'Diproses',
  'selesai': 'Selesai',
  'ditolak': 'Ditolak',
};

const _priorityLabels = {
  'rendah': 'Rendah',
  'sedang': 'Sedang',
  'tinggi': 'Tinggi',
  'kritis': 'Kritis',
  'Belum ditetapkan': 'Belum ditetapkan',
};

Map<String, int> _countBy<T>(Iterable<T> values, String Function(T) keyOf) {
  final counts = <String, int>{};
  for (final value in values) {
    counts.update(keyOf(value), (count) => count + 1, ifAbsent: () => 1);
  }
  return counts;
}

class _PeriodRange {
  const _PeriodRange(this.start, this.monthly);

  final DateTime start;
  final bool monthly;

  static _PeriodRange forPeriod(_AnalyticsPeriod period, DateTime now) {
    switch (period) {
      case _AnalyticsPeriod.days7:
        final today = DateTime(now.year, now.month, now.day);
        return _PeriodRange(today.subtract(const Duration(days: 6)), false);
      case _AnalyticsPeriod.days30:
        final today = DateTime(now.year, now.month, now.day);
        return _PeriodRange(today.subtract(const Duration(days: 29)), false);
      case _AnalyticsPeriod.months3:
        return _PeriodRange(DateTime(now.year, now.month - 2), true);
      case _AnalyticsPeriod.year1:
        return _PeriodRange(DateTime(now.year, now.month - 11), true);
    }
  }
}

List<_TrendPoint> _buildTrend(
  List<AdminReport> reports,
  _PeriodRange range,
  DateTime now,
) {
  final counts = <String, int>{};
  if (range.monthly) {
    var cursor = DateTime(range.start.year, range.start.month);
    final last = DateTime(now.year, now.month);
    while (!cursor.isAfter(last)) {
      counts[_monthKey(cursor)] = 0;
      cursor = DateTime(cursor.year, cursor.month + 1);
    }
    for (final report in reports) {
      final date = report.createdAt?.toLocal();
      if (date != null) {
        final key = _monthKey(DateTime(date.year, date.month));
        counts.update(key, (value) => value + 1, ifAbsent: () => 1);
      }
    }
    return counts.entries
        .map((entry) => _TrendPoint(_monthLabel(entry.key), entry.value))
        .toList(growable: false);
  }

  final days = _periodDays(range, now);
  for (final day in days) {
    counts[_dayKey(day)] = 0;
  }
  for (final report in reports) {
    final date = report.createdAt?.toLocal();
    if (date != null) {
      final key = _dayKey(DateTime(date.year, date.month, date.day));
      counts.update(key, (value) => value + 1, ifAbsent: () => 1);
    }
  }
  return counts.entries
      .map((entry) => _TrendPoint(_dayLabel(entry.key), entry.value))
      .toList(growable: false);
}

List<DateTime> _periodDays(_PeriodRange range, DateTime now) {
  final values = <DateTime>[];
  var cursor = range.start;
  final last = DateTime(now.year, now.month, now.day);
  while (!cursor.isAfter(last)) {
    values.add(cursor);
    cursor = cursor.add(const Duration(days: 1));
  }
  return values;
}

String _dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String _monthKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';

String _dayLabel(String key) {
  final parts = key.split('-');
  return '${parts[2]}/${parts[1]}';
}

String _monthLabel(String key) {
  final parts = key.split('-');
  return '${parts[1]}/${parts[0].substring(2)}';
}

String _periodLabel(_AnalyticsPeriod period) => switch (period) {
  _AnalyticsPeriod.days7 => '7 hari terakhir',
  _AnalyticsPeriod.days30 => '30 hari terakhir',
  _AnalyticsPeriod.months3 => '3 bulan terakhir',
  _AnalyticsPeriod.year1 => '1 tahun terakhir',
};

class _TrendPoint {
  const _TrendPoint(this.label, this.value);
  final String label;
  final int value;
}

class _PeriodFilter extends StatelessWidget {
  const _PeriodFilter({required this.value, required this.onChanged});

  final _AnalyticsPeriod value;
  final ValueChanged<_AnalyticsPeriod> onChanged;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: SizedBox(
      width: 250,
      child: DropdownButtonFormField<_AnalyticsPeriod>(
        initialValue: value,
        decoration: const InputDecoration(
          labelText: 'Periode analitik',
          prefixIcon: Icon(Icons.calendar_month_outlined),
          isDense: true,
        ),
        items: const [
          DropdownMenuItem(
            value: _AnalyticsPeriod.days7,
            child: Text('7 hari'),
          ),
          DropdownMenuItem(
            value: _AnalyticsPeriod.days30,
            child: Text('30 hari'),
          ),
          DropdownMenuItem(
            value: _AnalyticsPeriod.months3,
            child: Text('3 bulan'),
          ),
          DropdownMenuItem(
            value: _AnalyticsPeriod.year1,
            child: Text('1 tahun'),
          ),
        ],
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
      ),
    ),
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    this.accent = AdminTheme.primary,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 245,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: accent),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF667085),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    value,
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
    ),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: const TextStyle(fontSize: 11, color: Color(0xFF667085)),
            ),
          ],
          const SizedBox(height: 16),
          child,
        ],
      ),
    ),
  );
}

class _DistributionPanel extends StatelessWidget {
  const _DistributionPanel({
    required this.title,
    required this.counts,
    required this.labels,
  });

  final String title;
  final Map<String, int> counts;
  final Map<String, String> labels;

  @override
  Widget build(BuildContext context) {
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxCount = entries.fold<int>(
      0,
      (max, entry) => entry.value > max ? entry.value : max,
    );
    return _Panel(
      title: title,
      child: entries.isEmpty
          ? const _EmptyState(message: 'Belum ada data pada periode ini.')
          : Column(
              children: [
                for (final entry in entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 118,
                          child: Text(
                            labels[entry.key] ?? entry.key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              minHeight: 9,
                              value: maxCount == 0 ? 0 : entry.value / maxCount,
                              backgroundColor: const Color(0xFFF0F2F5),
                              color: AdminTheme.primary,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 38,
                          child: Text(
                            '${entry.value}',
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 11,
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

class _TrendBars extends StatelessWidget {
  const _TrendBars({required this.points});
  final List<_TrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final maxValue = points.fold<int>(
      0,
      (max, item) => item.value > max ? item.value : max,
    );
    return SizedBox(
      height: 190,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final point in points)
              SizedBox(
                width: points.length > 15 ? 42 : 70,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${point.value}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF667085),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        height: maxValue == 0
                            ? 4
                            : 110 * point.value / maxValue,
                        decoration: BoxDecoration(
                          color: point.value == 0
                              ? const Color(0xFFE5EAF0)
                              : AdminTheme.primary,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        point.label,
                        style: const TextStyle(
                          fontSize: 9,
                          color: Color(0xFF667085),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _VictimPanel extends StatelessWidget {
  const _VictimPanel({
    required this.total,
    required this.missingCount,
    required this.conditions,
  });

  final int total;
  final int missingCount;
  final Map<String, int> conditions;

  @override
  Widget build(BuildContext context) => _Panel(
    title: 'Korban/Terdampak',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$total',
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: AdminTheme.primary,
          ),
        ),
        const Text(
          'Jumlah victim_count yang tersedia pada periode terpilih',
          style: TextStyle(fontSize: 11, color: Color(0xFF667085)),
        ),
        if (missingCount > 0) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E8),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$missingCount laporan belum memiliki data jumlah korban. Total hanya menjumlahkan data yang tersedia.',
              style: const TextStyle(fontSize: 11, color: Color(0xFF8A4B08)),
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (conditions.isEmpty)
          const _EmptyState(
            message: 'Rekap kondisi korban tidak tersedia pada data laporan periode ini.',
          )
        else
          for (final entry in conditions.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _conditionLabel(entry.key),
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                  Text(
                    '${entry.value}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
      ],
    ),
  );
}

String _conditionLabel(String key) => switch (key) {
  'baik' => 'Aman / Baik',
  'luka_ringan' => 'Luka Ringan',
  'luka_sedang' => 'Luka Sedang',
  'luka_berat' => 'Luka Berat',
  'meninggal' => 'Meninggal',
  'belum_diketahui' => 'Belum Diketahui',
  _ => key,
};

class _NeedsPanel extends StatelessWidget {
  const _NeedsPanel({
    required this.total,
    required this.statuses,
    required this.items,
  });

  final int total;
  final Map<String, int> statuses;
  final Map<String, int> items;

  @override
  Widget build(BuildContext context) => _Panel(
    title: 'Kebutuhan Bantuan',
    subtitle: '$total entri kebutuhan dari laporan dalam periode terpilih',
    child: total == 0
        ? const _EmptyState(
            message: 'Belum ada data kebutuhan bantuan pada periode ini.',
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Status kebutuhan',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final status in [
                    'dibutuhkan',
                    'diproses',
                    'terpenuhi',
                    'dibatalkan',
                  ])
                    _SmallCount(
                      label: _needStatusLabel(status),
                      count: statuses[status] ?? 0,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Item kebutuhan',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 7),
              for (final entry
                  in (items.entries.toList()
                        ..sort((a, b) => b.value.compareTo(a.value)))
                      .take(8))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                      Text(
                        '${entry.value} entri',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF667085),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
  );
}

String _needStatusLabel(String value) => switch (value) {
  'dibutuhkan' => 'Dibutuhkan',
  'diproses' => 'Diproses',
  'terpenuhi' => 'Terpenuhi',
  'dibatalkan' => 'Dibatalkan',
  _ => value,
};

class _SmallCount extends StatelessWidget {
  const _SmallCount({required this.label, required this.count});
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xFFF5F7FA),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text('$label · $count', style: const TextStyle(fontSize: 10)),
  );
}

class _EvacuationPanel extends StatelessWidget {
  const _EvacuationPanel({
    required this.total,
    required this.active,
    required this.inactive,
    required this.capacity,
    required this.occupancy,
  });

  final int total;
  final int active;
  final int inactive;
  final int capacity;
  final int occupancy;

  @override
  Widget build(BuildContext context) => _Panel(
    title: 'Titik Evakuasi',
    child: total == 0
        ? const _EmptyState(message: 'Belum ada titik evakuasi.')
        : Column(
            children: [
              _EvacuationMetric(label: 'Total titik', value: '$total'),
              _EvacuationMetric(label: 'Aktif', value: '$active'),
              _EvacuationMetric(label: 'Nonaktif', value: '$inactive'),
              _EvacuationMetric(
                label: 'Total kapasitas tercatat',
                value: '$capacity',
              ),
              _EvacuationMetric(
                label: 'Okupansi tercatat',
                value: '$occupancy',
              ),
            ],
          ),
  );
}

class _EvacuationMetric extends StatelessWidget {
  const _EvacuationMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, color: Color(0xFF667085)),
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      children: [
        const Icon(Icons.info_outline, size: 17, color: Color(0xFF98A2B3)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(fontSize: 11, color: Color(0xFF667085)),
          ),
        ),
      ],
    ),
  );
}

class _AnalyticsError extends StatelessWidget {
  const _AnalyticsError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 40,
            color: Color(0xFF98A2B3),
          ),
          const SizedBox(height: 12),
          const Text(
            'Data analitik gagal dimuat',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF667085)),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );
}

class _AnalyticsLoading extends StatelessWidget {
  const _AnalyticsLoading({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 12),
          Text(message, style: const TextStyle(color: Color(0xFF667085))),
        ],
      ),
    ),
  );
}

class _AnalyticsTopBar extends StatelessWidget {
  const _AnalyticsTopBar({required this.session, required this.onLogout});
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
          Text('Analitik', style: Theme.of(context).textTheme.titleMedium),
          const Spacer(),
          if (user != null) ...[
            CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFFEAF3FB),
              child: Text(
                user.name.isEmpty ? 'A' : user.name[0].toUpperCase(),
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
