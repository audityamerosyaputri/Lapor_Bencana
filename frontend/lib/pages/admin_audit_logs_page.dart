import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/admin_audit_log.dart';
import '../services/admin_audit_logs_repository.dart';
import '../services/admin_session.dart';
import '../widgets/admin_notification_bell.dart';
import '../widgets/admin_sidebar.dart';

class AdminAuditLogsPage extends StatefulWidget {
  const AdminAuditLogsPage({required this.session, super.key});

  final AdminSession session;

  @override
  State<AdminAuditLogsPage> createState() => _AdminAuditLogsPageState();
}

class _AdminAuditLogsPageState extends State<AdminAuditLogsPage> {
  final _repository = AdminAuditLogsRepository();
  final _adminIdController = TextEditingController();
  late Future<AdminAuditLogListing> _listingFuture;
  int _page = 1;
  int? _userId;
  String _action = 'all';
  String _auditableType = 'all';

  static const _actions = <(String, String)>[
    ('all', 'Semua Aktivitas'),
    ('report.status_changed', 'Status laporan diubah'),
    ('report.priority_changed', 'Prioritas laporan diubah'),
    ('user.updated', 'Data pengguna diperbarui'),
    ('user.activated', 'Pengguna diaktifkan'),
    ('user.deactivated', 'Pengguna dinonaktifkan'),
    ('user.password_reset', 'Password direset'),
    ('aid_need.created', 'Kebutuhan ditambahkan'),
    ('aid_need.updated', 'Kebutuhan diperbarui'),
    ('aid_need.status_changed', 'Status kebutuhan diubah'),
    ('aid_need.deleted', 'Kebutuhan dihapus'),
    ('evacuation_point.created', 'Titik evakuasi ditambahkan'),
    ('evacuation_point.updated', 'Titik evakuasi diperbarui'),
    ('evacuation_point.activated', 'Titik evakuasi diaktifkan'),
    ('evacuation_point.deactivated', 'Titik evakuasi dinonaktifkan'),
  ];

  static const _objectTypes = <(String, String)>[
    ('all', 'Semua tipe objek'),
    ('App\\Models\\Report', 'Laporan'),
    ('App\\Models\\User', 'Pengguna'),
    ('App\\Models\\AidNeed', 'Kebutuhan bantuan'),
    ('App\\Models\\EvacuationPoint', 'Titik evakuasi'),
  ];

  @override
  void initState() {
    super.initState();
    _listingFuture = _load();
  }

  @override
  void dispose() {
    _adminIdController.dispose();
    super.dispose();
  }

  Future<AdminAuditLogListing> _load() {
    final token = widget.session.token;
    if (token == null) {
      return Future.error(const FormatException('Sesi Admin tidak tersedia.'));
    }
    return _repository.fetchAuditLogs(
      token: token,
      page: _page,
      action: _action == 'all' ? null : _action,
      userId: _userId,
      auditableType: _auditableType == 'all' ? null : _auditableType,
    );
  }

  void _reload({bool resetPage = false}) {
    setState(() {
      if (resetPage) _page = 1;
      _listingFuture = _load();
    });
  }

