import 'dart:convert';
import 'dart:io';

import 'package:dressee/data/local/file_local_storage.dart';
import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const wardrobeKey = 'dressee.wardrobe.v1';
  const outfitsKey = 'dressee.outfits.v1';
  final baseCreatedAt = DateTime.utc(2026, 12, 14, 9, 30, 15);

  WardrobeItem buildItem({
    String id = 'item-1',
    String name = 'White shirt',
    DateTime? createdAt,
  }) {
    return WardrobeItem(
      id: id,
      name: name,
      category: ItemCategory.top,
      colors: const ['#FFFFFF'],
      seasons: const {Season.summer, Season.spring},
      formality: Formality.casual,
      pattern: Pattern.solid,
      photoPath: '/photos/shirt.jpg',
      createdAt: createdAt ?? baseCreatedAt,
      tags: const ['basic'],
    );
  }

  Outfit buildOutfit({
    String id = 'outfit-1',
    String name = 'Summer walk',
    DateTime? createdAt,
    DateTime? lastShownAt,
  }) {
    return Outfit(
      id: id,
      name: name,
      itemIds: const ['item-1', 'item-2'],
      context: const OutfitContext(
        season: Season.summer,
        weather: Weather.sunny,
        dayPart: DayPart.day,
      ),
      createdAt: createdAt ?? baseCreatedAt,
      lastShownAt: lastShownAt,
      photoPath: '/photos/outfit.jpg',
    );
  }

  group('InMemoryLocalStorage', () {
    test('reads back what was written', () async {
      final storage = InMemoryLocalStorage();

      await storage.write('key', 'value');

      expect(await storage.read('key'), 'value');
    });

    test('returns null for a missing key', () async {
      final storage = InMemoryLocalStorage();

      expect(await storage.read('missing'), isNull);
    });

    test('overwrites an existing key', () async {
      final storage = InMemoryLocalStorage();

      await storage.write('key', 'first');
      await storage.write('key', 'second');

      expect(await storage.read('key'), 'second');
    });

    test('deletes a key', () async {
      final storage = InMemoryLocalStorage();
      await storage.write('key', 'value');

      await storage.delete('key');

      expect(await storage.read('key'), isNull);
    });

    test('deleting a missing key is a safe no-op', () async {
      final storage = InMemoryLocalStorage();

      await storage.delete('missing');

      expect(await storage.read('missing'), isNull);
    });
  });

  group('LocalWardrobeRepository', () {
    test('starts empty when nothing was stored', () async {
      final repository = LocalWardrobeRepository(
        storage: InMemoryLocalStorage(),
      );

      expect(await repository.getAll(), isEmpty);
      expect(await repository.getById('missing'), isNull);
    });

    test('saves an item and reads it back by id', () async {
      final repository = LocalWardrobeRepository(
        storage: InMemoryLocalStorage(),
      );
      final item = buildItem();

      await repository.save(item);

      expect(await repository.getById(item.id), item);
      expect(await repository.getAll(), [item]);
    });

    test('survives a restart over the same storage', () async {
      final storage = InMemoryLocalStorage();
      final item = buildItem();

      await LocalWardrobeRepository(storage: storage).save(item);
      final restarted = LocalWardrobeRepository(storage: storage);

      expect(await restarted.getAll(), [item]);
      expect(await restarted.getById(item.id), item);
    });

    test('save is an upsert by id', () async {
      final storage = InMemoryLocalStorage();
      final repository = LocalWardrobeRepository(storage: storage);
      final original = buildItem();
      final updated = original.copyWith(name: 'Linen shirt');

      await repository.save(original);
      await repository.save(updated);

      final restarted = LocalWardrobeRepository(storage: storage);
      final all = await restarted.getAll();
      expect(all, hasLength(1));
      expect(all.single, updated);
    });

    test('delete persists across restarts', () async {
      final storage = InMemoryLocalStorage();
      final item = buildItem();
      await LocalWardrobeRepository(storage: storage).save(item);

      await LocalWardrobeRepository(storage: storage).delete(item.id);

      final restarted = LocalWardrobeRepository(storage: storage);
      expect(await restarted.getAll(), isEmpty);
      expect(await restarted.getById(item.id), isNull);
    });

    test('deleting a missing item is a safe no-op', () async {
      final storage = InMemoryLocalStorage();
      final item = buildItem();
      final repository = LocalWardrobeRepository(storage: storage);
      await repository.save(item);

      await repository.delete('does-not-exist');

      expect(await repository.getAll(), [item]);
    });

    test('corrupt JSON yields empty read-only repository without throwing',
        () async {
      final storage = InMemoryLocalStorage();
      const raw = 'this is not json';
      await storage.write(wardrobeKey, raw);
      final repository = LocalWardrobeRepository(storage: storage);

      expect(await repository.getAll(), isEmpty);
      expect(await repository.getById('item-1'), isNull);
      await expectLater(
        repository.save(buildItem()),
        throwsA(isA<LocalStorageReadOnlyException>()),
      );
      await expectLater(
        repository.delete('item-1'),
        throwsA(isA<LocalStorageReadOnlyException>()),
      );
      expect(await storage.read(wardrobeKey), raw);
    });

    test('wrong JSON shape yields an empty list without throwing', () async {
      final storage = InMemoryLocalStorage();
      await storage.write(wardrobeKey, jsonEncode({'not': 'a list'}));
      final repository = LocalWardrobeRepository(storage: storage);

      expect(await repository.getAll(), isEmpty);
    });

    test('broken entries yield an empty list without throwing', () async {
      final storage = InMemoryLocalStorage();
      await storage.write(
        wardrobeKey,
        jsonEncode([
          {'id': 'broken'},
        ]),
      );
      final repository = LocalWardrobeRepository(storage: storage);

      expect(await repository.getAll(), isEmpty);
    });

    test('a write after corruption is rejected and keeps the broken data',
        () async {
      final storage = InMemoryLocalStorage();
      const raw = 'broken';
      await storage.write(wardrobeKey, raw);
      final repository = LocalWardrobeRepository(storage: storage);
      final item = buildItem();

      await expectLater(
        repository.save(item),
        throwsA(isA<LocalStorageReadOnlyException>()),
      );
      expect(await storage.read(wardrobeKey), raw);
      final restarted = LocalWardrobeRepository(storage: storage);
      expect(await restarted.getAll(), isEmpty);
    });

    test('sorts by createdAt ascending then id ascending', () async {
      final repository = LocalWardrobeRepository(
        storage: InMemoryLocalStorage(),
      );
      final late = buildItem(
        id: 'd',
        createdAt: baseCreatedAt.add(const Duration(days: 1)),
      );
      final sameTimeB = buildItem(id: 'b', createdAt: baseCreatedAt);
      final sameTimeA = buildItem(id: 'a', createdAt: baseCreatedAt);
      final early = buildItem(
        id: 'z',
        createdAt: baseCreatedAt.subtract(const Duration(days: 1)),
      );

      await repository.save(late);
      await repository.save(sameTimeB);
      await repository.save(sameTimeA);
      await repository.save(early);

      final all = await repository.getAll();
      expect(all.map((item) => item.id).toList(), ['z', 'a', 'b', 'd']);
    });

    test('getAll result cannot be mutated by the caller', () async {
      final repository = LocalWardrobeRepository(
        storage: InMemoryLocalStorage(),
      );
      await repository.save(buildItem());

      final all = await repository.getAll();
      expect(() => all.add(buildItem(id: 'item-2')), throwsUnsupportedError);
      expect(() => all.clear(), throwsUnsupportedError);
    });
  });

  group('LocalOutfitRepository', () {
    test('starts empty when nothing was stored', () async {
      final repository = LocalOutfitRepository(
        storage: InMemoryLocalStorage(),
      );

      expect(await repository.getAll(), isEmpty);
      expect(await repository.getById('missing'), isNull);
    });

    test('saves an outfit and survives a restart', () async {
      final storage = InMemoryLocalStorage();
      final outfit = buildOutfit();

      await LocalOutfitRepository(storage: storage).save(outfit);
      final restarted = LocalOutfitRepository(storage: storage);

      expect(await restarted.getAll(), [outfit]);
      expect(await restarted.getById(outfit.id), outfit);
    });

    test('markShown persists across restarts', () async {
      final storage = InMemoryLocalStorage();
      final outfit = buildOutfit();
      final shownAt = DateTime.utc(2026, 12, 20, 18, 0);
      await LocalOutfitRepository(storage: storage).save(outfit);

      await LocalOutfitRepository(storage: storage)
          .markShown(outfit.id, shownAt);

      final restarted = LocalOutfitRepository(storage: storage);
      final stored = await restarted.getById(outfit.id);
      expect(stored, isNotNull);
      expect(stored!.lastShownAt, shownAt);
      expect(stored.name, outfit.name);
      expect(stored.itemIds, outfit.itemIds);
    });

    test('markShown throws StateError when the outfit is absent', () async {
      final repository = LocalOutfitRepository(
        storage: InMemoryLocalStorage(),
      );

      expect(
        () => repository.markShown('missing', DateTime.utc(2026, 12, 20)),
        throwsStateError,
      );
    });

    test('delete persists across restarts', () async {
      final storage = InMemoryLocalStorage();
      final outfit = buildOutfit();
      await LocalOutfitRepository(storage: storage).save(outfit);

      await LocalOutfitRepository(storage: storage).delete(outfit.id);

      final restarted = LocalOutfitRepository(storage: storage);
      expect(await restarted.getAll(), isEmpty);
    });

    test('corrupt JSON yields empty read-only repository without throwing',
        () async {
      final storage = InMemoryLocalStorage();
      const raw = '{not json';
      await storage.write(outfitsKey, raw);
      final repository = LocalOutfitRepository(storage: storage);

      expect(await repository.getAll(), isEmpty);
      await expectLater(
        repository.save(buildOutfit()),
        throwsA(isA<LocalStorageReadOnlyException>()),
      );
      await expectLater(
        repository.delete('outfit-1'),
        throwsA(isA<LocalStorageReadOnlyException>()),
      );
      expect(await storage.read(outfitsKey), raw);
    });

    test('sorts by createdAt ascending then id ascending', () async {
      final repository = LocalOutfitRepository(
        storage: InMemoryLocalStorage(),
      );
      final late = buildOutfit(
        id: 'd',
        createdAt: baseCreatedAt.add(const Duration(days: 1)),
      );
      final sameTimeB = buildOutfit(id: 'b', createdAt: baseCreatedAt);
      final sameTimeA = buildOutfit(id: 'a', createdAt: baseCreatedAt);
      final early = buildOutfit(
        id: 'z',
        createdAt: baseCreatedAt.subtract(const Duration(days: 1)),
      );

      await repository.save(late);
      await repository.save(sameTimeB);
      await repository.save(sameTimeA);
      await repository.save(early);

      final all = await repository.getAll();
      expect(all.map((outfit) => outfit.id).toList(), ['z', 'a', 'b', 'd']);
    });

    test('getAll result cannot be mutated by the caller', () async {
      final repository = LocalOutfitRepository(
        storage: InMemoryLocalStorage(),
      );
      await repository.save(buildOutfit());

      final all = await repository.getAll();
      expect(() => all.clear(), throwsUnsupportedError);
    });
  });

  group('FileLocalStorage', () {
    late Directory directory;

    setUp(() {
      directory = Directory.systemTemp.createTempSync('dressee_local_test_');
    });

    tearDown(() {
      if (directory.existsSync()) {
        directory.deleteSync(recursive: true);
      }
    });

    test('creates the directory if it does not exist', () {
      final nested = Directory(
        '${directory.path}${Platform.pathSeparator}nested',
      )..createSync();
      final target = Directory(
        '${nested.path}${Platform.pathSeparator}storage',
      );
      expect(target.existsSync(), isFalse);

      FileLocalStorage(target.path);

      expect(target.existsSync(), isTrue);
    });

    test('writes and reads a value', () async {
      final storage = FileLocalStorage(directory.path);

      await storage.write('key', 'value');

      expect(await storage.read('key'), 'value');
    });

    test('returns null for a missing key', () async {
      final storage = FileLocalStorage(directory.path);

      expect(await storage.read('missing'), isNull);
    });

    test('overwrites an existing value', () async {
      final storage = FileLocalStorage(directory.path);

      await storage.write('key', 'first');
      await storage.write('key', 'second');

      expect(await storage.read('key'), 'second');
    });

    test('deletes a value', () async {
      final storage = FileLocalStorage(directory.path);
      await storage.write('key', 'value');

      await storage.delete('key');

      expect(await storage.read('key'), isNull);
    });

    test('deleting a missing key is a safe no-op', () async {
      final storage = FileLocalStorage(directory.path);

      await storage.delete('missing');

      expect(await storage.read('missing'), isNull);
    });

    test('sanitizes keys into files directly under the directory', () async {
      final storage = FileLocalStorage(directory.path);

      await storage.write('dressee/wardrobe.v1', 'value');

      expect(await storage.read('dressee/wardrobe.v1'), 'value');
      final files = directory
          .listSync()
          .whereType<File>()
          .map((file) => file.uri.pathSegments.last)
          .toList();
      expect(files, hasLength(1));
      expect(files.single, isNot(contains('/')));
    });
  });

  group('repositories over FileLocalStorage', () {
    late Directory directory;

    setUp(() {
      directory = Directory.systemTemp.createTempSync('dressee_local_test_');
    });

    tearDown(() {
      if (directory.existsSync()) {
        directory.deleteSync(recursive: true);
      }
    });

    test('wardrobe data survives a restart on disk', () async {
      final item = buildItem();
      await LocalWardrobeRepository(
        storage: FileLocalStorage(directory.path),
      ).save(item);

      final restarted = LocalWardrobeRepository(
        storage: FileLocalStorage(directory.path),
      );

      expect(await restarted.getAll(), [item]);
    });

    test('outfit data survives a restart on disk', () async {
      final outfit = buildOutfit();
      await LocalOutfitRepository(
        storage: FileLocalStorage(directory.path),
      ).save(outfit);

      final restarted = LocalOutfitRepository(
        storage: FileLocalStorage(directory.path),
      );

      expect(await restarted.getAll(), [outfit]);
    });
  });
}
