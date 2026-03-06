import '../../../../core/network/dio_client.dart';
import '../../../../core/config/api_config.dart';
import 'models/profile_models.dart';

/// Profile API endpoints
abstract class ProfileEndpoints {
  static String get profile => ApiConfig.endpoint('/customer/profile');
  static String get profilePhoto => ApiConfig.endpoint('/customer/profile/photo');
  static String get countries => ApiConfig.endpoint('/auth/countries');
  static String get states => ApiConfig.endpoint('/auth/states');
  static String get cities => ApiConfig.endpoint('/auth/cities');
}

/// Remote data source for profile API calls.
class ProfileRemoteDataSource {
  final DioClient _dioClient;

  ProfileRemoteDataSource(this._dioClient);

  /// Update user profile
  Future<Map<String, dynamic>> updateProfile(UpdateProfileRequestModel request) async {
    final response = await _dioClient.put<Map<String, dynamic>>(
      ProfileEndpoints.profile,
      data: request.toJson(),
    );
    
    // Return the data portion of the response
    if (response.data!.containsKey('data')) {
      return response.data!['data'] as Map<String, dynamic>;
    }
    return response.data!;
  }

  /// Get all countries
  Future<List<LocationSelectorModel>> getCountries() async {
    final response = await _dioClient.get<Map<String, dynamic>>(
      ProfileEndpoints.countries,
    );
    
    final data = response.data!.containsKey('data')
        ? response.data!['data'] as List
        : response.data!['countries'] as List? ?? [];
    
    return data
        .map((json) => LocationSelectorModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Get states by country ID
  Future<List<LocationSelectorModel>> getStates(int countryId) async {
    final response = await _dioClient.get<Map<String, dynamic>>(
      ProfileEndpoints.states,
      queryParameters: {'countryId': countryId},
    );
    
    final data = response.data!.containsKey('data')
        ? response.data!['data'] as List
        : response.data!['states'] as List? ?? [];
    
    return data
        .map((json) => LocationSelectorModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Get cities by state ID
  Future<List<LocationSelectorModel>> getCities(int stateId) async {
    final response = await _dioClient.get<Map<String, dynamic>>(
      ProfileEndpoints.cities,
      queryParameters: {'stateId': stateId},
    );
    
    final data = response.data!.containsKey('data')
        ? response.data!['data'] as List
        : response.data!['cities'] as List? ?? [];
    
    return data
        .map((json) => LocationSelectorModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}
