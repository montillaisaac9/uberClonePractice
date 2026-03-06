/// Profile update request model for API calls.
class UpdateProfileRequestModel {
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String? country;
  final int? stateId;
  final String? city;
  final String? dateOfBirth;
  final String? gender;

  const UpdateProfileRequestModel({
    this.firstName,
    this.lastName,
    this.phone,
    this.country,
    this.stateId,
    this.city,
    this.dateOfBirth,
    this.gender,
  });

  /// Convert to JSON for API request (only non-null fields)
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (firstName != null) map['firstName'] = firstName;
    if (lastName != null) map['lastName'] = lastName;
    if (phone != null) map['phone'] = phone;
    if (country != null) map['country'] = country;
    if (stateId != null) map['stateId'] = stateId;
    if (city != null) map['city'] = city;
    if (dateOfBirth != null) map['dateOfBirth'] = dateOfBirth;
    if (gender != null) map['gender'] = gender;
    return map;
  }
}

/// Location selector model (country, state, city)
class LocationSelectorModel {
  final int id;
  final String name;

  const LocationSelectorModel({
    required this.id,
    required this.name,
  });

  factory LocationSelectorModel.fromJson(Map<String, dynamic> json) {
    return LocationSelectorModel(
      id: json['id'] as int,
      name: json['name'] as String,
    );
  }
}

/// Gender options
enum Gender {
  male('male', 'Masculino'),
  female('female', 'Femenino'),
  other('other', 'Otro'),
  preferNotToSay('prefer_not_to_say', 'Prefiero no decir');

  const Gender(this.value, this.label);
  
  final String value;
  final String label;
  
  static Gender? fromValue(String? value) {
    if (value == null) return null;
    return Gender.values.firstWhere(
      (g) => g.value == value,
      orElse: () => Gender.preferNotToSay,
    );
  }
}