  void _applyAdminFilter() {
    final value = _adminIdController.text.trim();
    if (value.isEmpty) {
      setState(() => _userId = null);
      _reload(resetPage: true);
      return;
    }
    final id = int.tryParse(value);
    if (id == null || id < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan ID Admin berupa angka positif.'),
        ),
      );
      return;
    }
    setState(() => _userId = id);
    _reload(resetPage: true);
  }

  Future<void> _logout() async {
    await widget.session.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Scaffold(
      body: Row(
        children: [
          AdminSidebar(
            compact: constraints.maxWidth < 1120,
            selectedItem: 'audit-logs',
            onLogout: _logout,
          ),
          Expanded(
            child: Column(
              children: [
                _AuditTopBar(session: widget.session, onLogout: _logout),
                Expanded(
                  child: FutureBuilder<AdminAuditLogListing>(
                    future: _listingFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return _AuditError(
                          message: snapshot.error.toString(),
                          onRetry: () => _reload(),
                        );
                      }
                      final listing = snapshot.data;
                      if (listing == null) {
                        return _AuditError(
                          message: 'Data audit log tidak tersedia.',
                          onRetry: () => _reload(),
                        );
                      }
                      return _AuditContent(
                        listing: listing,
                        adminIdController: _adminIdController,
                        action: _action,
                        auditableType: _auditableType,
                        onActionChanged: (value) {
                          if (value == null) return;
                          setState(() => _action = value);
                          _reload(resetPage: true);
                        },
                        onTypeChanged: (value) {
                          if (value == null) return;
                          setState(() => _auditableType = value);
                          _reload(resetPage: true);
                        },
                        onApplyAdmin: _applyAdminFilter,
                        onPageChanged: (value) {
                          setState(() => _page = value);
                          _reload();
                        },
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

class _AuditTopBar extends StatelessWidget {
  const _AuditTopBar({required this.session, required this.onLogout});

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
          Text('Audit Log', style: Theme.of(context).textTheme.titleMedium),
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

class _AuditContent extends StatelessWidget {
  const _AuditContent({
    required this.listing,
    required this.adminIdController,
    required this.action,
    required this.auditableType,
    required this.onActionChanged,
    required this.onTypeChanged,
    required this.onApplyAdmin,
    required this.onPageChanged,
  });

  final AdminAuditLogListing listing;
  final TextEditingController adminIdController;
  final String action;
  final String auditableType;
  final ValueChanged<String?> onActionChanged;
  final ValueChanged<String?> onTypeChanged;
  final VoidCallback onApplyAdmin;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Audit Log', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 5),
        const Text(
          'Riwayat perubahan yang dilakukan Admin.',
          style: TextStyle(color: Color(0xFF667085)),
        ),
        const SizedBox(height: 20),
        _AuditFilters(
          adminIdController: adminIdController,
          action: action,
          auditableType: auditableType,
          onActionChanged: onActionChanged,
          onTypeChanged: onTypeChanged,
          onApplyAdmin: onApplyAdmin,
        ),
        const SizedBox(height: 16),
        _AuditTable(logs: listing.logs),
        if (listing.total > 0) ...[
          const SizedBox(height: 14),
          _AuditPagination(listing: listing, onPageChanged: onPageChanged),
        ],
      ],
    ),
  );
}

class _AuditFilters extends StatelessWidget {
  const _AuditFilters({
    required this.adminIdController,
    required this.action,
    required this.auditableType,
    required this.onActionChanged,
    required this.onTypeChanged,
    required this.onApplyAdmin,
  });

  final TextEditingController adminIdController;
  final String action;
  final String auditableType;
  final ValueChanged<String?> onActionChanged;
  final ValueChanged<String?> onTypeChanged;
  final VoidCallback onApplyAdmin;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final actionDropdown = DropdownButtonFormField<String>(
            initialValue: action,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Action',
              isDense: true,
            ),
            items: [
              for (final option in _AdminAuditLogsPageState._actions)
                DropdownMenuItem(
                  value: option.$1,
                  child: Text(option.$2, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: onActionChanged,
          );
          final typeDropdown = DropdownButtonFormField<String>(
            initialValue: auditableType,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Tipe objek',
              isDense: true,
            ),
            items: [
              for (final option in _AdminAuditLogsPageState._objectTypes)
                DropdownMenuItem(
                  value: option.$1,
                  child: Text(option.$2, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: onTypeChanged,
          );
          final adminField = TextField(
            controller: adminIdController,
            keyboardType: TextInputType.number,
            onSubmitted: (_) => onApplyAdmin(),
            decoration: const InputDecoration(
              labelText: 'Admin',
              hintText: 'ID Admin',
              isDense: true,
              prefixIcon: Icon(Icons.person_search_outlined),
            ),
          );
          if (constraints.maxWidth < 760) {
            return Column(
              children: [
                actionDropdown,
                const SizedBox(height: 12),
                typeDropdown,
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: adminField),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: onApplyAdmin,
                      child: const Text('Terapkan'),
                    ),
                  ],
                ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(flex: 3, child: actionDropdown),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: adminField),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: typeDropdown),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: onApplyAdmin,
                child: const Text('Terapkan'),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _AuditTable extends StatelessWidget {
  const _AuditTable({required this.logs});

  final List<AdminAuditLog> logs;

  @override
  Widget build(BuildContext context) => Card(
    child: logs.isEmpty
        ? const Padding(
            padding: EdgeInsets.symmetric(vertical: 52, horizontal: 20),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history, size: 36, color: Color(0xFF98A2B3)),
                  SizedBox(height: 10),
                  Text('Belum ada aktivitas yang sesuai dengan filter.'),
                ],
              ),
            ),
          )
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: 1120,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const _AuditHeaderRow(),
                    const Divider(height: 20),
                    for (var index = 0; index < logs.length; index++) ...[
                      _AuditRow(log: logs[index]),
                      if (index != logs.length - 1) const Divider(height: 1),
                    ],
                  ],
                ),
              ),
            ),
          ),
  );
}

class _AuditHeaderRow extends StatelessWidget {
  const _AuditHeaderRow();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Expanded(flex: 2, child: _HeaderLabel('Waktu')),
      Expanded(flex: 2, child: _HeaderLabel('Admin')),
      Expanded(flex: 2, child: _HeaderLabel('Aktivitas')),
      Expanded(flex: 2, child: _HeaderLabel('Objek')),
      Expanded(flex: 4, child: _HeaderLabel('Deskripsi')),
    ],
  );
}

