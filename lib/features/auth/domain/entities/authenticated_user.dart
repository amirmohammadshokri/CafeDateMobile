class AuthenticatedUser {
  const AuthenticatedUser({
    required this.publicId,
    required this.userName,
    required this.roles,
    required this.permissions,
  });
  final String publicId;
  final String userName;
  final List<String> roles;
  final List<String> permissions;
}
