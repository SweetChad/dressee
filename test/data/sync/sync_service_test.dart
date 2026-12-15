import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/data/sync/in_memory_sync_backend.dart';
import 'package:dressee/data/sync/sync_result.dart';
import 'package:dressee/data/sync/sync_service.dart';
import 'package:dressee/data/sync/sync_settings.dart';
import 'package:dressee/data/sync/sync_snapshot.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final baseCreatedAt = DateTime.utc(2026, 12, 14, 9, 30, 15);

  WardrobeItem buildItem({
    String id = 'item-1',
    String name = 'White shirt',
    DateTime? createdAt,
    String color = '#FFFFFF',
  }) {
    return WardrobeItem(
      id: id,
      name: name,
      category: ItemCategory.top,
      colors: <String>[color],
      seasons: const <Season>{Season.summer, Season.spring},
      formality: Formality.casual,
      pattern: Pattern.solid,
      photoPath: '/photos/$id.jpg',
      createdAt: createdAt ?? baseCreatedAt,
      tags: const <String>['basic'],
    );
  }

  Outfit buildOutfit({
    String id = 'outfit-1',
    String name = 'Summer walk',
    DateTime? createdAt,
    bool favorite = false,
    DateTime? lastShownAt,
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
      lastShownAt: lastShownAt,
      favorite: favorite,
      photoPath: '/photos/$id.jpg',
    );
  }

  HistoryEntry buildHistory(
    String id,
    DateTime shownAt, {
    DateTime? createdAt,
  }) {
    return HistoryEntry(
      outfit: buildOutfit(id: id, createdAt: createdAt),
      shownAt: shownAt,
    );
  }

  SyncService buildService({
    required InMemoryWardrobeRepository wardrobe,
    required InMemoryOutfitRepository outfits,
    required InMemoryLibraryRepository library,
    required InMemorySyncBackend backend,
    required SyncSettings settings,
  }) {
    return SyncService(
      wardrobe: wardrobe,
      outfits: outfits,
      library: library,
      backend: backend,
      settings: settings,
    );
  }

  group('SyncSettings', () {
    test('is off by default', () {
      const settings = SyncSettings();

      expect(settings.enabled, isFalse);
      expect(settings.accountId, isNull);
      expect(settings.isActive, isFalse);
    });

    test('requires both an enabled flag and a non-blank account id', () {
      expect(const SyncSettings(enabled: true).isActive, isFalse);
      expect(
        const SyncSettings(enabled: true, accountId: '   ').isActive,
        isFalse,
      );
      expect(
        const SyncSettings(enabled: false, accountId: 'user-1').isActive,
        isFalse,
      );
      expect(
        const SyncSettings(enabled: true, accountId: 'user-1').isActive,
        isTrue,
      );
    });

    test('copyWith replaces provided values', () {
      const settings = SyncSettings();

      final enabled = settings.copyWith(enabled: true);
      final account = settings.copyWith(accountId: 'user-1');

      expect(enabled.enabled, isTrue);
      expect(enabled.accountId, isNull);
      expect(account.enabled, isFalse);
      expect(account.accountId, 'user-1');
    });

    test('compares by value and renders a readable string', () {
      const a = SyncSettings(enabled: true, accountId: 'user-1');
      const b = SyncSettings(enabled: true, accountId: 'user-1');
      const c = SyncSettings(enabled: true, accountId: 'user-2');

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
      expect(a.toString(), contains('user-1'));
    });
  });

  group('SyncSnapshot', () {
    test('defaults to empty lists and copies input defensively', () {
      final items = <WardrobeItem>[buildItem()];
      final snapshot = SyncSnapshot(items: items);

      items.add(buildItem(id: 'item-2'));

      expect(snapshot.items, hasLength(1));
      expect(snapshot.outfits, isEmpty);
      expect(snapshot.favorites, isEmpty);
      expect(snapshot.history, isEmpty);
      expect(snapshot.updatedAt, isNull);
    });

    test('lists cannot be mutated by the caller', () {
      final snapshot = SyncSnapshot(outfits: <Outfit>[buildOutfit()]);

      expect(
        () => snapshot.outfits.add(buildOutfit(id: 'outfit-2')),
        throwsUnsupportedError,
      );
      expect(snapshot.items.clear, throwsUnsupportedError);
    });

    test('compares by value and renders a readable string', () {
      final updatedAt = DateTime.utc(2026, 12, 20, 18);
      final a = SyncSnapshot(
        items: <WardrobeItem>[buildItem()],
        outfits: <Outfit>[buildOutfit()],
        updatedAt: updatedAt,
      );
      final b = SyncSnapshot(
        items: <WardrobeItem>[buildItem()],
        outfits: <Outfit>[buildOutfit()],
        updatedAt: updatedAt,
      );
      final c = SyncSnapshot(
        items: <WardrobeItem>[buildItem(name: 'Other')],
        updatedAt: updatedAt,
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
      expect(a.toString(), contains('items: 1'));
    });
  });

  group('SyncResult', () {
    test('disabled result is not successful', () {
      const result = SyncResult.disabled();

      expect(result.status, SyncStatus.disabled);
      expect(result.isSuccess, isFalse);
      expect(result.itemCount, 0);
    });

    test('success result exposes counts and is successful', () {
      final result = SyncResult.success(
        itemCount: 2,
        outfitCount: 3,
        favoriteCount: 1,
        historyCount: 4,
        conflicts: 1,
      );

      expect(result.status, SyncStatus.success);
      expect(result.isSuccess, isTrue);
      expect(result.itemCount, 2);
      expect(result.outfitCount, 3);
      expect(result.favoriteCount, 1);
      expect(result.historyCount, 4);
      expect(result.conflicts, 1);
      expect(result.message, isNull);
    });

    test('failed result carries a message and compares by value', () {
      final a = SyncResult.failed('boom');
      final b = SyncResult.failed('boom');

      expect(a.status, SyncStatus.failed);
      expect(a.isSuccess, isFalse);
      expect(a.message, 'boom');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.toString(), contains('boom'));
    });
  });

  group('InMemorySyncBackend', () {
    test('pulls the stored snapshot and counts calls', () async {
      final stored = SyncSnapshot(items: <WardrobeItem>[buildItem()]);
      final backend = InMemorySyncBackend(snapshot: stored);

      final pulled = await backend.pull();

      expect(pulled, stored);
      expect(backend.pullCount, 1);
    });

    test('pulling without a stored snapshot yields an empty one', () async {
      final backend = InMemorySyncBackend();

      final pulled = await backend.pull();

      expect(pulled.items, isEmpty);
      expect(pulled.outfits, isEmpty);
      expect(pulled.favorites, isEmpty);
      expect(pulled.history, isEmpty);
    });

    test('push records the snapshot and counts calls', () async {
      final backend = InMemorySyncBackend();
      final snapshot = SyncSnapshot(outfits: <Outfit>[buildOutfit()]);

      await backend.push(snapshot);

      expect(backend.pushCount, 1);
      expect(backend.lastPushed, snapshot);
      expect(await backend.pull(), snapshot);
    });

    test('pull failure throws StateError', () async {
      final backend = InMemorySyncBackend(failOnPull: true);

      expect(backend.pull, throwsStateError);
    });

    test('push failure throws StateError', () async {
      final backend = InMemorySyncBackend(failOnPush: true);

      expect(() => backend.push(SyncSnapshot()), throwsStateError);
    });
  });

  group('SyncService', () {
    test('disabled settings skip the backend entirely', () async {
      final backend = InMemorySyncBackend(
        snapshot: SyncSnapshot(items: <WardrobeItem>[buildItem()]),
      );
      final service = buildService(
        wardrobe: InMemoryWardrobeRepository(),
        outfits: InMemoryOutfitRepository(),
        library: InMemoryLibraryRepository(),
        backend: backend,
        settings: const SyncSettings(),
      );

      final result = await service.sync();

      expect(result.status, SyncStatus.disabled);
      expect(result.isSuccess, isFalse);
      expect(backend.pullCount, 0);
      expect(backend.pushCount, 0);
    });

    test('enabled flag without an account id stays disabled', () async {
      final backend = InMemorySyncBackend();
      final service = buildService(
        wardrobe: InMemoryWardrobeRepository(),
        outfits: InMemoryOutfitRepository(),
        library: InMemoryLibraryRepository(),
        backend: backend,
        settings: const SyncSettings(enabled: true),
      );

      final result = await service.sync();

      expect(result.status, SyncStatus.disabled);
      expect(backend.pullCount, 0);
      expect(backend.pushCount, 0);
    });

    test('pulls, merges and pushes local and remote data', () async {
      final localItem = buildItem(id: 'item-local');
      final localOutfit = buildOutfit(id: 'outfit-local');
      final localFavorite = buildOutfit(id: 'favorite-local');
      final localHistory = buildHistory(
        'outfit-local',
        DateTime.utc(2026, 12, 20, 18),
      );

      final remoteItem = buildItem(
        id: 'item-remote',
        createdAt: baseCreatedAt.add(const Duration(days: 1)),
      );
      final remoteOutfit = buildOutfit(
        id: 'outfit-remote',
        createdAt: baseCreatedAt.add(const Duration(days: 1)),
      );
      final remoteFavorite = buildOutfit(
        id: 'favorite-remote',
        createdAt: baseCreatedAt.add(const Duration(days: 2)),
      );
      final remoteHistory = buildHistory(
        'outfit-remote',
        DateTime.utc(2026, 12, 21, 8),
      );

      final wardrobe = InMemoryWardrobeRepository(
        initialItems: <WardrobeItem>[localItem],
      );
      final outfits = InMemoryOutfitRepository(
        initialOutfits: <Outfit>[localOutfit],
      );
      final library = InMemoryLibraryRepository(
        initialFavorites: <Outfit>[localFavorite],
        initialHistory: <HistoryEntry>[localHistory],
      );
      final backend = InMemorySyncBackend(
        snapshot: SyncSnapshot(
          items: <WardrobeItem>[remoteItem],
          outfits: <Outfit>[remoteOutfit],
          favorites: <Outfit>[remoteFavorite],
          history: <HistoryEntry>[remoteHistory],
        ),
      );

      final result = await buildService(
        wardrobe: wardrobe,
        outfits: outfits,
        library: library,
        backend: backend,
        settings: const SyncSettings(enabled: true, accountId: 'user-1'),
      ).sync();

      expect(result.isSuccess, isTrue);
      expect(result.status, SyncStatus.success);
      expect(result.itemCount, 2);
      expect(result.outfitCount, 2);
      expect(result.favoriteCount, 2);
      expect(result.historyCount, 2);
      expect(result.conflicts, 0);
      expect(backend.pullCount, 1);
      expect(backend.pushCount, 1);

      final pushed = backend.lastPushed!;
      expect(pushed.items.map((item) => item.id).toList(), <String>[
        'item-local',
        'item-remote',
      ]);
      expect(pushed.outfits.map((outfit) => outfit.id).toList(), <String>[
        'outfit-local',
        'outfit-remote',
      ]);

      expect((await wardrobe.getAll()).map((item) => item.id), <String>[
        'item-local',
        'item-remote',
      ]);
      expect((await outfits.getAll()).map((outfit) => outfit.id), <String>[
        'outfit-local',
        'outfit-remote',
      ]);
      expect(
        (await library.getFavorites()).map((outfit) => outfit.id),
        <String>['favorite-local', 'favorite-remote'],
      );
    });

    test('a newer remote copy wins a wardrobe conflict', () async {
      final localItem = buildItem(id: 'item-1', name: 'Old name');
      final remoteItem = buildItem(
        id: 'item-1',
        name: 'New name',
        createdAt: baseCreatedAt.add(const Duration(days: 1)),
      );

      final wardrobe = InMemoryWardrobeRepository(
        initialItems: <WardrobeItem>[localItem],
      );
      final backend = InMemorySyncBackend(
        snapshot: SyncSnapshot(items: <WardrobeItem>[remoteItem]),
      );

      final result = await buildService(
        wardrobe: wardrobe,
        outfits: InMemoryOutfitRepository(),
        library: InMemoryLibraryRepository(),
        backend: backend,
        settings: const SyncSettings(enabled: true, accountId: 'user-1'),
      ).sync();

      expect(result.conflicts, 1);
      expect(await wardrobe.getById('item-1'), remoteItem);
    });

    test('a newer local copy wins a wardrobe conflict', () async {
      final localItem = buildItem(
        id: 'item-1',
        name: 'Local new',
        createdAt: baseCreatedAt.add(const Duration(days: 1)),
      );
      final remoteItem = buildItem(id: 'item-1', name: 'Remote old');

      final wardrobe = InMemoryWardrobeRepository(
        initialItems: <WardrobeItem>[localItem],
      );
      final backend = InMemorySyncBackend(
        snapshot: SyncSnapshot(items: <WardrobeItem>[remoteItem]),
      );

      final result = await buildService(
        wardrobe: wardrobe,
        outfits: InMemoryOutfitRepository(),
        library: InMemoryLibraryRepository(),
        backend: backend,
        settings: const SyncSettings(enabled: true, accountId: 'user-1'),
      ).sync();

      expect(result.conflicts, 1);
      expect(await wardrobe.getById('item-1'), localItem);
    });

    test('equal createdAt resolves deterministically by JSON order', () async {
      final localItem = buildItem(
        id: 'item-1',
        name: 'Alpha',
        color: '#111111',
      );
      final remoteItem = buildItem(
        id: 'item-1',
        name: 'Zulu',
        color: '#999999',
      );

      final expected =
          localItem.toJson().toString().compareTo(
                remoteItem.toJson().toString(),
              ) >
              0
          ? localItem
          : remoteItem;
      final winnerIsRemote = identical(expected, remoteItem);

      final wardrobe = InMemoryWardrobeRepository(
        initialItems: <WardrobeItem>[localItem],
      );
      final backend = InMemorySyncBackend(
        snapshot: SyncSnapshot(items: <WardrobeItem>[remoteItem]),
      );

      final result = await buildService(
        wardrobe: wardrobe,
        outfits: InMemoryOutfitRepository(),
        library: InMemoryLibraryRepository(),
        backend: backend,
        settings: const SyncSettings(enabled: true, accountId: 'user-1'),
      ).sync();

      expect(result.conflicts, 1);
      expect(await wardrobe.getById('item-1'), expected);
      expect(winnerIsRemote || identical(expected, localItem), isTrue);
    });

    test(
      'outfit conflicts prefer favorite=true when otherwise equal',
      () async {
        final localOutfit = buildOutfit(id: 'outfit-1', favorite: true);
        final remoteOutfit = buildOutfit(id: 'outfit-1', favorite: false);

        final outfits = InMemoryOutfitRepository(
          initialOutfits: <Outfit>[localOutfit],
        );
        final backend = InMemorySyncBackend(
          snapshot: SyncSnapshot(outfits: <Outfit>[remoteOutfit]),
        );

        await buildService(
          wardrobe: InMemoryWardrobeRepository(),
          outfits: outfits,
          library: InMemoryLibraryRepository(),
          backend: backend,
          settings: const SyncSettings(enabled: true, accountId: 'user-1'),
        ).sync();

        expect((await outfits.getById('outfit-1'))!.favorite, isTrue);
      },
    );

    test('favorites are unioned by id without removals', () async {
      final localFavorite = buildOutfit(id: 'favorite-local');
      final remoteFavorite = buildOutfit(
        id: 'favorite-remote',
        createdAt: baseCreatedAt.add(const Duration(days: 1)),
      );

      final library = InMemoryLibraryRepository(
        initialFavorites: <Outfit>[localFavorite],
      );
      final backend = InMemorySyncBackend(
        snapshot: SyncSnapshot(favorites: <Outfit>[remoteFavorite]),
      );

      final result = await buildService(
        wardrobe: InMemoryWardrobeRepository(),
        outfits: InMemoryOutfitRepository(),
        library: library,
        backend: backend,
        settings: const SyncSettings(enabled: true, accountId: 'user-1'),
      ).sync();

      expect(result.favoriteCount, 2);
      expect(
        (await library.getFavorites()).map((outfit) => outfit.id).toList(),
        <String>['favorite-local', 'favorite-remote'],
      );
      expect(await library.isFavorite('favorite-local'), isTrue);
      expect(await library.isFavorite('favorite-remote'), isTrue);
    });

    test('history keeps the latest shownAt for the same outfit', () async {
      final older = buildHistory(
        'outfit-1',
        DateTime.utc(2026, 12, 18, 8),
        createdAt: baseCreatedAt,
      );
      final newer = buildHistory(
        'outfit-1',
        DateTime.utc(2026, 12, 22, 20),
        createdAt: baseCreatedAt,
      );

      final library = InMemoryLibraryRepository(
        initialHistory: <HistoryEntry>[older],
      );
      final backend = InMemorySyncBackend(
        snapshot: SyncSnapshot(history: <HistoryEntry>[newer]),
      );

      final result = await buildService(
        wardrobe: InMemoryWardrobeRepository(),
        outfits: InMemoryOutfitRepository(),
        library: library,
        backend: backend,
        settings: const SyncSettings(enabled: true, accountId: 'user-1'),
      ).sync();

      expect(result.historyCount, 1);
      final history = await library.getHistory();
      expect(history, hasLength(1));
      expect(history.single.shownAt, newer.shownAt);
    });

    test('history merge sorts by shownAt descending then outfit id', () async {
      final localHistory = <HistoryEntry>[
        buildHistory('b', DateTime.utc(2026, 12, 19, 12)),
      ];
      final remoteHistory = <HistoryEntry>[
        buildHistory('a', DateTime.utc(2026, 12, 19, 12)),
        buildHistory('c', DateTime.utc(2026, 12, 21, 9)),
      ];

      final library = InMemoryLibraryRepository(initialHistory: localHistory);
      final backend = InMemorySyncBackend(
        snapshot: SyncSnapshot(history: remoteHistory),
      );

      await buildService(
        wardrobe: InMemoryWardrobeRepository(),
        outfits: InMemoryOutfitRepository(),
        library: library,
        backend: backend,
        settings: const SyncSettings(enabled: true, accountId: 'user-1'),
      ).sync();

      expect(
        (await library.getHistory()).map((entry) => entry.outfit.id).toList(),
        <String>['c', 'a', 'b'],
      );
    });

    test('a pull failure becomes a failed result without throwing', () async {
      final backend = InMemorySyncBackend(failOnPull: true);

      final result = await buildService(
        wardrobe: InMemoryWardrobeRepository(),
        outfits: InMemoryOutfitRepository(),
        library: InMemoryLibraryRepository(),
        backend: backend,
        settings: const SyncSettings(enabled: true, accountId: 'user-1'),
      ).sync();

      expect(result.status, SyncStatus.failed);
      expect(result.isSuccess, isFalse);
      expect(result.message, isNotNull);
      expect(backend.pullCount, 1);
      expect(backend.pushCount, 0);
    });

    test('a push failure becomes a failed result without throwing', () async {
      final remoteItem = buildItem(id: 'item-remote');
      final wardrobe = InMemoryWardrobeRepository();
      final backend = InMemorySyncBackend(
        snapshot: SyncSnapshot(items: <WardrobeItem>[remoteItem]),
        failOnPush: true,
      );

      final result = await buildService(
        wardrobe: wardrobe,
        outfits: InMemoryOutfitRepository(),
        library: InMemoryLibraryRepository(),
        backend: backend,
        settings: const SyncSettings(enabled: true, accountId: 'user-1'),
      ).sync();

      expect(result.status, SyncStatus.failed);
      expect(result.message, isNotNull);
      expect(backend.pullCount, 1);
      expect(backend.pushCount, 1);
      expect(await wardrobe.getById('item-remote'), remoteItem);
    });
  });
}
