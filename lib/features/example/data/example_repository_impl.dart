import 'package:hive/hive.dart';

import '../../../core/storage/hive_service.dart';
import '../domain/example_repository.dart';

/// Implementation of ExampleRepository.
/// This class handles the actual data operations using Hive.
class ExampleRepositoryImpl implements ExampleRepository {
  final HiveService _hiveService;

  static const String _boxName = 'example';
  static const String _counterKey = 'counter';

  ExampleRepositoryImpl({
    required HiveService hiveService,
  }) : _hiveService = hiveService;

  /// Initialize the repository by opening the Hive box.
  Future<void> init() async {
    await _hiveService.openBox<int>(_boxName);
  }

  Box<int> get _box => _hiveService.getBox<int>(_boxName);

  @override
  Future<int> getCounter() async {
    // Ensure box is open
    if (!_hiveService.isBoxOpen(_boxName)) {
      await init();
    }
    return _box.get(_counterKey, defaultValue: 0) ?? 0;
  }

  @override
  Future<void> saveCounter(int value) async {
    if (!_hiveService.isBoxOpen(_boxName)) {
      await init();
    }
    await _box.put(_counterKey, value);
  }

  @override
  Future<int> incrementCounter() async {
    final currentValue = await getCounter();
    final newValue = currentValue + 1;
    await saveCounter(newValue);
    return newValue;
  }

  @override
  Future<void> resetCounter() async {
    await saveCounter(0);
  }
}