class _AuditRow extends StatelessWidget {
  const _AuditRow({required this.log});

  final AdminAuditLog log;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => _showAuditDetail(context, log),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Expanded(flex: 2, child: _AuditCell(_formatDateTime(log.createdAt))),
          Expanded(
            flex: 2,
            child: _AuditCell(log.adminName ?? 'Admin #${log.userId ?? '-'}'),
          ),
          Expanded(flex: 2, child: _AuditCell(_actionLabel(log.action))),
          Expanded(
            flex: 2,
            child: _AuditCell(
              '${_objectLabel(log.auditableType)} #${log.auditableId}',
            ),
          ),
          Expanded(
            flex: 4,
            child: _AuditCell(_redactSensitiveText(log.description)),
          ),
        ],
      ),
    ),
  );
}

class _HeaderLabel extends StatelessWidget {
  const _HeaderLabel(this.text);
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

class _AuditCell extends StatelessWidget {
  const _AuditCell(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 12),
    child: Text(
      text,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 12, color: Color(0xFF344054)),
    ),
  );
}

class _AuditPagination extends StatelessWidget {
  const _AuditPagination({required this.listing, required this.onPageChanged});

  final AdminAuditLogListing listing;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    runSpacing: 8,
    children: [
      Text(
        'Menampilkan ${listing.from ?? 0}–${listing.to ?? 0} dari ${listing.total} aktivitas',
        style: const TextStyle(fontSize: 12, color: Color(0xFF667085)),
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Sebelumnya',
            onPressed: listing.currentPage > 1
                ? () => onPageChanged(listing.currentPage - 1)
                : null,
            icon: const Icon(Icons.chevron_left),
          ),
          Text(
            '${listing.currentPage} / ${listing.lastPage}',
            style: const TextStyle(fontSize: 12),
          ),
          IconButton(
            tooltip: 'Berikutnya',
            onPressed: listing.currentPage < listing.lastPage
                ? () => onPageChanged(listing.currentPage + 1)
                : null,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    ],
  );
}

class _AuditError extends StatelessWidget {
  const _AuditError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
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
                size: 34,
                color: Color(0xFFB42318),
              ),
              const SizedBox(height: 12),
              Text(
                'Audit Log gagal dimuat',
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
  );
}

