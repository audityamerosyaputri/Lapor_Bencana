import 'package:flutter/material.dart';

class AdminSidebar extends StatelessWidget {
  const AdminSidebar({
    required this.compact,
    required this.selectedItem,
    required this.onLogout,
    super.key,
  });

  final bool compact;
  final String selectedItem;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? 76 : 238,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Color(0xFFE6EAF0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 76,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 0 : 20),
              child: Row(
                mainAxisAlignment: compact
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    color: Color(0xFF1769AA),
                    size: 28,
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 10),
                    const Flexible(
                      child: Text(
                        'Lapor Bencana',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFF1F2937),
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE6EAF0)),
          const SizedBox(height: 18),
          _AdminSideItem(
            label: 'Dashboard',
            icon: Icons.dashboard_outlined,
            active: selectedItem == 'dashboard',
            compact: compact,
            onTap: () => _navigate(context, '/dashboard'),
          ),
          _AdminSideItem(
            label: 'Analitik',
            icon: Icons.query_stats_outlined,
            active: selectedItem == 'analytics',
            compact: compact,
            onTap: () => _navigate(context, '/analytics'),
          ),
          _AdminSideItem(
            label: 'Laporan',
            icon: Icons.assignment_outlined,
            active: selectedItem == 'reports',
            compact: compact,
            onTap: () => _navigate(context, '/reports'),
          ),
          _AdminSideItem(
            label: 'Peta Bencana',
            icon: Icons.map_outlined,
            active: selectedItem == 'disaster-map',
            compact: compact,
            onTap: () => _navigate(context, '/disaster-map'),
          ),
          _AdminSideItem(
            label: 'Titik Evakuasi',
            icon: Icons.location_on_outlined,
            active: selectedItem == 'evacuation',
            compact: compact,
            onTap: () => _navigate(context, '/evacuation-points'),
          ),
          _AdminSideItem(
            label: 'Kebutuhan Bantuan',
            icon: Icons.inventory_2_outlined,
            active: selectedItem == 'aid-needs',
            compact: compact,
            onTap: () => _navigate(context, '/aid-needs'),
          ),
          _AdminSideItem(
            label: 'Manajemen Pengguna',
            icon: Icons.people_outline,
            active: selectedItem == 'users',
            compact: compact,
            onTap: () => _navigate(context, '/users'),
          ),
          _AdminSideItem(
            label: 'Audit Log',
            icon: Icons.manage_search_outlined,
            active: selectedItem == 'audit-logs',
            compact: compact,
            onTap: () => _navigate(context, '/audit-logs'),
          ),
          _AdminSideItem(
            label: 'Profil Admin',
            icon: Icons.account_circle_outlined,
            active: selectedItem == 'profile',
            compact: compact,
            onTap: () => _navigate(context, '/profile'),
          ),
          const Spacer(),
          const Divider(height: 1, color: Color(0xFFE6EAF0)),
          _AdminSideItem(
            label: 'Logout',
            icon: Icons.logout,
            compact: compact,
            onTap: onLogout,
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  void _navigate(BuildContext context, String route) {
    if (ModalRoute.of(context)?.settings.name != route) {
      Navigator.of(context).pushReplacementNamed(route);
    }
  }
}

class _AdminSideItem extends StatelessWidget {
  const _AdminSideItem({
    required this.label,
    required this.icon,
    required this.compact,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final IconData icon;
  final bool compact;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = active
        ? const Color(0xFF1769AA)
        : const Color(0xFF667085);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: 3),
      child: Tooltip(
        message: compact ? label : '',
        child: Material(
          color: active ? const Color(0xFFEAF3FB) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(9),
            child: SizedBox(
              height: 44,
              child: Row(
                mainAxisAlignment: compact
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  if (!compact) const SizedBox(width: 12),
                  Icon(icon, size: 20, color: foreground),
                  if (!compact) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: foreground,
                          fontSize: 13,
                          fontWeight: active
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
