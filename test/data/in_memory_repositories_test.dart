import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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

  group('InMemoryWardrobeRepository', () {
    test('starts empty', () async {
      final repository = InMemoryWardrobeRepository();

      expect(await repository.getAll(), isEmpty);
      expect(await repository.getById('missing'), isNull);
    });

    test('saves an item and exposes it by id', () async {
      final repository = InMemoryWardrobeRepository();
      final item = buildItem();

      await repository.save(item);

      expect(await repository.getById(item.id), item);
      expect(await repository.getAll(), [item]);
    });

    test('save is an upsert by id', () async {
      final repository = InMemoryWardrobeRepository();
      final original = buildItem();
      final updated = original.copyWith(name: 'Linen shirt');

      await repository.save(original);
      await repository.save(updated);

      final all = await repository.getAll();
      expect(all, hasLength(1));
      expect(all.single, updated);
      expect(await repository.getById(original.id), updated);
    });

    test('deletes an existing item', () async {
      final repository = InMemoryWardrobeRepository();
      final item = buildItem();
      await repository.save(item);

      await repository.delete(item.id);

      expect(await repository.getById(item.id), isNull);
      expect(await repository.getAll(), isEmpty);
    });

    test('deleting a missing item is a safe no-op', () async {
      final repository = InMemoryWardrobeRepository();
      final item = buildItem();
      await repository.save(item);

      await repository.delete('does-not-exist');

      expect(await repository.getAll(), [item]);
    });

    test('sorts by createdAt ascending then id ascending', () async {
      final repository = InMemoryWardrobeRepository();
      final late = buildItem(
        id: 'd',
        createdAt: baseCreatedAt.add(const Duration(days: 1)),
      );
      final sameTimeB = buildItem(
        id: 'b',
        createdAt: baseCreatedAt,
      );
      final sameTimeA = buildItem(
        id: 'a',
        createdAt: baseCreatedAt,
      );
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
      expect(all.first.createdAt, early.createdAt);
      expect(all.last.createdAt, late.createdAt);
    });

    test('defensively copies initial items', () async {
      final initial = <WardrobeItem>[buildItem()];
      final repository = InMemoryWardrobeRepository(initialItems: initial);

      initial.add(buildItem(id: 'item-2'));

      expect(await repository.getAll(), hasLength(1));
    });

    test('getAll result cannot be mutated by the caller', () async {
      final repository = InMemoryWardrobeRepository();
      final item = buildItem();
      await repository.save(item);

      final all = await repository.getAll();
      expect(() => all.add(buildItem(id: 'item-2')), throwsUnsupportedError);
      expect(() => all.clear(), throwsUnsupportedError);
      expect(await repository.getAll(), [item]);
    });
  });

  group('InMemoryOutfitRepository', () {
    test('starts empty', () async {
      final repository = InMemoryOutfitRepository();

      expect(await repository.getAll(), isEmpty);
      expect(await repository.getById('missing'), isNull);
    });

    test('saves an outfit and exposes it by id', () async {
      final repository = InMemoryOutfitRepository();
      final outfit = buildOutfit();

      await repository.save(outfit);

      expect(await repository.getById(outfit.id), outfit);
      expect(await repository.getAll(), [outfit]);
    });

    test('save is an upsert by id', () async {
      final repository = InMemoryOutfitRepository();
      final original = buildOutfit();
      final updated = original.copyWith(name: 'Evening walk');

      await repository.save(original);
      await repository.save(updated);

      final all = await repository.getAll();
      expect(all, hasLength(1));
      expect(all.single, updated);
      expect(await repository.getById(original.id), updated);
    });

    test('deletes an existing outfit', () async {
      final repository = InMemoryOutfitRepository();
      final outfit = buildOutfit();
      await repository.save(outfit);

      await repository.delete(outfit.id);

      expect(await repository.getById(outfit.id), isNull);
      expect(await repository.getAll(), isEmpty);
    });

    test('deleting a missing outfit is a safe no-op', () async {
      final repository = InMemoryOutfitRepository();
      final outfit = buildOutfit();
      await repository.save(outfit);

      await repository.delete('does-not-exist');

      expect(await repository.getAll(), [outfit]);
    });

    test('sorts by createdAt ascending then id ascending', () async {
      final repository = InMemoryOutfitRepository();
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

    test('markShown sets lastShownAt and preserves other fields', () async {
      final repository = InMemoryOutfitRepository();
      final outfit = buildOutfit();
      final shownAt = DateTime.utc(2026, 12, 20, 18, 0);
      await repository.save(outfit);

      await repository.markShown(outfit.id, shownAt);

      final stored = await repository.getById(outfit.id);
      expect(stored, isNotNull);
      expect(stored!.lastShownAt, shownAt);
      expect(stored.name, outfit.name);
      expect(stored.itemIds, outfit.itemIds);
      expect(stored.createdAt, outfit.createdAt);
      expect(stored.favorite, outfit.favorite);
    });

    test('markShown throws StateError when the outfit is absent', () async {
      final repository = InMemoryOutfitRepository();

      expect(
        () => repository.markShown('missing', DateTime.utc(2026, 12, 20)),
        throwsStateError,
      );
    });

    test('defensively copies initial outfits', () async {
      final initial = <Outfit>[buildOutfit()];
      final repository = InMemoryOutfitRepository(initialOutfits: initial);

      initial.add(buildOutfit(id: 'outfit-2'));

      expect(await repository.getAll(), hasLength(1));
    });

    test('getAll result cannot be mutated by the caller', () async {
      final repository = InMemoryOutfitRepository();
      final outfit = buildOutfit();
      await repository.save(outfit);

      final all = await repository.getAll();
      expect(
        () => all.add(buildOutfit(id: 'outfit-2')),
        throwsUnsupportedError,
      );
      expect(() => all.clear(), throwsUnsupportedError);
      expect(await repository.getAll(), [outfit]);
    });
  });
}
