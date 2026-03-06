/// Form validators for authentication screens.
abstract class Validators {
  /// Validate required field
  static String? required(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return 'El $fieldName es requerido';
    }
    return null;
  }

  /// Validate email format
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El email es requerido';
    }
    
    // Simple email regex
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Por favor ingresa un email válido';
    }
    
    return null;
  }

  /// Validate password (minimum 6 characters)
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'La contraseña es requerida';
    }
    
    if (value.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres';
    }
    
    return null;
  }

  /// Validate confirm password matches password
  static String? confirmPassword(String? value, String? password) {
    if (value == null || value.isEmpty) {
      return 'Por favor confirma tu contraseña';
    }
    
    if (value != password) {
      return 'Las contraseñas no coinciden';
    }
    
    return null;
  }

  /// Validate phone number (optional, basic check)
  static String? phone(String? value, {bool required = false}) {
    if (value == null || value.trim().isEmpty) {
      if (required) {
        return 'El teléfono es requerido';
      }
      return null;
    }
    
    // Remove non-numeric characters for validation
    final digitsOnly = value.replaceAll(RegExp(r'[^\d]'), '');
    
    if (digitsOnly.length < 7) {
      return 'Por favor ingresa un teléfono válido';
    }
    
    return null;
  }

  /// Validate minimum length
  static String? minLength(String? value, int length, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return 'El $fieldName es requerido';
    }
    
    if (value.trim().length < length) {
      return 'El $fieldName debe tener al menos $length caracteres';
    }
    
    return null;
  }
}
