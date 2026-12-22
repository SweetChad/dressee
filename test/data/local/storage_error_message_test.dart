import 'package:dressee/data/local/local_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps quota errors to a clear browser storage message', () {
    expect(
      storageErrorMessage(const StorageQuotaException(), 'fallback'),
      'Недостаточно места в браузере. Удалите лишние фото и сделайте '
      'резервную копию.',
    );
  });

  test('maps unavailable storage errors to a clear message', () {
    expect(
      storageErrorMessage(const StorageUnavailableException(), 'fallback'),
      'Хранилище браузера недоступно. Проверьте настройки приватности.',
    );
  });

  test('keeps the caller fallback for unrelated errors', () {
    expect(storageErrorMessage(StateError('boom'), 'fallback'), 'fallback');
  });
}
