/// Parameters for user registration.
/// Pure domain object - no dependencies on data layer.
class RegisterParams {
  /// User's first name
  final String firstName;

  /// User's last name
  final String lastName;

  /// User's email address
  final String email;

  /// User's password (min 6 characters)
  final String password;

  const RegisterParams({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.password,
  });
}
