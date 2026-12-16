import '../models/admin_notification.dart';
import 'admin_api_client.dart';

class AdminNotificationsRepository {
  AdminNotificationsRepository({AdminApiClient? api})
    : _api = api ?? AdminApiClient();

  final AdminApiClient _api;

  Future<List<AdminNotification>> fetchNotifications(String token) async {
    final response = await _api.get(
      '/admin/notifications?per_page=20',
      token: token,
    );
    final data = response['data'];
    final notifications = data is Map<String, dynamic>
        ? data['notifications']
        : null;
    final items = notifications is Map<String, dynamic>
        ? notifications['data']
        : notifications;
    if (items is! List) {
      throw const AdminApiException('Format daftar notifikasi tidak dikenali.');
    }
    return items
        .whereType<Map<String, dynamic>>()
        .map(AdminNotification.fromJson)
        .toList(growable: true);
  }

  Future<int> fetchUnreadCount(String token) async {
    final response = await _api.get(
      '/admin/notifications/unread-count',
      token: token,
    );
    final data = response['data'];
    final count = data is Map<String, dynamic> ? data['count'] : null;
    if (count is int) return count;
    if (count is num) return count.toInt();
    throw const AdminApiException('Format jumlah notifikasi tidak dikenali.');
  }

  Future<void> markRead(String token, String notificationId) async {
    await _api.patch(
      '/admin/notifications/${Uri.encodeComponent(notificationId)}/read',
      token: token,
    );
  }

  Future<void> markAllRead(String token) async {
    await _api.patch('/admin/notifications/read-all', token: token);
  }
}
