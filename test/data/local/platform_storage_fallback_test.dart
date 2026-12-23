import 'package:dressee/data/local/local.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('returns persistent storage when the opener succeeds', () async {
    final persistent = InMemoryLocalStorage();

    final storage = await createPlatformLocalStorage(
      createPersistent: () async => persistent,
    );

    expect(storage, same(persistent));
    expect(storage, isNot(isA<FallbackInMemoryLocalStorage>()));
  });

  test('falls back to in-memory storage with the failure reason', () async {
    final storage = await createPlatformLocalStorage(
      createPersistent: () async => throw StateError('disk unavailable'),
    );

    expect(storage, isA<FallbackInMemoryLocalStorage>());
    final fallback = storage as FallbackInMemoryLocalStorage;
    expect(fallback.reason, contains('disk unavailable'));
    await fallback.write('key', 'value');
    expect(await fallback.read('key'), 'value');
  });

  test('LocalErrorLog keeps entries and enforces the cap', () {
    final log = LocalErrorLog(maxEntries: 2);

    log.record('first', details: 'one', at: DateTime.utc(2026, 1, 1));
    log.record('second', details: 'two', at: DateTime.utc(2026, 1, 2));
    log.record('third', details: 'three', at: DateTime.utc(2026, 1, 3));

    expect(log.entries.map((entry) => entry.message), <String>[
      'second',
      'third',
    ]);
    expect(log.entries.last.details, 'three');
    expect(log.entries.last.timestamp, DateTime.utc(2026, 1, 3));
  });
}
