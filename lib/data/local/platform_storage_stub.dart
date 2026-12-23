import 'in_memory_local_storage.dart';
import 'local_storage.dart';

/// Creates a [LocalStorage] for the current platform.
///
/// The conditional export selects the IO implementation on native platforms
/// and the browser implementation on the web. Everything else falls back to an
/// in-memory store that warns about missing persistence.
Future<LocalStorage> createPlatformLocalStorage({
  Future<LocalStorage> Function()? createPersistent,
}) async {
  if (createPersistent != null) {
    try {
      return await createPersistent();
    } on Object catch (error) {
      return FallbackInMemoryLocalStorage('$error');
    }
  }
  return FallbackInMemoryLocalStorage(
    'Платформа не поддерживает постоянное локальное хранилище',
  );
}
