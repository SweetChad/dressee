import 'local_storage.dart';

/// A map-backed [LocalStorage] for tests and ephemeral runs.
class InMemoryLocalStorage implements LocalStorage {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> read(String key) async {
    final value = _values[key];
    return value == null ? null : String.fromCharCodes(value.codeUnits);
  }

  @override
  Future<void> write(String key, String value) async {
    _values[key] = String.fromCharCodes(value.codeUnits);
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}
