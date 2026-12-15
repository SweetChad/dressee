import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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

  group('HistoryEntry', () {
    test('exposes outfit and shownAt and compares by value', () {
      final outfit = buildOutfit();
      final shownAt = DateTime.utc(2026, 12, 20, 18, 0);
      final a = HistoryEntry(outfit: outfit, shownAt: shownAt);
      final b = HistoryEntry(outfit: outfit, shownAt: shownAt);
      final c = HistoryEntry(
        outfit: outfit,
        shownAt: shownAt.add(const Duration(minutes: 1)),
      );

      expect(a.outfit, outfit);
      expect(a.shownAt, shownAt);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
      expect(a.toString(), contains(outfit.id));
    });
  });

  group('InMemoryLibraryRepository favorites', () {
    test('starts empty', () async {
      final repository = InMemoryLibraryRepository();

      expect(await repository.getFavorites(), isEmpty);
      expect(await repository.isFavorite('missing'), isFalse);
    });

    test('addFavorite stores an outfit and reports it as favorite', () async {
      final repository = InMemoryLibraryRepository();
      final outfit = buildOutfit();

      await repository.addFavorite(outfit);

      expect(await repository.isFavorite(outfit.id), isTrue);
      expect(await repository.getFavorites(), <Outfit>[outfit]);
    });

    test('addFavorite is an upsert by outfit id', () async {
      final repository = InMemoryLibraryRepository();
      final original = buildOutfit();
      final updated = original.copyWith(name: 'Evening walk');

      await repository.addFavorite(original);
      await repository.addFavorite(updated);

      final favorites = await repository.getFavorites();
      expect(favorites, hasLength(1));
      expect(favorites.single, updated);
    });

    test('removeFavorite deletes an existing favorite', () async {
      final repository = InMemoryLibraryRepository();
      final outfit = buildOutfit();
      await repository.addFavorite(outfit);

      await repository.removeFavorite(outfit.id);

      expect(await repository.isFavorite(outfit.id), isFalse);
      expect(await repository.getFavorites(), isEmpty);
    });

    test('removing a missing favorite is a safe no-op', () async {
      final repository = InMemoryLibraryRepository();
      final outfit = buildOutfit();
      await repository.addFavorite(outfit);

      await repository.removeFavorite('does-not-exist');

      expect(await repository.getFavorites(), <Outfit>[outfit]);
    });

    test('sorts favorites by createdAt ascending then id ascending', () async {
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
      final repository = InMemoryLibraryRepository(
        initialFavorites: <Outfit>[late, sameTimeB, sameTimeA, early],
      );

      final favorites = await repository.getFavorites();

      expect(favorites.map((outfit) => outfit.id).toList(), <String>[
        'z',
        'a',
        'b',
        'd',
      ]);
    });

    test('defensively copies initial favorites', () async {
      final initial = <Outfit>[buildOutfit()];
      final repository = InMemoryLibraryRepository(initialFavorites: initial);

      initial.add(buildOutfit(id: 'outfit-2'));

      expect(await repository.getFavorites(), hasLength(1));
    });

    test('getFavorites result cannot be mutated by the caller', () async {
      final repository = InMemoryLibraryRepository();
      await repository.addFavorite(buildOutfit());

      final favorites = await repository.getFavorites();

      expect(
        () => favorites.add(buildOutfit(id: 'outfit-2')),
        throwsUnsupportedError,
      );
      expect(favorites.clear, throwsUnsupportedError);
    });
  });

  group('InMemoryLibraryRepository history', () {
    test('starts empty', () async {
      final repository = InMemoryLibraryRepository();

      expect(await repository.getHistory(), isEmpty);
    });

    test('addToHistory records the outfit with the shown date', () async {
      final repository = InMemoryLibraryRepository();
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
      final repository = InMemoryLibraryRepository();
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
      final later = buildOutfit(id: 'c');
      final sameTimeB = buildOutfit(id: 'b');
      final sameTimeA = buildOutfit(id: 'a');
      final earlier = buildOutfit(id: 'z');
      final repository = InMemoryLibraryRepository(
        initialHistory: <HistoryEntry>[
          HistoryEntry(
            outfit: earlier,
            shownAt: DateTime.utc(2026, 12, 18, 8, 0),
          ),
          HistoryEntry(
            outfit: later,
            shownAt: DateTime.utc(2026, 12, 20, 18, 0),
          ),
          HistoryEntry(
            outfit: sameTimeB,
            shownAt: DateTime.utc(2026, 12, 19, 12, 0),
          ),
          HistoryEntry(
            outfit: sameTimeA,
            shownAt: DateTime.utc(2026, 12, 19, 12, 0),
          ),
        ],
      );

      final history = await repository.getHistory();

      expect(
        history.map((entry) => entry.outfit.id).toList(),
        <String>['c', 'a', 'b', 'z'],
      );
    });

    test('clearHistory removes every entry', () async {
      final repository = InMemoryLibraryRepository(
        initialHistory: <HistoryEntry>[
          HistoryEntry(
            outfit: buildOutfit(),
            shownAt: DateTime.utc(2026, 12, 20, 18, 0),
          ),
        ],
      );

      await repository.clearHistory();

      expect(await repository.getHistory(), isEmpty);
    });

    test('defensively copies initial history', () async {
      final initial = <HistoryEntry>[
        HistoryEntry(
          outfit: buildOutfit(),
          shownAt: DateTime.utc(2026, 12, 20, 18, 0),
        ),
      ];
      final repository = InMemoryLibraryRepository(initialHistory: initial);

      initial.add(
        HistoryEntry(
          outfit: buildOutfit(id: 'outfit-2'),
          shownAt: DateTime.utc(2026, 12, 21, 9, 0),
        ),
      );

      expect(await repository.getHistory(), hasLength(1));
    });

    test('getHistory result cannot be mutated by the caller', () async {
      final repository = InMemoryLibraryRepository(
        initialHistory: <HistoryEntry>[
          HistoryEntry(
            outfit: buildOutfit(),
            shownAt: DateTime.utc(2026, 12, 20, 18, 0),
          ),
        ],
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
}
