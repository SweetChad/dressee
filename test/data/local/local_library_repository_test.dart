import 'dart:convert';

import 'package:dressee/data/library/library.dart';
import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const libraryKey = 'dressee.library.v1';
  final baseCreatedAt = DateTime.utc(2026, 12, 14, 9, 30, 15);

  Outfit buildOutfit({
    String id = 'outfit-1',
    String name = 'Summer walk',
    DateTime? createdAt,
  }) {
    return Outfit(
      id: id,
      name: name,
      itemIds: const <String>['item-1', 'item-2'],
      context: const OutfitContext(
        season: Season.summer,
        weather: Weather.sunny,
        dayPart: DayPart.day,
      ),
      createdAt: createdAt ?? baseCreatedAt,
    );
  }

  group('LocalLibraryRepository favorites', () {
    test('starts empty when nothing was stored', () async {
      final repository = LocalLibraryRepository(
        storage: InMemoryLocalStorage(),
      );

      expect(await repository.getFavorites(), isEmpty);
      expect(await repository.isFavorite('missing'), isFalse);
    });

    test('addFavorite stores an outfit and reports it as favorite', () async {
      final repository = LocalLibraryRepository(
        storage: InMemoryLocalStorage(),
      );
      final outfit = buildOutfit();

      await repository.addFavorite(outfit);

      expect(await repository.isFavorite(outfit.id), isTrue);
      expect(await repository.getFavorites(), <Outfit>[outfit]);
    });

    test('addFavorite is an upsert by outfit id', () async {
      final repository = LocalLibraryRepository(
        storage: InMemoryLocalStorage(),
      );
      final original = buildOutfit();
      final updated = original.copyWith(name: 'Evening walk');

      await repository.addFavorite(original);
      await repository.addFavorite(updated);

      final favorites = await repository.getFavorites();
      expect(favorites, hasLength(1));
      expect(favorites.single, updated);
    });

    test('removeFavorite deletes an existing favorite', () async {
      final repository = LocalLibraryRepository(
        storage: InMemoryLocalStorage(),
      );
      final outfit = buildOutfit();
      await repository.addFavorite(outfit);

      await repository.removeFavorite(outfit.id);

      expect(await repository.isFavorite(outfit.id), isFalse);
      expect(await repository.getFavorites(), isEmpty);
    });

    test('removing a missing favorite is a safe no-op', () async {
      final repository = LocalLibraryRepository(
        storage: InMemoryLocalStorage(),
      );
      final outfit = buildOutfit();
      await repository.addFavorite(outfit);

      await repository.removeFavorite('does-not-exist');

      expect(await repository.getFavorites(), <Outfit>[outfit]);
    });

    test('sorts favorites by createdAt ascending then id ascending', () async {
      final repository = LocalLibraryRepository(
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

      await repository.addFavorite(late);
      await repository.addFavorite(sameTimeB);
      await repository.addFavorite(sameTimeA);
      await repository.addFavorite(early);

      final favorites = await repository.getFavorites();
      expect(favorites.map((outfit) => outfit.id).toList(), <String>[
        'z',
        'a',
        'b',
        'd',
      ]);
    });

    test('getFavorites result cannot be mutated by the caller', () async {
      final repository = LocalLibraryRepository(
        storage: InMemoryLocalStorage(),
      );
      await repository.addFavorite(buildOutfit());

      final favorites = await repository.getFavorites();

      expect(
        () => favorites.add(buildOutfit(id: 'outfit-2')),
        throwsUnsupportedError,
      );
      expect(favorites.clear, throwsUnsupportedError);
    });
  });

  group('LocalLibraryRepository history', () {
    test('starts empty when nothing was stored', () async {
      final repository = LocalLibraryRepository(
        storage: InMemoryLocalStorage(),
      );

      expect(await repository.getHistory(), isEmpty);
    });

    test('addToHistory records the outfit with the shown date', () async {
      final repository = LocalLibraryRepository(
        storage: InMemoryLocalStorage(),
      );
      final outfit = buildOutfit();
      final shownAt = DateTime.utc(2026, 12, 20, 18, 0);

      await repository.addToHistory(outfit, shownAt);

      final history = await repository.getHistory();
      expect(history, hasLength(1));
      expect(history.single.outfit, outfit);
      expect(history.single.shownAt, shownAt);
    });

    test('addToHistory replaces an existing entry for the same outfit id',
        () async {
      final repository = LocalLibraryRepository(
        storage: InMemoryLocalStorage(),
      );
      final outfit = buildOutfit();
      final first = DateTime.utc(2026, 12, 20, 18, 0);
      final second = DateTime.utc(2026, 12, 21, 8, 15);
      final updated = outfit.copyWith(name: 'Renamed look');

      await repository.addToHistory(outfit, first);
      await repository.addToHistory(updated, second);

      final history = await repository.getHistory();
      expect(history, hasLength(1));
      expect(history.single.outfit, updated);
      expect(history.single.shownAt, second);
    });

    test('sorts history by shownAt descending then outfit id ascending',
        () async {
      final repository = LocalLibraryRepository(
        storage: InMemoryLocalStorage(),
      );
      final later = buildOutfit(id: 'c');
      final sameTimeB = buildOutfit(id: 'b');
      final sameTimeA = buildOutfit(id: 'a');
      final earlier = buildOutfit(id: 'z');

      await repository.addToHistory(earlier, DateTime.utc(2026, 12, 18, 8, 0));
      await repository.addToHistory(later, DateTime.utc(2026, 12, 20, 18, 0));
      await repository.addToHistory(
        sameTimeB,
        DateTime.utc(2026, 12, 19, 12, 0),
      );
      await repository.addToHistory(
        sameTimeA,
        DateTime.utc(2026, 12, 19, 12, 0),
      );

      final history = await repository.getHistory();
      expect(
        history.map((entry) => entry.outfit.id).toList(),
        <String>['c', 'a', 'b', 'z'],
      );
    });

    test('clearHistory removes every entry', () async {
      final repository = LocalLibraryRepository(
        storage: InMemoryLocalStorage(),
      );
      await repository.addToHistory(
        buildOutfit(),
        DateTime.utc(2026, 12, 20, 18, 0),
      );

      await repository.clearHistory();

      expect(await repository.getHistory(), isEmpty);
    });

    test('getHistory result cannot be mutated by the caller', () async {
      final repository = LocalLibraryRepository(
        storage: InMemoryLocalStorage(),
      );
      await repository.addToHistory(
        buildOutfit(),
        DateTime.utc(2026, 12, 20, 18, 0),
      );

      final history = await repository.getHistory();

      expect(
        () => history.add(
          HistoryEntry(
            outfit: buildOutfit(id: 'outfit-2'),
            shownAt: DateTime.utc(2026, 12, 21, 9, 0),
          ),
        ),
        throwsUnsupportedError,
      );
      expect(history.clear, throwsUnsupportedError);
    });
  });

  group('LocalLibraryRepository persistence', () {
    test('favorites survive a restart over the same storage', () async {
      final storage = InMemoryLocalStorage();
      final outfit = buildOutfit();

      await LocalLibraryRepository(storage: storage).addFavorite(outfit);
      final restarted = LocalLibraryRepository(storage: storage);

      expect(await restarted.isFavorite(outfit.id), isTrue);
      expect(await restarted.getFavorites(), <Outfit>[outfit]);
    });

    test('history survives a restart over the same storage', () async {
      final storage = InMemoryLocalStorage();
      final outfit = buildOutfit();
      final shownAt = DateTime.utc(2026, 12, 20, 18, 0);

      await LocalLibraryRepository(storage: storage)
          .addToHistory(outfit, shownAt);
      final restarted = LocalLibraryRepository(storage: storage);

      final history = await restarted.getHistory();
      expect(history, hasLength(1));
      expect(history.single.outfit, outfit);
      expect(history.single.shownAt, shownAt);
    });

    test('removing a favorite persists across restarts', () async {
      final storage = InMemoryLocalStorage();
      final outfit = buildOutfit();
      await LocalLibraryRepository(storage: storage).addFavorite(outfit);

      await LocalLibraryRepository(storage: storage)
          .removeFavorite(outfit.id);

      final restarted = LocalLibraryRepository(storage: storage);
      expect(await restarted.getFavorites(), isEmpty);
    });

    test('clearHistory persists across restarts', () async {
      final storage = InMemoryLocalStorage();
      await LocalLibraryRepository(storage: storage).addToHistory(
        buildOutfit(),
        DateTime.utc(2026, 12, 20, 18, 0),
      );

      await LocalLibraryRepository(storage: storage).clearHistory();

      final restarted = LocalLibraryRepository(storage: storage);
      expect(await restarted.getHistory(), isEmpty);
    });

    test('writes favorites and history under the library key', () async {
      final storage = InMemoryLocalStorage();
      final repository = LocalLibraryRepository(storage: storage);
      final outfit = buildOutfit();

      await repository.addFavorite(outfit);
      await repository.addToHistory(
        outfit,
        DateTime.utc(2026, 12, 20, 18, 0),
      );

      final raw = await storage.read(libraryKey);
      expect(raw, isNotNull);
      final decoded = jsonDecode(raw!) as Map<String, dynamic>;
      expect(decoded['favorites'], hasLength(1));
      expect(decoded['history'], hasLength(1));
      expect(
        (decoded['history'] as List).single,
        containsPair('shownAt', DateTime.utc(2026, 12, 20, 18, 0).toIso8601String()),
      );
    });

    test('corrupt JSON yields empty read-only repository without throwing',
        () async {
      final storage = InMemoryLocalStorage();
      const raw = 'this is not json';
      await storage.write(libraryKey, raw);
      final repository = LocalLibraryRepository(storage: storage);

      expect(await repository.getFavorites(), isEmpty);
      expect(await repository.getHistory(), isEmpty);
      expect(await repository.isFavorite('outfit-1'), isFalse);
      await expectLater(
        repository.addFavorite(buildOutfit()),
        throwsA(isA<LocalStorageReadOnlyException>()),
      );
      await expectLater(
        repository.addToHistory(
          buildOutfit(),
          DateTime.utc(2026, 12, 20, 18, 0),
        ),
        throwsA(isA<LocalStorageReadOnlyException>()),
      );
      await expectLater(
        repository.clearHistory(),
        throwsA(isA<LocalStorageReadOnlyException>()),
      );
      expect(await storage.read(libraryKey), raw);
    });

    test('wrong JSON shape yields empty lists without throwing', () async {
      final storage = InMemoryLocalStorage();
      await storage.write(libraryKey, jsonEncode(<String>['not', 'a', 'map']));
      final repository = LocalLibraryRepository(storage: storage);

      expect(await repository.getFavorites(), isEmpty);
      expect(await repository.getHistory(), isEmpty);
    });

    test('broken entries yield empty lists without throwing', () async {
      final storage = InMemoryLocalStorage();
      await storage.write(
        libraryKey,
        jsonEncode({
          'favorites': [
            {'id': 'broken'},
          ],
          'history': <Object>[],
        }),
      );
      final repository = LocalLibraryRepository(storage: storage);

      expect(await repository.getFavorites(), isEmpty);
      expect(await repository.getHistory(), isEmpty);
    });

    test('a write after corruption is rejected and keeps the broken data',
        () async {
      final storage = InMemoryLocalStorage();
      const raw = 'broken';
      await storage.write(libraryKey, raw);
      final repository = LocalLibraryRepository(storage: storage);
      final outfit = buildOutfit();

      await expectLater(
        repository.addFavorite(outfit),
        throwsA(isA<LocalStorageReadOnlyException>()),
      );
      expect(await storage.read(libraryKey), raw);
      final restarted = LocalLibraryRepository(storage: storage);
      expect(await restarted.getFavorites(), isEmpty);
    });
  });
}
