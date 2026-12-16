import 'package:flutter/material.dart';

import '../core/routing/admin_router.dart';
import '../models/admin_notification.dart';
import '../services/admin_notifications_repository.dart';
import '../services/admin_session.dart';

class AdminNotificationBell extends StatefulWidget {
  const AdminNotificationBell({required this.session, super.key});

  final AdminSession session;

  @override
  State<AdminNotificationBell> createState() => _AdminNotificationBellState();
}

class _AdminNotificationBellState extends State<AdminNotificationBell> {
  final _repository = AdminNotificationsRepository();
  final _overlayController = OverlayPortalController();
  final _layerLink = LayerLink();
  int _unreadCount = 0;
  bool _countLoading = true;
  bool _listLoading = false;
  bool _markingAll = false;
  String? _listError;
  List<AdminNotification> _notifications = const [];
  final Set<String> _markingIds = {};

  @override
  void initState() {
    super.initState();
    _refreshUnreadCount();
  }

  Future<void> _refreshUnreadCount() async {
    final token = widget.session.token;
    if (token == null) {
      if (mounted) setState(() => _countLoading = false);
      return;
    }
    if (mounted) setState(() => _countLoading = true);
    try {
      final count = await _repository.fetchUnreadCount(token);
      if (mounted) setState(() => _unreadCount = count);
    } on Exception {
      // Count failure must not hide or disable the rest of the Admin header.
    } finally {
      if (mounted) setState(() => _countLoading = false);
    }
  }

  Future<void> _loadNotifications() async {
    final token = widget.session.token;
    if (token == null) {
      setState(() => _listError = 'Sesi Admin tidak tersedia.');
      return;
    }
    setState(() {
      _listLoading = true;
      _listError = null;
    });
    try {
      final results = await Future.wait([
        _repository.fetchNotifications(token),
        _repository.fetchUnreadCount(token),
      ]);
      if (!mounted) return;
      setState(() {
        _notifications = results[0] as List<AdminNotification>;
        _unreadCount = results[1] as int;
      });
    } on Exception catch (error) {
      if (mounted) setState(() => _listError = error.toString());
    } finally {
      if (mounted) setState(() => _listLoading = false);
    }
  }

  Future<void> _togglePanel() async {
    if (_overlayController.isShowing) {
      _overlayController.hide();
      return;
    }
    _overlayController.show();
    await _loadNotifications();
  }

