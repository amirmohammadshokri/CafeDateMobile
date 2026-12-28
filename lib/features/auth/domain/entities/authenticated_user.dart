import 'registration_path.dart';

class AuthenticatedUser {
  const AuthenticatedUser({
    required this.publicId,
    required this.userName,
    required this.roles,
    required this.permissions,
    this.registrationPath = RegistrationPath.personal,
  });
  final String publicId;
  final String userName;
  final List<String> roles;
  final List<String> permissions;
  final RegistrationPath registrationPath;
  bool get isVenueOwner =>
      registrationPath == RegistrationPath.venueOwner ||
      roles.any((role) => role.toLowerCase() == 'businessowner');
}
