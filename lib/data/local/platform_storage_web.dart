// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;

import 'in_memory_local_storage.dart';
import 'local_storage.dart';

/// Creates a browser [LocalStorage] backed by `window.localStorage`.
///
/// Browsers can deny access to local storage (private mode, disabled storage),
/// so any failure falls back to an in-memory store instead of crashing.
Future<LocalStorage> createPlatformLocalStorage() async {
  try {
    return WebLocalStorage();
  } catch (_) {
    return InMemoryLocalStorage();
  }
}

/// A [LocalStorage] that stores every value as a string in browser storage.
class WebLocalStorage implements LocalStorage {
  WebLocalStorage({html.Storage? storage})
    : _storage = storage ?? html.window.localStorage;

  final html.Storage _storage;

  @override
  Future<String?> read(String key) async {
    try {
      return _storage[key];
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      _storage[key] = value;
    } catch (_) {
      // Ignore quota and security errors; data simply is not persisted.
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      _storage.remove(key);
    } catch (_) {
      // Ignore security errors; a missing key is equivalent to absent data.
    }
  }
}
