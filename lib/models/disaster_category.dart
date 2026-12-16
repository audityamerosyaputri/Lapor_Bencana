class DisasterCategory {
  const DisasterCategory({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    required this.isActive,
  });

  final int id;
  final String name;
  final String slug;
  final String? description;
  final bool isActive;

  factory DisasterCategory.fromJson(Map<String, dynamic> json) =>
      DisasterCategory(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '',
        slug: json['slug'] as String? ?? '',
        description: json['description'] as String?,
        isActive: json['is_active'] as bool? ?? true,
      );
}
