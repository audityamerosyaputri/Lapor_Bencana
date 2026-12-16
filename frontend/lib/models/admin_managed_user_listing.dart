import 'admin_managed_user.dart';

class AdminManagedUserListing {
  const AdminManagedUserListing({
    required this.users,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  final List<AdminManagedUser> users;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  factory AdminManagedUserListing.fromJson(Map<String, dynamic> json) {
    final rawUsers = json['data'];
    return AdminManagedUserListing(
      users: rawUsers is List
          ? rawUsers
                .whereType<Map<String, dynamic>>()
                .map(AdminManagedUser.fromJson)
                .toList(growable: false)
          : const [],
      currentPage: _number(json['current_page'], 1),
      lastPage: _number(json['last_page'], 1),
      perPage: _number(json['per_page'], 15),
      total: _number(json['total'], 0),
    );
  }

  static int _number(dynamic value, int fallback) =>
      value is int ? value : int.tryParse(value?.toString() ?? '') ?? fallback;
}
