import 'package:hive/hive.dart';

/// Service wrapper for Hive local storage operations.
/// All local storage access should go through this service.
class HiveService {
  /// Open a box with the given name.
  Future<Box<T>> openBox<T>(String name) async {
    if (Hive.isBoxOpen(name)) {
      return Hive.box<T>(name);
    }
    return Hive.openBox<T>(name);
  }

  /// Get an already opened box.
  Box<T> getBox<T>(String name) => Hive.box<T>(name);

  /// Check if a box is open.
  bool isBoxOpen(String name) => Hive.isBoxOpen(name);

  /// Close a specific box.
  Future<void> closeBox(String name) async {
    if (Hive.isBoxOpen(name)) {
      await Hive.box(name).close();
    }
  }

  /// Close all open boxes.
  Future<void> closeAllBoxes() async {
    await Hive.close();
  }

  /// Delete a box from disk.
  Future<void> deleteBox(String name) async {
    await Hive.deleteBoxFromDisk(name);
  }

  /// Clear all data from a box.
  Future<void> clearBox(String name) async {
    if (Hive.isBoxOpen(name)) {
      await Hive.box(name).clear();
    }
  }

  /// Clear all data from all known boxes.
  /// Note: Uses Box<String> as all our boxes store JSON strings.
  Future<void> clearAllData() async {
    final boxes = [
      HiveBoxes.settings,
      HiveBoxes.cache,
      HiveBoxes.user,
      HiveBoxes.auth,
      HiveBoxes.transport,
    ];

    for (final boxName in boxes) {
      await _clearBoxSafely(boxName);
    }
  }

  /// Clear only auth-related data (tokens and user).
  /// This is the preferred method for logout.
  Future<void> clearAuthData() async {
    await _clearBoxSafely(HiveBoxes.auth);
  }

  /// Safely clear a box, handling type mismatches by deleting from disk.
  Future<void> _clearBoxSafely(String boxName) async {
    try {
      if (Hive.isBoxOpen(boxName)) {
        // Box already open - just clear it
        await Hive.box(boxName).clear();
      } else {
        // Try to open as Box<String> (our standard type), clear, and close
        final box = await Hive.openBox<String>(boxName);
        await box.clear();
        await box.close();
      }
    } catch (e) {
      // If type mismatch or other error, delete the box entirely from disk
      try {
        await Hive.deleteBoxFromDisk(boxName);
      } catch (_) {
        // Ignore - box might not exist on disk
      }
    }
  }

  // Generic CRUD operations

  /// Get a value from a box.
  T? getValue<T>(String boxName, dynamic key, {T? defaultValue}) {
    return Hive.box<T>(boxName).get(key, defaultValue: defaultValue);
  }

  /// Put a value in a box.
  Future<void> putValue<T>(String boxName, dynamic key, T value) async {
    await Hive.box<T>(boxName).put(key, value);
  }

  /// Delete a value from a box.
  Future<void> deleteValue(String boxName, dynamic key) async {
    await Hive.box(boxName).delete(key);
  }

  /// Get all values from a box.
  List<T> getAllValues<T>(String boxName) {
    return Hive.box<T>(boxName).values.toList();
  }

  /// Check if a key exists in a box.
  bool containsKey(String boxName, dynamic key) {
    return Hive.box(boxName).containsKey(key);
  }
}

/// Box names constants to avoid typos.
abstract class HiveBoxes {
  static const String settings = 'settings';
  static const String cache = 'cache';
  static const String user = 'user';
  static const String auth = 'auth';
  static const String transport = 'transport';
  static const String savedAddresses = 'saved_addresses';
}