  Future<void> _markAllRead() async {
    final token = widget.session.token;
    if (token == null || _unreadCount == 0 || _markingAll) return;
    setState(() => _markingAll = true);
    try {
      await _repository.markAllRead(token);
      if (!mounted) return;
      final now = DateTime.now();
      setState(() {
        _unreadCount = 0;
        _notifications = _notifications
            .map((item) => item.isRead ? item : item.copyWith(readAt: now))
            .toList(growable: false);
      });
      _showFeedback('Semua notifikasi ditandai sudah dibaca.');
    } on Exception catch (error) {
      if (mounted) _showFeedback(error.toString());
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _openNotification(AdminNotification notification) async {
    final token = widget.session.token;
    if (!notification.isRead && token != null) {
      if (_markingIds.contains(notification.id)) return;
      setState(() => _markingIds.add(notification.id));
      try {
        await _repository.markRead(token, notification.id);
        if (!mounted) return;
        setState(() {
          _notifications = _notifications
              .map(
                (item) => item.id == notification.id
                    ? item.copyWith(readAt: DateTime.now())
                    : item,
              )
              .toList(growable: false);
          if (_unreadCount > 0) _unreadCount--;
        });
      } on Exception catch (error) {
        if (mounted) _showFeedback(error.toString());
      } finally {
        if (mounted) setState(() => _markingIds.remove(notification.id));
      }
    }

    if (!mounted) return;
    _overlayController.hide();
    if (notification.reportId != null) {
      final reportId = int.tryParse(notification.reportId!);
      if (reportId != null) {
        Navigator.of(context).pushNamed(AdminRoutes.reportDetail(reportId));
      }
    }
  }

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      controller: _overlayController,
      overlayChildBuilder: (context) {
        final width = MediaQuery.sizeOf(context).width;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _overlayController.hide,
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              targetAnchor: Alignment.bottomRight,
              followerAnchor: Alignment.topRight,
              offset: const Offset(0, 8),
              child: Material(
                color: Colors.transparent,
                child: SizedBox(
                  width: width < 420 ? width - 24 : 380,
                  child: _NotificationPanel(
                    unreadCount: _unreadCount,
                    notifications: _notifications,
                    listLoading: _listLoading,
                    listError: _listError,
                    markingAll: _markingAll,
                    markingIds: _markingIds,
                    onClose: _overlayController.hide,
                    onRetry: _loadNotifications,
                    onMarkAll: _markAllRead,
                    onTap: _openNotification,
                  ),
                ),
              ),
            ),
          ],
        );
      },
      child: CompositedTransformTarget(
        link: _layerLink,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                tooltip: 'Notifikasi',
                onPressed: _togglePanel,
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.notifications_none_outlined, size: 21),
              ),
              if (_countLoading)
                const Positioned(
                  right: 2,
                  top: 2,
                  child: SizedBox(
                    width: 9,
                    height: 9,
                    child: CircularProgressIndicator(strokeWidth: 1.5),
                  ),
                )
              else if (_unreadCount > 0)
                Positioned(
                  right: -3,
                  top: -3,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 17,
                      minHeight: 17,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFD92D20),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _unreadCount > 99 ? '99+' : '$_unreadCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationPanel extends StatelessWidget {
  const _NotificationPanel({
    required this.unreadCount,
    required this.notifications,
    required this.listLoading,
    required this.listError,
    required this.markingAll,
    required this.markingIds,
    required this.onClose,
    required this.onRetry,
    required this.onMarkAll,
    required this.onTap,
  });

  final int unreadCount;
  final List<AdminNotification> notifications;
  final bool listLoading;
  final String? listError;
  final bool markingAll;
  final Set<String> markingIds;
  final VoidCallback onClose;
  final Future<void> Function() onRetry;
  final VoidCallback onMarkAll;
  final ValueChanged<AdminNotification> onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 10,
      shadowColor: const Color(0x1A101828),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE6EAF0)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Text(
                          'Notifikasi',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (unreadCount > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF3FB),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$unreadCount belum dibaca',
                              style: const TextStyle(
                                color: Color(0xFF1769AA),
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: onClose,
                    icon: const Icon(Icons.close, size: 18),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE6EAF0)),
            if (unreadCount > 0)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: markingAll ? null : onMarkAll,
                  child: markingAll
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Tandai semua dibaca'),
                ),
              ),
            if (listLoading)
              const SizedBox(
                height: 150,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (listError != null)
              SizedBox(
                height: 170,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.wifi_off_outlined,
                          color: Color(0xFF667085),
                        ),
                        const SizedBox(height: 8),
                        Text(listError!, textAlign: TextAlign.center),
                        TextButton.icon(
                          onPressed: onRetry,
                          icon: const Icon(Icons.refresh, size: 17),
                          label: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (notifications.isEmpty)
              const SizedBox(
                height: 170,
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.notifications_none_outlined,
                          size: 26,
                          color: Color(0xFF98A2B3),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Belum ada notifikasi',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Notifikasi aktivitas penting akan muncul di sini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF667085),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 410),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: notifications.length,
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    indent: 58,
                    color: Color(0xFFF0F2F5),
                  ),
                  itemBuilder: (context, index) {
                    final item = notifications[index];
                    final isMarking = markingIds.contains(item.id);
                    return _NotificationTile(
                      notification: item,
                      isMarking: isMarking,
                      onTap: () => onTap(item),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.isMarking,
    required this.onTap,
  });

  final AdminNotification notification;
  final bool isMarking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isReport = notification.type == 'new_report';
    final icon = isReport
        ? Icons.assignment_outlined
        : Icons.mode_comment_outlined;
    final iconColor = isReport
        ? const Color(0xFF1769AA)
        : const Color(0xFF7A5AF8);
    return Material(
      color: notification.isRead ? Colors.white : const Color(0xFFF4F8FC),
      child: InkWell(
        onTap: isMarking ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: notification.isRead
                    ? const Color(0xFFF2F4F7)
                    : const Color(0xFFEAF3FB),
                child: Icon(icon, size: 17, color: iconColor),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: notification.isRead
                                  ? FontWeight.w500
                                  : FontWeight.w700,
                              color: const Color(0xFF101828),
                            ),
                          ),
                        ),
                        if (isMarking)
                          const SizedBox(
                            width: 13,
                            height: 13,
                            child: CircularProgressIndicator(strokeWidth: 1.5),
                          )
                        else if (!notification.isRead)
                          const Padding(
                            padding: EdgeInsets.only(left: 6),
                            child: CircleAvatar(
                              radius: 3,
                              backgroundColor: Color(0xFF1769AA),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      notification.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.35,
                        color: Color(0xFF475467),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _relativeTime(notification.createdAt),
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF667085),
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
}

String _relativeTime(DateTime? date) {
  if (date == null) return 'Waktu tidak tersedia';
  final difference = DateTime.now().difference(date.toLocal());
  if (difference.isNegative || difference.inMinutes < 1) return 'Baru saja';
  if (difference.inMinutes < 60) return '${difference.inMinutes} menit lalu';
  if (difference.inHours < 24) return '${difference.inHours} jam lalu';
  if (difference.inDays < 30) return '${difference.inDays} hari lalu';
  return '${(difference.inDays / 30).floor()} bulan lalu';
}
