class AuthUser {
  const AuthUser({required this.id, required this.name, required this.email, required this.phone, this.roleSlug, this.dateOfBirth, this.address});
  final int id;
  final String name;
  final String email;
  final String phone;
  final String? roleSlug;
  final String? dateOfBirth;
  final String? address;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final role = json['role'];
    final roleMap = role is Map ? Map<String, dynamic>.from(role) : null;
    return AuthUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      roleSlug: roleMap?['slug'] as String?,
      dateOfBirth: json['date_of_birth'] as String?,
      address: json['address'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'email': email, 'phone': phone,
    'role': roleSlug == null ? null : {'slug': roleSlug},
    'date_of_birth': dateOfBirth,
    'address': address,
  };
}
