import 'dart:async';

import 'package:flutter/material.dart';

import '../models/admin_evacuation_point.dart';
import '../services/admin_evacuation_points_repository.dart';
import '../services/admin_session.dart';
import '../widgets/admin_osm_map.dart';
import '../widgets/admin_sidebar.dart';
import '../widgets/admin_notification_bell.dart';

class AdminEvacuationPointsPage extends StatefulWidget {
  const AdminEvacuationPointsPage({required this.session, super.key});

  final AdminSession session;

  @override
  State<AdminEvacuationPointsPage> createState() =>
      _AdminEvacuationPointsPageState();
}

class _AdminEvacuationPointsPageState extends State<AdminEvacuationPointsPage> {
  final _repository = AdminEvacuationPointsRepository();
  final _searchController = TextEditingController();
  late Future<AdminEvacuationPointListing> _pointsFuture;
  Timer? _searchDebounce;
  int _page = 1;
  String _search = '';
  String _activeFilter = 'all';
  int? _updatingPointId;

  @override
  void initState() {
    super.initState();
    _pointsFuture = _loadPoints();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<AdminEvacuationPointListing> _loadPoints() {
    final token = widget.session.token;
    if (token == null) {
      return Future.error(const FormatException('Sesi Admin tidak tersedia.'));
    }
    return _repository.fetchPoints(
      token: token,
      page: _page,
      search: _search,
      activeFilter: _activeFilter,
    );
  }

  void _reload({bool resetPage = false}) {
    setState(() {
      if (resetPage) _page = 1;
      _pointsFuture = _loadPoints();
    });
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _search = value;
        _page = 1;
        _pointsFuture = _loadPoints();
      });
    });
  }

  void _onFilterChanged(String? value) {
    if (value == null || value == _activeFilter) return;
    setState(() {
      _activeFilter = value;
      _page = 1;
      _pointsFuture = _loadPoints();
    });
  }

  void _goToPage(int page) {
    setState(() {
      _page = page;
      _pointsFuture = _loadPoints();
    });
  }

  Future<void> _logout() async {
    await widget.session.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  Future<void> _openForm({AdminEvacuationPoint? point}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _EvacuationPointFormDialog(
        point: point,
        onSave: (values) async {
          final token = widget.session.token;
          if (token == null) {
            throw const FormatException('Sesi Admin tidak tersedia.');
          }
          if (point == null) {
            await _repository.createPoint(token: token, values: values);
          } else {
            await _repository.updatePoint(
              token: token,
              id: point.id,
              values: values,
            );
          }
        },
      ),
    );
    if (saved != true || !mounted) return;
    _reload(resetPage: true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          point == null
              ? 'Titik evakuasi berhasil ditambahkan.'
              : 'Titik evakuasi berhasil diperbarui.',
        ),
      ),
    );
  }

  Future<void> _openDetails(AdminEvacuationPoint point) async {
    final token = widget.session.token;
    if (token == null) return;
    await showDialog<void>(
      context: context,
      builder: (context) => _EvacuationPointDetailsDialog(
        pointFuture: _repository.fetchPoint(token: token, id: point.id),
      ),
    );
  }

  Future<void> _toggleStatus(AdminEvacuationPoint point) async {
    final nextValue = !point.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          nextValue
              ? 'Aktifkan titik evakuasi?'
              : 'Nonaktifkan titik evakuasi?',
        ),
        content: Text(
          nextValue
              ? 'Titik “${point.name}” akan ditampilkan sebagai titik aktif.'
              : 'Titik “${point.name}” tidak akan ditampilkan pada daftar publik.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(nextValue ? 'Ya, Aktifkan' : 'Ya, Nonaktifkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final token = widget.session.token;
    if (token == null) return;
    setState(() => _updatingPointId = point.id);
    try {
      await _repository.updateStatus(
        token: token,
        id: point.id,
        isActive: nextValue,
      );
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextValue
                ? 'Titik evakuasi berhasil diaktifkan.'
                : 'Titik evakuasi berhasil dinonaktifkan.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status titik gagal diperbarui: $error')),
      );
    } finally {
      if (mounted) setState(() => _updatingPointId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Scaffold(
        body: Row(
          children: [
            AdminSidebar(
              compact: constraints.maxWidth < 1120,
              selectedItem: 'evacuation',
              onLogout: _logout,
            ),
            Expanded(
              child: Column(
                children: [
                  _EvacuationTopBar(session: widget.session, onLogout: _logout),
                  Expanded(
                    child: FutureBuilder<AdminEvacuationPointListing>(
                      future: _pointsFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const _EvacuationLoading();
                        }
                        if (snapshot.hasError) {
                          return _EvacuationError(
                            message: snapshot.error.toString(),
                            onRetry: _reload,
                          );
                        }
                        final listing = snapshot.data;
                        if (listing == null) {
                          return _EvacuationError(
                            message: 'Data titik evakuasi tidak tersedia.',
                            onRetry: _reload,
                          );
                        }
                        return _EvacuationContent(
                          listing: listing,
                          searchController: _searchController,
                          activeFilter: _activeFilter,
                          updatingPointId: _updatingPointId,
                          onSearchChanged: _onSearchChanged,
                          onFilterChanged: _onFilterChanged,
                          onAdd: () => _openForm(),
                          onDetail: _openDetails,
                          onEdit: (point) => _openForm(point: point),
                          onToggleStatus: _toggleStatus,
                          onPageChanged: _goToPage,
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

class _EvacuationTopBar extends StatelessWidget {
  const _EvacuationTopBar({required this.session, required this.onLogout});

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
            'Titik Evakuasi',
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

class _EvacuationContent extends StatelessWidget {
  const _EvacuationContent({
    required this.listing,
    required this.searchController,
    required this.activeFilter,
    required this.updatingPointId,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onAdd,
    required this.onDetail,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onPageChanged,
  });

  final AdminEvacuationPointListing listing;
  final TextEditingController searchController;
  final String activeFilter;
  final int? updatingPointId;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onFilterChanged;
  final VoidCallback onAdd;
  final ValueChanged<AdminEvacuationPoint> onDetail;
  final ValueChanged<AdminEvacuationPoint> onEdit;
  final ValueChanged<AdminEvacuationPoint> onToggleStatus;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final pageCount = listing.lastPage < 1 ? 1 : listing.lastPage;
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
                      'Titik Evakuasi',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Kelola lokasi evakuasi dan kapasitas penampungan.',
                      style: TextStyle(color: Color(0xFF667085)),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_location_alt_outlined, size: 19),
                label: const Text('Tambah Titik Evakuasi'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 360,
                    child: TextField(
                      controller: searchController,
                      onChanged: onSearchChanged,
                      decoration: InputDecoration(
                        hintText: 'Cari nama atau alamat',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: searchController.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Hapus pencarian',
                                onPressed: () {
                                  searchController.clear();
                                  onSearchChanged('');
                                },
                                icon: const Icon(Icons.close),
                              ),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 190,
                    child: DropdownButtonFormField<String>(
                      initialValue: activeFilter,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'all', child: Text('Semua')),
                        DropdownMenuItem(value: '1', child: Text('Aktif')),
                        DropdownMenuItem(value: '0', child: Text('Nonaktif')),
                      ],
                      onChanged: onFilterChanged,
                    ),
                  ),
                  Text(
                    '${listing.total} titik evakuasi',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF667085),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (listing.points.isEmpty)
            const _EvacuationEmpty()
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 22,
                  headingRowHeight: 48,
                  dataRowMinHeight: 66,
                  dataRowMaxHeight: 84,
                  columns: const [
                    DataColumn(label: Text('Nama')),
                    DataColumn(label: Text('Alamat')),
                    DataColumn(label: Text('Koordinat')),
                    DataColumn(label: Text('Kapasitas')),
                    DataColumn(label: Text('Kontak')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: [
                    for (final point in listing.points)
                      DataRow(
                        cells: [
                          DataCell(
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 190),
                              child: Text(
                                point.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          DataCell(
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 240),
                              child: Text(
                                point.address,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          DataCell(Text(_coordinates(point))),
                          DataCell(Text(_capacity(point))),
                          DataCell(
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 160),
                              child: Text(
                                [point.contactPerson, point.contactPhone]
                                    .where(
                                      (value) =>
                                          value?.trim().isNotEmpty == true,
                                    )
                                    .join('\n'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          DataCell(
                            _EvacuationStatusBadge(isActive: point.isActive),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Lihat detail',
                                  onPressed: () => onDetail(point),
                                  icon: const Icon(
                                    Icons.visibility_outlined,
                                    size: 19,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit',
                                  onPressed: () => onEdit(point),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 19,
                                  ),
                                ),
                                IconButton(
                                  tooltip: point.isActive
                                      ? 'Nonaktifkan'
                                      : 'Aktifkan',
                                  onPressed: updatingPointId == null
                                      ? () => onToggleStatus(point)
                                      : null,
                                  icon: updatingPointId == point.id
                                      ? const SizedBox.square(
                                          dimension: 17,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Icon(
                                          point.isActive
                                              ? Icons.pause_circle_outline
                                              : Icons.play_circle_outline,
                                          size: 20,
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
            ),
          if (listing.points.isNotEmpty) ...[
            const SizedBox(height: 12),
            _EvacuationPagination(
              from:
                  listing.from ??
                  ((listing.currentPage - 1) * listing.perPage + 1),
              to:
                  listing.to ??
                  (listing.currentPage * listing.perPage).clamp(
                    0,
                    listing.total,
                  ),
              total: listing.total,
              page: listing.currentPage,
              pageCount: pageCount,
              onPageChanged: onPageChanged,
            ),
          ],
        ],
      ),
    );
  }
}

class _EvacuationStatusBadge extends StatelessWidget {
  const _EvacuationStatusBadge({required this.isActive});
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final background = isActive
        ? const Color(0xFFEAF7EF)
        : const Color(0xFFF2F4F7);
    final foreground = isActive
        ? const Color(0xFF1F7049)
        : const Color(0xFF667085);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        isActive ? 'Aktif' : 'Nonaktif',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}

class _EvacuationPagination extends StatelessWidget {
  const _EvacuationPagination({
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
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          'Menampilkan $from–$to dari $total titik',
          style: const TextStyle(fontSize: 12, color: Color(0xFF667085)),
        ),
      ),
      IconButton(
        tooltip: 'Halaman sebelumnya',
        onPressed: page > 1 ? () => onPageChanged(page - 1) : null,
        icon: const Icon(Icons.chevron_left),
      ),
      Text('$page dari $pageCount', style: const TextStyle(fontSize: 12)),
      IconButton(
        tooltip: 'Halaman berikutnya',
        onPressed: page < pageCount ? () => onPageChanged(page + 1) : null,
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );
}

class _EvacuationPointFormDialog extends StatefulWidget {
  const _EvacuationPointFormDialog({required this.point, required this.onSave});

  final AdminEvacuationPoint? point;
  final Future<void> Function(Map<String, dynamic> values) onSave;

  @override
  State<_EvacuationPointFormDialog> createState() =>
      _EvacuationPointFormDialogState();
}

class _EvacuationPointFormDialogState
    extends State<_EvacuationPointFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _address;
  late final TextEditingController _latitude;
  late final TextEditingController _longitude;
  late final TextEditingController _capacity;
  late final TextEditingController _occupancy;
  late final TextEditingController _contactPerson;
  late final TextEditingController _contactPhone;
  bool _isActive = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final point = widget.point;
    _name = TextEditingController(text: point?.name == '-' ? '' : point?.name);
    _description = TextEditingController(text: point?.description);
    _address = TextEditingController(
      text: point?.address == '-' ? '' : point?.address,
    );
    _latitude = TextEditingController(text: point?.latitude?.toString());
    _longitude = TextEditingController(text: point?.longitude?.toString());
    _capacity = TextEditingController(text: point?.capacity?.toString());
    _occupancy = TextEditingController(
      text: point?.currentOccupancy?.toString(),
    );
    _contactPerson = TextEditingController(text: point?.contactPerson);
    _contactPhone = TextEditingController(text: point?.contactPhone);
    _isActive = point?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _address.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _capacity.dispose();
    _occupancy.dispose();
    _contactPerson.dispose();
    _contactPhone.dispose();
    super.dispose();
  }

  String? _requiredText(String? value) =>
      value == null || value.trim().isEmpty ? 'Wajib diisi.' : null;

  String? _latitudeValidator(String? value) {
    final number = double.tryParse(value?.trim() ?? '');
    if (number == null) return 'Masukkan latitude yang valid.';
    if (number < -90 || number > 90) return 'Latitude harus antara -90 dan 90.';
    return null;
  }

  String? _longitudeValidator(String? value) {
    final number = double.tryParse(value?.trim() ?? '');
    if (number == null) return 'Masukkan longitude yang valid.';
    if (number < -180 || number > 180) {
      return 'Longitude harus antara -180 dan 180.';
    }
    return null;
  }

  String? _optionalInteger(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final number = int.tryParse(value.trim());
    return number == null || number < 0
        ? 'Isi bilangan bulat nol atau lebih.'
        : null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final capacity = int.tryParse(_capacity.text.trim());
    final occupancy = int.tryParse(_occupancy.text.trim());
    if (capacity != null && occupancy != null && occupancy > capacity) {
      setState(
        () => _error = 'Occupancy saat ini tidak boleh melebihi kapasitas.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    String? optional(String value) =>
        value.trim().isEmpty ? null : value.trim();
    final values = <String, dynamic>{
      'name': _name.text.trim(),
      'description': optional(_description.text),
      'address': _address.text.trim(),
      'latitude': double.parse(_latitude.text.trim()),
      'longitude': double.parse(_longitude.text.trim()),
      'capacity': capacity,
      'current_occupancy': occupancy,
      'contact_person': optional(_contactPerson.text),
      'contact_phone': optional(_contactPhone.text),
      'is_active': _isActive,
    };
    try {
      await widget.onSave(values);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 690, maxHeight: 760),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.point == null
                        ? 'Tambah Titik Evakuasi'
                        : 'Edit Titik Evakuasi',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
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
                    _FormField(
                      controller: _name,
                      label: 'Nama',
                      validator: _requiredText,
                    ),
                    _FormField(
                      controller: _description,
                      label: 'Deskripsi',
                      maxLines: 3,
                    ),
                    _FormField(
                      controller: _address,
                      label: 'Alamat',
                      validator: _requiredText,
                      maxLines: 2,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _FormField(
                            controller: _latitude,
                            label: 'Latitude',
                            validator: _latitudeValidator,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _FormField(
                            controller: _longitude,
                            label: 'Longitude',
                            validator: _longitudeValidator,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _FormField(
                            controller: _capacity,
                            label: 'Kapasitas',
                            validator: _optionalInteger,
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _FormField(
                            controller: _occupancy,
                            label: 'Current occupancy',
                            validator: _optionalInteger,
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _FormField(
                            controller: _contactPerson,
                            label: 'Contact person',
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _FormField(
                            controller: _contactPhone,
                            label: 'Contact phone',
                          ),
                        ),
                      ],
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Titik aktif'),
                      subtitle: const Text(
                        'Titik aktif dapat ditampilkan pada daftar publik.',
                      ),
                      value: _isActive,
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _isActive = value),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Color(0xFFB42318)),
                        ),
                      ),
                    ],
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
                  onPressed: _saving ? null : _submit,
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

class _FormField extends StatelessWidget {
  const _FormField({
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

class _EvacuationPointDetailsDialog extends StatelessWidget {
  const _EvacuationPointDetailsDialog({required this.pointFuture});

  final Future<AdminEvacuationPoint> pointFuture;

  @override
  Widget build(BuildContext context) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640, maxHeight: 760),
      child: FutureBuilder<AdminEvacuationPoint>(
        future: pointFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 260,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError || snapshot.data == null) {
            return Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    color: Color(0xFFB42318),
                    size: 32,
                  ),
                  const SizedBox(height: 10),
                  const Text('Detail titik evakuasi gagal dimuat.'),
                  if (snapshot.hasError) ...[
                    const SizedBox(height: 6),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            );
          }
          final point = snapshot.data!;
          final hasCoordinates =
              point.latitude != null && point.longitude != null;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        point.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    _EvacuationStatusBadge(isActive: point.isActive),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _DetailValue(
                        label: 'Deskripsi',
                        value: _display(point.description),
                      ),
                      _DetailValue(label: 'Alamat', value: point.address),
                      _DetailValue(
                        label: 'Latitude / Longitude',
                        value: _coordinates(point),
                      ),
                      _DetailValue(label: 'Kapasitas', value: _capacity(point)),
                      _DetailValue(
                        label: 'Contact person',
                        value: _display(point.contactPerson),
                      ),
                      _DetailValue(
                        label: 'Contact phone',
                        value: _display(point.contactPhone),
                      ),
                      if (hasCoordinates) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 280,
                          child: AdminOsmMap(
                            latitude: point.latitude!,
                            longitude: point.longitude!,
                            viewId: 'evacuation-${point.id}',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Tutup'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _DetailValue extends StatelessWidget {
  const _DetailValue({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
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

class _EvacuationLoading extends StatelessWidget {
  const _EvacuationLoading();

  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(dimension: 30, child: CircularProgressIndicator()),
        SizedBox(height: 14),
        Text('Memuat titik evakuasi...'),
      ],
    ),
  );
}

class _EvacuationEmpty extends StatelessWidget {
  const _EvacuationEmpty();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(42),
        child: Column(
          children: [
            const Icon(
              Icons.location_off_outlined,
              size: 36,
              color: Color(0xFF98A2B3),
            ),
            const SizedBox(height: 12),
            Text(
              'Belum ada titik evakuasi',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 5),
            const Text(
              'Coba ubah pencarian atau tambahkan titik evakuasi baru.',
            ),
          ],
        ),
      ),
    ),
  );
}

class _EvacuationError extends StatelessWidget {
  const _EvacuationError({required this.message, required this.onRetry});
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
                  'Titik evakuasi gagal dimuat',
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

String _coordinates(AdminEvacuationPoint point) {
  if (point.latitude == null || point.longitude == null) return '-';
  return '${point.latitude!.toStringAsFixed(5)}, ${point.longitude!.toStringAsFixed(5)}';
}

String _capacity(AdminEvacuationPoint point) {
  final capacity = point.capacity?.toString() ?? '-';
  final occupancy = point.currentOccupancy?.toString() ?? '-';
  return '$occupancy / $capacity';
}

String _display(String? value) =>
    value?.trim().isNotEmpty == true ? value!.trim() : '-';
