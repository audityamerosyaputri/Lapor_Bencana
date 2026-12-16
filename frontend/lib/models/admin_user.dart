class AdminUser {
  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.roleSlug,
    this.phone,
  });

  final int id;
  final String name;
  final String email;
  final String roleSlug;
  final String? phone;

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    final role = json['role'];
    return AdminUser(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      roleSlug: role is Map<String, dynamic>
          ? role['slug'] as String? ?? ''
          : '',
      phone: json['phone'] as String?,
    );
  }
}
