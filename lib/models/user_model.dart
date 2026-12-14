class UserModel {
  final String id;
  final String name;
  final String email;
  final List<String> roles;
  final DateTime? disclaimerAcceptedAt;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.roles = const ['USER'],
    this.disclaimerAcceptedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['user_id'] ?? json['id'] ?? '').toString(),
      name: (json['display_name'] ?? json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      roles: (json['roles'] as List<dynamic>? ?? ['USER'])
          .map((e) => e.toString())
          .toList(),
      disclaimerAcceptedAt: json['disclaimer_accepted_at'] != null
          ? DateTime.tryParse(json['disclaimer_accepted_at'].toString())
          : null,
    );
  }

  String get firstName {
    final t = name.trim();
    return t.isEmpty ? 'there' : t.split(' ').first;
  }

  String get initial =>
      name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
}
