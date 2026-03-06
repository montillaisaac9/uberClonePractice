/// Register request model for API calls.
/// Only includes required fields for simplified registration.
class RegisterRequestModel {
  /// User's first name
  final String firstName;

  /// User's last name (note: API expects 'lastname' not 'lastName')
  final String lastname;

  /// User's email address
  final String email;

  /// User's password (min 6 characters)
  final String password;

  const RegisterRequestModel({
    required this.firstName,
    required this.lastname,
    required this.email,
    required this.password,
  });

  /// Convert to JSON for API request
  Map<String, dynamic> toJson() => {
        'firstName': firstName.trim(),
        'lastname': lastname.trim(),
        'email': email.toLowerCase().trim(),
        'password': password,
      };
}
