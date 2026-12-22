class AuthUser {
  const AuthUser({
    required this.id,
    required this.username,
    this.organizationId,
  });

  final int id;
  final String username;
  final int? organizationId;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] as num).toInt(),
      username: json['username'] as String,
      organizationId: (json['organization_id'] as num?)?.toInt(),
    );
  }
}
