import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/profile_remote_datasource.dart';
import '../../data/models/profile_models.dart';

/// Provider for profile remote data source
final profileRemoteDataSourceProvider = Provider<ProfileRemoteDataSource>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return ProfileRemoteDataSource(dioClient);
});

/// Profile wizard state
class ProfileWizardState {
  /// Current step index (0-based)
  final int currentStep;
  
  /// Total number of steps
  final int totalSteps;
  
  /// Phone number
  final String? phone;
  
  /// Selected country
  final LocationSelectorModel? country;
  
  /// Selected state
  final LocationSelectorModel? state;
  
  /// Selected city (text input)
  final String? city;
  
  /// Date of birth
  final DateTime? dateOfBirth;
  
  /// Gender
  final Gender? gender;
  
  /// Available countries
  final List<LocationSelectorModel> countries;
  
  /// Available states for selected country
  final List<LocationSelectorModel> states;
  
  /// Loading state
  final bool isLoading;
  
  /// Error message
  final String? errorMessage;
  
  /// Whether wizard is complete
  final bool isComplete;

  const ProfileWizardState({
    this.currentStep = 0,
    this.totalSteps = 4,
    this.phone,
    this.country,
    this.state,
    this.city,
    this.dateOfBirth,
    this.gender,
    this.countries = const [],
    this.states = const [],
    this.isLoading = false,
    this.errorMessage,
    this.isComplete = false,
  });

  ProfileWizardState copyWith({
    int? currentStep,
    String? phone,
    LocationSelectorModel? country,
    LocationSelectorModel? state,
    String? city,
    DateTime? dateOfBirth,
    Gender? gender,
    List<LocationSelectorModel>? countries,
    List<LocationSelectorModel>? states,
    bool? isLoading,
    String? errorMessage,
    bool? isComplete,
    bool clearPhone = false,
    bool clearCountry = false,
    bool clearState = false,
    bool clearCity = false,
    bool clearDateOfBirth = false,
    bool clearGender = false,
    bool clearError = false,
  }) {
    return ProfileWizardState(
      currentStep: currentStep ?? this.currentStep,
      totalSteps: totalSteps,
      phone: clearPhone ? null : (phone ?? this.phone),
      country: clearCountry ? null : (country ?? this.country),
      state: clearState ? null : (state ?? this.state),
      city: clearCity ? null : (city ?? this.city),
      dateOfBirth: clearDateOfBirth ? null : (dateOfBirth ?? this.dateOfBirth),
      gender: clearGender ? null : (gender ?? this.gender),
      countries: countries ?? this.countries,
      states: states ?? this.states,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isComplete: isComplete ?? this.isComplete,
    );
  }
  
  /// Get step titles
  static const List<String> stepTitles = [
    'Teléfono',
    'Ubicación',
    'Datos Personales',
    'Completar',
  ];
  
  /// Get current step title
  String get currentStepTitle => stepTitles[currentStep];
  
  /// Check if can go to next step
  bool get canGoNext => currentStep < totalSteps - 1;
  
  /// Check if can go to previous step
  bool get canGoBack => currentStep > 0;
  
  /// Get progress percentage (0.0 to 1.0)
  double get progress => (currentStep + 1) / totalSteps;
}

/// Provider for profile wizard state
final profileWizardProvider = StateNotifierProvider<ProfileWizardNotifier, ProfileWizardState>((ref) {
  return ProfileWizardNotifier(ref);
});

/// Profile wizard state notifier
class ProfileWizardNotifier extends StateNotifier<ProfileWizardState> {
  final Ref _ref;

  ProfileWizardNotifier(this._ref) : super(const ProfileWizardState()) {
    _loadCountries();
  }

  /// Load countries on init
  Future<void> _loadCountries() async {
    state = state.copyWith(isLoading: true, clearError: true);
    
    try {
      final dataSource = _ref.read(profileRemoteDataSourceProvider);
      final countries = await dataSource.getCountries();
      
      state = state.copyWith(
        countries: countries,
        isLoading: false,
      );
    } catch (e) {
      debugPrint('[ProfileWizard] Error loading countries: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error al cargar países',
      );
    }
  }

  /// Load states for a country
  Future<void> loadStates(int countryId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    
    try {
      final dataSource = _ref.read(profileRemoteDataSourceProvider);
      final states = await dataSource.getStates(countryId);
      
      state = state.copyWith(
        states: states,
        isLoading: false,
        clearState: true,
        clearCity: true,
      );
    } catch (e) {
      debugPrint('[ProfileWizard] Error loading states: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error al cargar estados',
      );
    }
  }

  /// Go to next step
  void nextStep() {
    if (state.canGoNext) {
      state = state.copyWith(currentStep: state.currentStep + 1);
    }
  }

  /// Go to previous step
  void previousStep() {
    if (state.canGoBack) {
      state = state.copyWith(currentStep: state.currentStep - 1);
    }
  }

  /// Go to specific step
  void goToStep(int step) {
    if (step >= 0 && step < state.totalSteps) {
      state = state.copyWith(currentStep: step);
    }
  }

  /// Update phone
  void setPhone(String? phone) {
    state = state.copyWith(phone: phone, clearPhone: phone == null);
  }

  /// Update country
  void setCountry(LocationSelectorModel? country) {
    state = state.copyWith(
      country: country,
      clearCountry: country == null,
      clearState: true,
      clearCity: true,
      states: [],
    );
    
    if (country != null) {
      loadStates(country.id);
    }
  }

  /// Update state
  void setState(LocationSelectorModel? stateModel) {
    state = state.copyWith(
      state: stateModel,
      clearState: stateModel == null,
      clearCity: true,
    );
  }

  /// Update city
  void setCity(String? city) {
    state = state.copyWith(city: city, clearCity: city == null);
  }

  /// Update date of birth
  void setDateOfBirth(DateTime? date) {
    state = state.copyWith(dateOfBirth: date, clearDateOfBirth: date == null);
  }

  /// Update gender
  void setGender(Gender? gender) {
    state = state.copyWith(gender: gender, clearGender: gender == null);
  }

  /// Skip wizard
  void skip() {
    state = state.copyWith(isComplete: true);
  }

  /// Complete wizard and save profile
  Future<bool> complete() async {
    state = state.copyWith(isLoading: true, clearError: true);
    
    try {
      final dataSource = _ref.read(profileRemoteDataSourceProvider);
      
      // Build update request with all non-null values
      final request = UpdateProfileRequestModel(
        phone: state.phone,
        country: state.country?.name,
        stateId: state.state?.id,
        city: state.city,
        dateOfBirth: state.dateOfBirth?.toIso8601String().split('T').first,
        gender: state.gender?.value,
      );
      
      await dataSource.updateProfile(request);
      
      state = state.copyWith(
        isLoading: false,
        isComplete: true,
      );
      
      return true;
    } catch (e) {
      debugPrint('[ProfileWizard] Error saving profile: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error al guardar perfil',
      );
      return false;
    }
  }

  /// Reset wizard
  void reset() {
    state = const ProfileWizardState();
    _loadCountries();
  }

  /// Clear error
  void clearError() {
    state = state.copyWith(clearError: true);
  }
}
