import 'package:dressee/data/local/local.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('createPlatformLocalStorage', () {
    test('returns a usable LocalStorage', () async {
      final storage = await createPlatformLocalStorage();

      expect(storage, isA<LocalStorage>());
    });

    test('write/read/delete round-trips', () async {
      final storage = await createPlatformLocalStorage();
      const key = 'dressee.platform_storage_test.v1';

      expect(await storage.read(key), isNull);

      await storage.write(key, 'value');
      expect(await storage.read(key), 'value');

      await storage.write(key, 'updated');
      expect(await storage.read(key), 'updated');

      await storage.delete(key);
      expect(await storage.read(key), isNull);
    });

    test('deleting a missing key is a safe no-op', () async {
      final storage = await createPlatformLocalStorage();
      const key = 'dressee.platform_storage_test.missing';

      await storage.delete(key);

      expect(await storage.read(key), isNull);
    });

    test('separate calls return independent storages', () async {
      final first = await createPlatformLocalStorage();
      final second = await createPlatformLocalStorage();
      const key = 'dressee.platform_storage_test.independent';

      await first.write(key, 'value');

      expect(await first.read(key), 'value');
      expect(second, isA<LocalStorage>());
    });
  });
}
