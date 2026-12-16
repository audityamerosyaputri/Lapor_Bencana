import 'dart:async';

import 'package:flutter/material.dart';

import '../models/admin_managed_user.dart';
import '../models/admin_managed_user_listing.dart';
import '../services/admin_users_repository.dart';
import '../services/admin_session.dart';
import '../widgets/admin_sidebar.dart';
import '../widgets/admin_notification_bell.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({required this.session, super.key});

  final AdminSession session;

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final _repository = AdminUsersRepository();
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  late Future<AdminManagedUserListing> _listingFuture;
  late Future<List<AdminManagedUser>> _allUsersFuture;
  List<AdminManagedRole> _roles = const [];
  int _page = 1;
  String _search = '';
  String _roleFilter = 'all';
  String _activeFilter = 'all';
  int? _updatingUserId;

  @override
  void initState() {
    super.initState();
    _listingFuture = _loadListing();
    _allUsersFuture = _loadAllUsers();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  String? get _token => widget.session.token;

  Future<AdminManagedUserListing> _loadListing() {
    final token = _token;
    if (token == null) {
      return Future.error(const FormatException('Sesi Admin tidak tersedia.'));
    }
    final roleId = _roleFilter == 'all'
        ? null
        : _roles
              .where((role) => role.slug == _roleFilter)
              .firstOrNull
              ?.id
              .toString();
    return _repository.fetchUsers(
      token: token,
      page: _page,
      search: _search,
      roleId: roleId,
      activeFilter: _activeFilter == 'all' ? null : _activeFilter,
    );
  }

  Future<List<AdminManagedUser>> _loadAllUsers() {
    final token = _token;
    if (token == null) {
      return Future.error(const FormatException('Sesi Admin tidak tersedia.'));
    }
    return _repository.fetchAllUsers(token);
  }

  void _reload({bool refreshOverview = false, bool resetPage = false}) {
    setState(() {
      if (resetPage) _page = 1;
      _listingFuture = _loadListing();
      if (refreshOverview) _allUsersFuture = _loadAllUsers();
    });
  }

  void _searchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _search = value.trim();
        _page = 1;
        _listingFuture = _loadListing();
      });
    });
  }

  void _setRole(String? value) {
    if (value == null) return;
    setState(() {
      _roleFilter = value;
      _page = 1;
      _listingFuture = _loadListing();
    });
  }

  void _setActive(String? value) {
    if (value == null) return;
    setState(() {
      _activeFilter = value;
      _page = 1;
      _listingFuture = _loadListing();
    });
  }

  Future<void> _logout() async {
    await widget.session.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  void _snack(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? const Color(0xFFB42318) : null,
      ),
    );
  }

  Future<void> _showDetails(AdminManagedUser row) async {
    final token = _token;
    if (token == null) return;
    await showDialog<void>(
      context: context,
      builder: (context) => _UserDetailDialog(
        future: _repository.fetchUser(token: token, id: row.id),
      ),
    );
  }

  Future<void> _editUser(AdminManagedUser user) async {
    String? updatedRoleSlug;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _EditUserDialog(
        user: user,
        roles: _roles,
        canDeactivate: user.id != widget.session.user?.id,
        onSave: (values) async {
          final token = _token;
          if (token == null) {
            throw const FormatException('Sesi Admin tidak tersedia.');
          }
          final updated = await _repository.updateUser(
            token: token,
            id: user.id,
            values: values,
          );
          updatedRoleSlug = updated.roleSlug;
        },
      ),
    );
    if (saved != true || !mounted) return;
    _reload(refreshOverview: true);
    _snack('Data pengguna berhasil diperbarui.');
    if (user.id == widget.session.user?.id &&
        updatedRoleSlug != 'admin_petugas') {
      await _logout();
    }
  }

  Future<void> _toggleStatus(AdminManagedUser user) async {
    final isSelf = user.id == widget.session.user?.id;
    if (isSelf && user.isActive) return;
    final nextActive = !user.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          nextActive ? 'Aktifkan pengguna?' : 'Nonaktifkan pengguna?',
        ),
        content: Text(
          nextActive
              ? 'Akun ${user.name} akan dapat digunakan kembali.'
              : 'Akun ${user.name} tidak dapat digunakan sampai diaktifkan kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(nextActive ? 'Ya, Aktifkan' : 'Ya, Nonaktifkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final token = _token;
    if (token == null) return;
    setState(() => _updatingUserId = user.id);
    try {
      await _repository.updateStatus(
        token: token,
        id: user.id,
        isActive: nextActive,
      );
      if (!mounted) return;
      _reload(refreshOverview: true);
      _snack(
        nextActive
            ? 'Pengguna berhasil diaktifkan.'
            : 'Pengguna berhasil dinonaktifkan.',
      );
    } on Exception catch (error) {
      if (mounted) _snack(error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _updatingUserId = null);
    }
  }

  Future<void> _resetPassword(AdminManagedUser user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset password?'),
        content: Text(
          'Password baru akan ditetapkan untuk ${user.name}. Semua sesi pengguna akan dicabut.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _ResetPasswordDialog(
        onReset: (password, confirmation) async {
          final token = _token;
          if (token == null) {
            throw const FormatException('Sesi Admin tidak tersedia.');
          }
          await _repository.resetPassword(
            token: token,
            id: user.id,
            password: password,
            confirmation: confirmation,
          );
        },
      ),
    );
    if (saved != true || !mounted) return;
    _snack('Password berhasil direset. Sesi aktif pengguna telah dicabut.');
    if (user.id == widget.session.user?.id) await _logout();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Scaffold(
      body: Row(
        children: [
          AdminSidebar(
            compact: constraints.maxWidth < 1120,
            selectedItem: 'users',
            onLogout: _logout,
          ),
          Expanded(
            child: Column(
              children: [
                _UsersTopBar(session: widget.session, onLogout: _logout),
                Expanded(
                  child: FutureBuilder<List<AdminManagedUser>>(
                    future: _allUsersFuture,
                    builder: (context, overview) {
                      final allUsers = overview.data;
                      if (allUsers != null) _roles = _collectRoles(allUsers);
                      return FutureBuilder<AdminManagedUserListing>(
                        future: _listingFuture,
                        builder: (context, listingSnapshot) {
                          if (listingSnapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const _UsersLoading();
                          }
                          if (listingSnapshot.hasError) {
                            return _UsersError(
                              message: listingSnapshot.error.toString(),
                              onRetry: _reload,
                            );
                          }
                          final listing = listingSnapshot.data;
                          if (listing == null) {
                            return _UsersError(
                              message: 'Data pengguna tidak tersedia.',
                              onRetry: _reload,
                            );
                          }
                          if (allUsers == null) {
                            _roles = _mergeRoles(_roles, listing.users);
                          }
                          return _UsersContent(
                            allUsers: allUsers,
                            listing: listing,
                            searchController: _searchController,
                            roleFilter: _roleFilter,
                            activeFilter: _activeFilter,
                            roles: _roles,
                            updatingUserId: _updatingUserId,
                            onSearchChanged: _searchChanged,
                            onRoleChanged: _setRole,
                            onActiveChanged: _setActive,
                            onPageChanged: (page) => setState(() {
                              _page = page;
                              _listingFuture = _loadListing();
                            }),
                            onReload: () => _reload(refreshOverview: true),
                            onDetail: _showDetails,
                            onEdit: _editUser,
                            onToggleStatus: _toggleStatus,
                            onResetPassword: _resetPassword,
                            currentAdminId: widget.session.user?.id,
                          );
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

List<AdminManagedRole> _collectRoles(List<AdminManagedUser> users) {
  final map = <int, AdminManagedRole>{};
  for (final user in users) {
    final id = user.roleId;
    final slug = user.roleSlug;
    if (id == null || slug == null || slug.isEmpty) continue;
    map.putIfAbsent(
      id,
      () => AdminManagedRole(
        id: id,
        slug: slug,
        name:
            user.roleName ??
            (slug == 'admin_petugas' ? 'Admin Petugas' : 'Masyarakat'),
      ),
    );
  }
  return map.values.toList()..sort((a, b) => a.name.compareTo(b.name));
}

List<AdminManagedRole> _mergeRoles(
  List<AdminManagedRole> existing,
  List<AdminManagedUser> users,
) {
  final rolesById = {for (final role in existing) role.id: role};
  for (final role in _collectRoles(users)) {
    rolesById.putIfAbsent(role.id, () => role);
  }
  return rolesById.values.toList()
    ..sort((a, b) => a.name.compareTo(b.name));
}

class _UsersTopBar extends StatelessWidget {
  const _UsersTopBar({required this.session, required this.onLogout});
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
            'Manajemen Pengguna',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Spacer(),
          if (user != null) ...[
            CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFFEAF3FB),
              child: Text(
                user.name.isEmpty ? 'A' : user.name[0].toUpperCase(),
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

class _UsersContent extends StatelessWidget {
  const _UsersContent({
    required this.allUsers,
    required this.listing,
    required this.searchController,
    required this.roleFilter,
    required this.activeFilter,
    required this.roles,
    required this.updatingUserId,
    required this.onSearchChanged,
    required this.onRoleChanged,
    required this.onActiveChanged,
    required this.onPageChanged,
    required this.onReload,
    required this.onDetail,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onResetPassword,
    required this.currentAdminId,
  });

  final List<AdminManagedUser>? allUsers;
  final AdminManagedUserListing listing;
  final TextEditingController searchController;
  final String roleFilter;
  final String activeFilter;
  final List<AdminManagedRole> roles;
  final int? updatingUserId;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onRoleChanged;
  final ValueChanged<String?> onActiveChanged;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onReload;
  final ValueChanged<AdminManagedUser> onDetail;
  final ValueChanged<AdminManagedUser> onEdit;
  final ValueChanged<AdminManagedUser> onToggleStatus;
  final ValueChanged<AdminManagedUser> onResetPassword;
  final int? currentAdminId;

  @override
  Widget build(BuildContext context) {
    final users = allUsers;
    final activeCount = users?.where((user) => user.isActive).length;
    final adminCount = users
        ?.where((user) => user.roleSlug == 'admin_petugas')
        .length;
    final communityCount = users
        ?.where((user) => user.roleSlug == 'masyarakat')
        .length;
    final inactiveCount = users != null && activeCount != null
        ? users.length - activeCount
        : null;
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
                      'Manajemen Pengguna',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Kelola akun Admin Petugas dan masyarakat.',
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
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth < 720 ? 2 : 5;
              final gap = 12.0;
              final cardWidth =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              final stats = <(String, String, IconData)>[
                (
                  'Total Pengguna',
                  users?.length.toString() ?? '—',
                  Icons.people_outline,
                ),
                (
                  'Pengguna Aktif',
                  activeCount?.toString() ?? '—',
                  Icons.check_circle_outline,
                ),
                (
                  'Pengguna Nonaktif',
                  inactiveCount?.toString() ?? '—',
                  Icons.pause_circle_outline,
                ),
                (
                  'Admin Petugas',
                  adminCount?.toString() ?? '—',
                  Icons.admin_panel_settings_outlined,
                ),
                (
                  'Masyarakat',
                  communityCount?.toString() ?? '—',
                  Icons.person_outline,
                ),
              ];
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final stat in stats)
                    SizedBox(
                      width: cardWidth,
                      child: _UserStatCard(
                        label: stat.$1,
                        value: stat.$2,
                        icon: stat.$3,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final search = TextField(
                    controller: searchController,
                    onChanged: onSearchChanged,
                    decoration: const InputDecoration(
                      hintText: 'Cari nama, email, atau telepon',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                  );
                  final role = DropdownButtonFormField<String>(
                    initialValue: roleFilter,
                    decoration: const InputDecoration(
                      labelText: 'Role',
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 'all',
                        child: Text('Semua Role'),
                      ),
                      for (final item in _knownRoleOptions)
                        DropdownMenuItem(
                          value: item.$1,
                          enabled: roles.any((role) => role.slug == item.$1),
                          child: Text(item.$2),
                        ),
                      ...roles
                          .where(
                            (r) => !_knownRoleOptions.any(
                              (known) => known.$1 == r.slug,
                            ),
                          )
                          .map(
                            (r) => DropdownMenuItem(
                              value: r.slug,
                              child: Text(r.name),
                            ),
                          ),
                    ],
                    onChanged: onRoleChanged,
                  );
                  final status = DropdownButtonFormField<String>(
                    initialValue: activeFilter,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'all',
                        child: Text('Semua Status'),
                      ),
                      DropdownMenuItem(value: '1', child: Text('Aktif')),
                      DropdownMenuItem(value: '0', child: Text('Nonaktif')),
                    ],
                    onChanged: onActiveChanged,
                  );
                  if (constraints.maxWidth < 740) {
                    return Column(
                      children: [
                        search,
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(child: role),
                            const SizedBox(width: 12),
                            Expanded(child: status),
                          ],
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(flex: 5, child: search),
                      const SizedBox(width: 12),
                      Expanded(flex: 2, child: role),
                      const SizedBox(width: 12),
                      Expanded(flex: 2, child: status),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          _UsersTable(
            users: listing.users,
            currentAdminId: currentAdminId,
            updatingUserId: updatingUserId,
            onDetail: onDetail,
            onEdit: onEdit,
            onToggleStatus: onToggleStatus,
            onResetPassword: onResetPassword,
          ),
          if (listing.total > 0) ...[
            const SizedBox(height: 14),
            _UsersPagination(listing: listing, onPageChanged: onPageChanged),
          ],
        ],
      ),
    );
  }

  static const _knownRoleOptions = <(String, String)>[
    ('masyarakat', 'Masyarakat'),
    ('admin_petugas', 'Admin Petugas'),
  ];
}

class _UserStatCard extends StatelessWidget {
  const _UserStatCard({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF3FB),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: const Color(0xFF1769AA)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF667085),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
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

class _UsersTable extends StatelessWidget {
  const _UsersTable({
    required this.users,
    required this.currentAdminId,
    required this.updatingUserId,
    required this.onDetail,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onResetPassword,
  });
  final List<AdminManagedUser> users;
  final int? currentAdminId;
  final int? updatingUserId;
  final ValueChanged<AdminManagedUser> onDetail;
  final ValueChanged<AdminManagedUser> onEdit;
  final ValueChanged<AdminManagedUser> onToggleStatus;
  final ValueChanged<AdminManagedUser> onResetPassword;

  @override
  Widget build(BuildContext context) => Card(
    child: LayoutBuilder(
      builder: (context, constraints) {
        if (users.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 54),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 36,
                    color: Color(0xFF98A2B3),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Tidak ada pengguna yang cocok dengan pencarian atau filter.',
                  ),
                ],
              ),
            ),
          );
        }
        final width = constraints.maxWidth < 980 ? 980.0 : constraints.maxWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Row(
                    children: [
                      Expanded(flex: 3, child: _UserHeader('Pengguna')),
                      Expanded(flex: 3, child: _UserHeader('Email')),
                      Expanded(flex: 2, child: _UserHeader('Telepon')),
                      Expanded(flex: 2, child: _UserHeader('Role')),
                      Expanded(flex: 2, child: _UserHeader('Status')),
                      SizedBox(width: 210, child: _UserHeader('Aksi')),
                    ],
                  ),
                  const Divider(height: 20),
                  for (final user in users) ...[
                    _UserRow(
                      user: user,
                      currentAdminId: currentAdminId,
                      busy: updatingUserId == user.id,
                      onDetail: () => onDetail(user),
                      onEdit: () => onEdit(user),
                      onToggleStatus: () => onToggleStatus(user),
                      onResetPassword: () => onResetPassword(user),
                    ),
                    if (user != users.last) const Divider(height: 1),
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

class _UserHeader extends StatelessWidget {
  const _UserHeader(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(
      color: Color(0xFF667085),
      fontSize: 11,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _UserRow extends StatelessWidget {
  const _UserRow({
    required this.user,
    required this.currentAdminId,
    required this.busy,
    required this.onDetail,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onResetPassword,
  });
  final AdminManagedUser user;
  final int? currentAdminId;
  final bool busy;
  final VoidCallback onDetail;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;
  final VoidCallback onResetPassword;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        Expanded(
          flex: 3,
          child: Text(
            user.name.isEmpty ? '—' : user.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF344054),
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            user.email,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: Color(0xFF344054)),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            _value(user.phone),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: Color(0xFF344054)),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            user.roleName ?? _roleLabel(user.roleSlug),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: Color(0xFF344054)),
          ),
        ),
        Expanded(flex: 2, child: _ActiveBadge(active: user.isActive)),
        SizedBox(
          width: 210,
          child: busy
              ? const Padding(
                  padding: EdgeInsets.all(8),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : Wrap(
                  alignment: WrapAlignment.start,
                  spacing: 0,
                  children: [
                    _RowAction('Detail', Icons.visibility_outlined, onDetail),
                    _RowAction('Edit', Icons.edit_outlined, onEdit),
                    PopupMenuButton<String>(
                      tooltip: 'Aksi lainnya',
                      onSelected: (value) => value == 'status'
                          ? onToggleStatus()
                          : onResetPassword(),
                      itemBuilder: (context) => [
                        if (user.id != currentAdminId || !user.isActive)
                          PopupMenuItem(
                            value: 'status',
                            child: Text(
                              user.isActive ? 'Nonaktifkan' : 'Aktifkan',
                            ),
                          ),
                        const PopupMenuItem(
                          value: 'password',
                          child: Text('Reset Password'),
                        ),
                      ],
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(
                          Icons.more_horiz,
                          size: 20,
                          color: Color(0xFF667085),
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

class _RowAction extends StatelessWidget {
  const _RowAction(this.label, this.icon, this.onPressed);
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon, size: 18, color: const Color(0xFF1769AA)),
    visualDensity: VisualDensity.compact,
  );
}

class _ActiveBadge extends StatelessWidget {
  const _ActiveBadge({required this.active});
  final bool active;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFEAF7EF) : const Color(0xFFF0F2F5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        active ? 'Aktif' : 'Nonaktif',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: active ? const Color(0xFF1F7049) : const Color(0xFF667085),
        ),
      ),
    ),
  );
}

class _UsersPagination extends StatelessWidget {
  const _UsersPagination({required this.listing, required this.onPageChanged});
  final AdminManagedUserListing listing;
  final ValueChanged<int> onPageChanged;
  @override
  Widget build(BuildContext context) {
    final from = (listing.currentPage - 1) * listing.perPage + 1;
    final to = (from + listing.users.length - 1).clamp(0, listing.total);
    final first = (listing.currentPage - 2).clamp(1, listing.lastPage);
    final last = (first + 4).clamp(1, listing.lastPage);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 10,
      children: [
        Text(
          'Menampilkan $from–$to dari ${listing.total} pengguna',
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
            for (var page = first; page <= last; page++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: page == listing.currentPage
                      ? FilledButton(
                          onPressed: null,
                          style: FilledButton.styleFrom(
                            padding: EdgeInsets.zero,
                          ),
                          child: Text('$page'),
                        )
                      : TextButton(
                          onPressed: () => onPageChanged(page),
                          style: TextButton.styleFrom(padding: EdgeInsets.zero),
                          child: Text('$page'),
                        ),
                ),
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
}

class _UserDetailDialog extends StatelessWidget {
  const _UserDetailDialog({required this.future});
  final Future<AdminManagedUser> future;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Detail Pengguna'),
    content: SizedBox(
      width: 480,
      child: FutureBuilder<AdminManagedUser>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Padding(
              padding: EdgeInsets.all(28),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return Text('Detail pengguna gagal dimuat. ${snapshot.error}');
          }
          final user = snapshot.data;
          if (user == null) return const Text('Data pengguna tidak tersedia.');
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _DetailLine('Nama', user.name),
                _DetailLine('Email', user.email),
                _DetailLine('Telepon', _value(user.phone)),
                _DetailLine('Role', user.roleName ?? _roleLabel(user.roleSlug)),
                _DetailLine('Tanggal lahir', _formatDate(user.dateOfBirth)),
                _DetailLine('Alamat', _value(user.address)),
                _DetailLine('Status', user.isActive ? 'Aktif' : 'Nonaktif'),
              ],
            ),
          );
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
}

class _DetailLine extends StatelessWidget {
  const _DetailLine(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(label, style: const TextStyle(color: Color(0xFF667085))),
        ),
        const Text(': '),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

class _EditUserDialog extends StatefulWidget {
  const _EditUserDialog({
    required this.user,
    required this.roles,
    required this.canDeactivate,
    required this.onSave,
  });
  final AdminManagedUser user;
  final List<AdminManagedRole> roles;
  final bool canDeactivate;
  final Future<void> Function(Map<String, dynamic>) onSave;
  @override
  State<_EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends State<_EditUserDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.name);
  late final _email = TextEditingController(text: widget.user.email);
  late final _phone = TextEditingController(text: widget.user.phone ?? '');
  late final _birth = TextEditingController(
    text: widget.user.dateOfBirth == null
        ? ''
        : _dateOnly(widget.user.dateOfBirth!),
  );
  late final _address = TextEditingController(text: widget.user.address ?? '');
  late int? _roleId = widget.user.roleId;
  late bool _isActive = widget.user.isActive;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _birth.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_roleId == null) {
      setState(() => _error = 'Role pengguna tidak tersedia.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave({
        'name': _name.text.trim(),
        'email': _email.text.trim(),
        'phone': _phone.text.trim(),
        'date_of_birth': _birth.text.trim().isEmpty ? null : _birth.text.trim(),
        'address': _address.text.trim().isEmpty ? null : _address.text.trim(),
        'role_id': _roleId,
        'is_active': _isActive,
      });
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit Pengguna'),
    content: SizedBox(
      width: 520,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _textField(
                _name,
                'Nama',
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nama wajib diisi.'
                    : null,
              ),
              _textField(
                _email,
                'Email',
                keyboardType: TextInputType.emailAddress,
                validator: (value) => value == null || !value.contains('@')
                    ? 'Masukkan email yang valid.'
                    : null,
              ),
              _textField(
                _phone,
                'Telepon',
                keyboardType: TextInputType.phone,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Telepon wajib diisi.'
                    : null,
              ),
              _textField(
                _birth,
                'Tanggal lahir (YYYY-MM-DD)',
                hint: 'Opsional',
              ),
              _textField(_address, 'Alamat', hint: 'Opsional', maxLines: 2),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _roleId,
                decoration: const InputDecoration(labelText: 'Role'),
                items: [
                  for (final role in widget.roles)
                    DropdownMenuItem(value: role.id, child: Text(role.name)),
                ],
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _roleId = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Akun aktif'),
                subtitle: widget.canDeactivate
                    ? null
                    : const Text(
                        'Akun Admin yang sedang digunakan tidak dapat dinonaktifkan.',
                      ),
                value: _isActive,
                onChanged: _saving || !widget.canDeactivate
                    ? null
                    : (value) => setState(() => _isActive = value),
              ),
              if (_error != null) _InlineError(_error!),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context, false),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: _saving
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Simpan'),
      ),
    ],
  );
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({required this.onReset});
  final Future<void> Function(String, String) onReset;
  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _saving = false;
  String? _error;
  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onReset(_password.text, _confirmation.text);
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Reset Password'),
    content: SizedBox(
      width: 420,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password baru'),
              validator: (value) => value == null || value.length < 8
                  ? 'Password minimal 8 karakter.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmation,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Konfirmasi password',
              ),
              validator: (value) => value != _password.text
                  ? 'Konfirmasi password tidak cocok.'
                  : null,
            ),
            if (_error != null) _InlineError(_error!),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context, false),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: _saving ? null : _submit,
        child: _saving
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Reset Password'),
      ),
    ],
  );
}

Widget _textField(
  TextEditingController controller,
  String label, {
  String? hint,
  TextInputType? keyboardType,
  String? Function(String?)? validator,
  int maxLines = 1,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: TextFormField(
    controller: controller,
    keyboardType: keyboardType,
    validator: validator,
    maxLines: maxLines,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      isDense: true,
    ),
  ),
);

class _InlineError extends StatelessWidget {
  const _InlineError(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(
        message,
        style: const TextStyle(color: Color(0xFFB42318), fontSize: 12),
      ),
    ),
  );
}

class _UsersLoading extends StatelessWidget {
  const _UsersLoading();
  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 30, height: 30, child: CircularProgressIndicator()),
        SizedBox(height: 14),
        Text('Memuat pengguna...'),
      ],
    ),
  );
}

class _UsersError extends StatelessWidget {
  const _UsersError({required this.message, required this.onRetry});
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
                  'Pengguna gagal dimuat',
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

String _value(String? value) =>
    value == null || value.trim().isEmpty ? '—' : value;
String _roleLabel(String? role) => switch (role) {
  'admin_petugas' => 'Admin Petugas',
  'masyarakat' => 'Masyarakat',
  _ => '—',
};
String _formatDate(DateTime? date) => date == null
    ? '—'
    : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
String _dateOnly(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
