class AdminManagedUser {
  const AdminManagedUser({
    required this.id,
    required this.name,
    required this.email,
    required this.isActive,
    this.phone,
    this.dateOfBirth,
    this.address,
    this.roleId,
    this.roleName,
    this.roleSlug,
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final DateTime? dateOfBirth;
  final String? address;
  final int? roleId;
  final String? roleName;
  final String? roleSlug;
  final bool isActive;

  factory AdminManagedUser.fromJson(Map<String, dynamic> json) {
    final role = json['role'];
    final roleMap = role is Map<String, dynamic> ? role : null;
    return AdminManagedUser(
      id: _asInt(json['id']) ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      dateOfBirth: DateTime.tryParse(json['date_of_birth']?.toString() ?? ''),
      address: json['address']?.toString(),
      roleId: _asInt(json['role_id']) ?? _asInt(roleMap?['id']),
      roleName: roleMap?['name']?.toString(),
      roleSlug: roleMap?['slug']?.toString(),
      isActive: _asBool(json['is_active']) ?? true,
    );
  }

  static int? _asInt(dynamic value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  static bool? _asBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      if (value == '1' || value.toLowerCase() == 'true') return true;
      if (value == '0' || value.toLowerCase() == 'false') return false;
    }
    return null;
  }
}

class AdminManagedRole {
  const AdminManagedRole({
    required this.id,
    required this.name,
    required this.slug,
  });

  final int id;
  final String name;
  final String slug;
}
