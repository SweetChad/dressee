import 'in_memory_local_storage.dart';
import 'local_storage.dart';

/// Creates a [LocalStorage] for the current platform.
///
/// The conditional export selects the IO implementation on native platforms
/// and the browser implementation on the web. Everything else falls back to an
/// in-memory store.
Future<LocalStorage> createPlatformLocalStorage() async =>
    InMemoryLocalStorage();
