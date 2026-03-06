/// Abstract repository interface for Example feature.
/// This defines the contract that the data layer must implement.
/// The ViewModel depends on this interface, not the implementation.
abstract class ExampleRepository {
  /// Get the current counter value from storage.
  Future<int> getCounter();

  /// Save the counter value to storage.
  Future<void> saveCounter(int value);

  /// Increment the counter by 1.
  Future<int> incrementCounter();

  /// Reset the counter to 0.
  Future<void> resetCounter();
}
