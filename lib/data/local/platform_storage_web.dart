// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;

import 'in_memory_local_storage.dart';
import 'local_storage.dart';

/// Creates a browser [LocalStorage] backed by `window.localStorage`.
///
/// Browsers can deny access to local storage (private mode, disabled storage),
/// so any failure falls back to an in-memory store that keeps [reason] instead
/// of crashing.
Future<LocalStorage> createPlatformLocalStorage({
  Future<LocalStorage> Function()? createPersistent,
}) async {
  try {
    return await (createPersistent ?? _openWebStorage)();
  } on Object catch (error) {
    return FallbackInMemoryLocalStorage('$error');
  }
}

Future<LocalStorage> _openWebStorage() async => WebLocalStorage();

/// A [LocalStorage] that stores every value as a string in browser storage.
class WebLocalStorage implements LocalStorage {
  WebLocalStorage({html.Storage? storage})
    : _storage = storage ?? html.window.localStorage;

  final html.Storage _storage;

  @override
  Future<String?> read(String key) async {
    try {
      return _storage[key];
    } on Object catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      _storage[key] = value;
    } on html.DomException catch (error) {
      if (error.name == 'QuotaExceededError' ||
          error.name == 'NS_ERROR_DOM_QUOTA_REACHED') {
        throw const StorageQuotaException();
      }
      throw StorageUnavailableException(error.message);
    } on Object catch (error) {
      throw StorageUnavailableException('$error');
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      _storage.remove(key);
    } on Object catch (_) {
      // Ignore security errors; a missing key is equivalent to absent data.
    }
  }
}
