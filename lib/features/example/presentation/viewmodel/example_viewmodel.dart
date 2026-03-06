import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/example_repository_impl.dart';
import '../../domain/example_repository.dart';

/// State class for the Example feature.
class ExampleState {
  final int counter;
  final bool isLoading;
  final String? errorMessage;

  const ExampleState({
    this.counter = 0,
    this.isLoading = false,
    this.errorMessage,
  });

  ExampleState copyWith({
    int? counter,
    bool? isLoading,
    String? errorMessage,
  }) {
    return ExampleState(
      counter: counter ?? this.counter,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

/// Provider for the ExampleRepository.
/// This creates the repository implementation with its dependencies.
final exampleRepositoryProvider = Provider<ExampleRepository>((ref) {
  final hiveService = ref.watch(hiveServiceProvider);
  return ExampleRepositoryImpl(hiveService: hiveService);
});

/// ViewModel provider for the Example feature.
/// This is the main provider that the View will interact with.
final exampleViewModelProvider =
    StateNotifierProvider<ExampleViewModel, ExampleState>((ref) {
  final repository = ref.watch(exampleRepositoryProvider);
  return ExampleViewModel(repository: repository);
});

/// ViewModel for the Example feature.
/// Contains all business logic and state management.
/// Does NOT know about widgets or UI.
class ExampleViewModel extends StateNotifier<ExampleState> {
  final ExampleRepository _repository;

  ExampleViewModel({
    required ExampleRepository repository,
  })  : _repository = repository,
        super(const ExampleState()) {
    _loadInitialData();
  }

  /// Load initial counter value from storage.
  Future<void> _loadInitialData() async {
    state = state.copyWith(isLoading: true);
    try {
      final counter = await _repository.getCounter();
      state = state.copyWith(counter: counter, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load counter: $e',
      );
    }
  }

  /// Increment the counter.
  Future<void> increment() async {
    try {
      final newValue = await _repository.incrementCounter();
      state = state.copyWith(counter: newValue);
    } catch (e) {
      state = state.copyWith(errorMessage: 'Failed to increment: $e');
    }
  }

  /// Decrement the counter.
  Future<void> decrement() async {
    try {
      final newValue = state.counter - 1;
      await _repository.saveCounter(newValue);
      state = state.copyWith(counter: newValue);
    } catch (e) {
      state = state.copyWith(errorMessage: 'Failed to decrement: $e');
    }
  }

  /// Reset the counter to 0.
  Future<void> reset() async {
    try {
      await _repository.resetCounter();
      state = state.copyWith(counter: 0);
    } catch (e) {
      state = state.copyWith(errorMessage: 'Failed to reset: $e');
    }
  }

  /// Clear any error message.
  void clearError() {
    state = state.copyWith(errorMessage: null);
  }
}
