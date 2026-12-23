import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/wardrobe/wardrobe_query.dart';
import 'package:flutter_test/flutter_test.dart';

WardrobeItem _item({
  required String id,
  required String name,
  ItemCategory category = ItemCategory.top,
  Set<Season> seasons = const <Season>{Season.summer},
  List<String> colors = const <String>['#FFFFFF'],
  DateTime? createdAt,
}) {
  return WardrobeItem(
    id: id,
    name: name,
    category: category,
    colors: colors,
    seasons: seasons,
    formality: Formality.casual,
    pattern: Pattern.solid,
    createdAt: createdAt ?? DateTime.utc(2026, 12, 14),
  );
}

void main() {
  group('WardrobeQuery filtering', () {
    test('searches by name case-insensitively and ignores outer spaces', () {
      final items = <WardrobeItem>[
        _item(id: 'item-1', name: 'Белая Рубашка'),
        _item(id: 'item-2', name: 'Синие джинсы'),
      ];

      final result = const WardrobeQuery(search: '  РУБАШ ').apply(items);

      expect(result.map((item) => item.id), <String>['item-1']);
    });

    test('matches Russian ё when the user types е', () {
      final items = <WardrobeItem>[
        _item(id: 'item-1', name: 'Чёрная куртка'),
        _item(id: 'item-2', name: 'Белая рубашка'),
      ];

      final result = const WardrobeQuery(search: 'черная').apply(items);

      expect(result.map((item) => item.id), <String>['item-1']);
    });

    test('combines category, season and color filters', () {
      final items = <WardrobeItem>[
        _item(
          id: 'item-1',
          name: 'Белая рубашка',
          seasons: const <Season>{Season.summer},
          colors: const <String>['#FFFFFF'],
        ),
        _item(
          id: 'item-2',
          name: 'Тёплый свитер',
          seasons: const <Season>{Season.winter},
          colors: const <String>['#FFFFFF'],
        ),
        _item(
          id: 'item-3',
          name: 'Синие джинсы',
          category: ItemCategory.bottom,
          seasons: const <Season>{Season.summer},
          colors: const <String>['#FFFFFF'],
        ),
        _item(
          id: 'item-4',
          name: 'Синяя рубашка',
          seasons: const <Season>{Season.summer},
          colors: const <String>['#2B4C7E'],
        ),
      ];

      final result = const WardrobeQuery(
        category: ItemCategory.top,
        season: Season.summer,
        color: '#ffffff',
      ).apply(items);

      expect(result.map((item) => item.id), <String>['item-1']);
    });

    test('copyWith clears nullable filters and keeps sort', () {
      const query = WardrobeQuery(
        search: 'рубашка',
        category: ItemCategory.top,
        season: Season.summer,
        color: '#FFFFFF',
        sort: WardrobeSort.name,
      );

      final cleared = query.copyWith(category: null, season: null, color: null);

      expect(cleared.search, 'рубашка');
      expect(cleared.category, isNull);
      expect(cleared.season, isNull);
      expect(cleared.color, isNull);
      expect(cleared.sort, WardrobeSort.name);
      expect(query.hasActiveFilters, isTrue);
      expect(cleared.hasActiveFilters, isFalse);
    });
  });

  group('WardrobeQuery sorting', () {
    test('newest first puts later createdAt on top and breaks ties by id', () {
      final items = <WardrobeItem>[
        _item(
          id: 'item-a',
          name: 'Старая',
          createdAt: DateTime.utc(2026, 1, 1),
        ),
        _item(
          id: 'item-c',
          name: 'Новая Б',
          createdAt: DateTime.utc(2026, 2, 1),
        ),
        _item(
          id: 'item-b',
          name: 'Новая А',
          createdAt: DateTime.utc(2026, 2, 1),
        ),
      ];

      final result = const WardrobeQuery().apply(items);

      expect(result.map((item) => item.id), <String>[
        'item-b',
        'item-c',
        'item-a',
      ]);
    });

    test('by name is case-insensitive and deterministic', () {
      final items = <WardrobeItem>[
        _item(id: 'item-1', name: 'яблочный жакет'),
        _item(id: 'item-2', name: 'Атласная блуза'),
        _item(id: 'item-3', name: 'Белая рубашка'),
      ];

      final result = const WardrobeQuery(sort: WardrobeSort.name).apply(items);

      expect(result.map((item) => item.id), <String>[
        'item-2',
        'item-3',
        'item-1',
      ]);
    });
  });
}