Future<void> _showAuditDetail(
  BuildContext context,
  AdminAuditLog log,
) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text('Detail Aktivitas'),
    content: SizedBox(
      width: 560,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _DetailValue(label: 'Waktu', value: _formatDateTime(log.createdAt)),
            _DetailValue(
              label: 'Admin',
              value: log.adminName ?? 'Admin #${log.userId ?? '-'}',
            ),
            _DetailValue(label: 'Aktivitas', value: _actionLabel(log.action)),
            _DetailValue(
              label: 'Objek',
              value: '${_objectLabel(log.auditableType)} #${log.auditableId}',
            ),
            _DetailValue(
              label: 'Deskripsi',
              value: _redactSensitiveText(log.description),
            ),
            if (log.oldValues != null)
              _JsonValues(label: 'Nilai sebelumnya', values: log.oldValues!),
            if (log.newValues != null)
              _JsonValues(label: 'Nilai terbaru', values: log.newValues!),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
    ],
  ),
);

class _DetailValue extends StatelessWidget {
  const _DetailValue({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF667085)),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(fontSize: 13, color: Color(0xFF344054)),
        ),
      ],
    ),
  );
}

class _JsonValues extends StatelessWidget {
  const _JsonValues({required this.label, required this.values});
  final String label;
  final Map<String, dynamic> values;

  @override
  Widget build(BuildContext context) {
    final safeValues = _withoutSecrets(values);
    if (safeValues.isEmpty) return const SizedBox.shrink();
    return _DetailValue(
      label: label,
      value: const JsonEncoder.withIndent('  ').convert(safeValues),
    );
  }
}

Map<String, dynamic> _withoutSecrets(Map<String, dynamic> input) {
  final safe = <String, dynamic>{};
  for (final entry in input.entries) {
    if (RegExp(
      r'password|token|secret|authorization|cookie',
      caseSensitive: false,
    ).hasMatch(entry.key)) {
      continue;
    }
    safe[entry.key] = _sanitizeAuditValue(entry.value);
  }
  return safe;
}

dynamic _sanitizeAuditValue(dynamic value) {
  if (value is Map<String, dynamic>) return _withoutSecrets(value);
  if (value is List) return value.map(_sanitizeAuditValue).toList();
  if (value is String) return _redactSensitiveText(value);
  return value;
}

String _redactSensitiveText(String value) => value.replaceAllMapped(
  RegExp(
    r'\b(password|token|secret|authorization|cookie)\b\s*[:=]\s*[^\s,;]+',
    caseSensitive: false,
  ),
  (match) => '${match[1]}: [disembunyikan]',
);

String _actionLabel(String action) => switch (action) {
  'report.status_changed' => 'Status laporan diubah',
  'report.priority_changed' => 'Prioritas laporan diubah',
  'user.updated' => 'Data pengguna diperbarui',
  'user.activated' => 'Pengguna diaktifkan',
  'user.deactivated' => 'Pengguna dinonaktifkan',
  'user.password_reset' => 'Password direset',
  'aid_need.created' => 'Kebutuhan ditambahkan',
  'aid_need.updated' => 'Kebutuhan diperbarui',
  'aid_need.status_changed' => 'Status kebutuhan diubah',
  'aid_need.deleted' => 'Kebutuhan dihapus',
  'evacuation_point.created' => 'Titik evakuasi ditambahkan',
  'evacuation_point.updated' => 'Titik evakuasi diperbarui',
  'evacuation_point.activated' => 'Titik evakuasi diaktifkan',
  'evacuation_point.deactivated' => 'Titik evakuasi dinonaktifkan',
  _ => action,
};

String _objectLabel(String type) => switch (type) {
  'App\\Models\\Report' => 'Laporan',
  'App\\Models\\User' => 'Pengguna',
  'App\\Models\\AidNeed' => 'Kebutuhan bantuan',
  'App\\Models\\EvacuationPoint' => 'Titik evakuasi',
  _ => type,
};

String _formatDateTime(DateTime? value) {
  if (value == null) return '-';
  final date = value.toLocal();
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$day/$month/${date.year} $hour:$minute';
}
