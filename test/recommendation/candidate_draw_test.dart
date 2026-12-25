import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation_engine.dart';
import 'package:flutter_test/flutter_test.dart';

const OutfitContext _winter = OutfitContext(
  season: Season.winter,
  weather: Weather.snow,
  dayPart: DayPart.day,
);

final DateTime _now = DateTime.utc(2026, 12, 25, 12);
final DateTime _createdAt = DateTime.utc(2026, 12, 1, 9);

WardrobeItem _item({
  required String id,
  required ItemCategory category,
  Set<Season> seasons = const {Season.winter},
  Formality formality = Formality.casual,
}) {
  return WardrobeItem(
    id: id,
    name: 'Item $id',
    category: category,
    colors: const ['#000000'],
    seasons: seasons,
    formality: formality,
    pattern: Pattern.solid,
    createdAt: _createdAt,
  );
}

void main() {
  group('RecommendationEngine candidate draw', () {
    test('a big wardrobe still yields recommendations, not an empty cap', () async {
      // 60 tops x 60 bottoms x 1 shoe generates 3600 combinations, which the
      // old engine blocked at 2000. The capped draw keeps it responsive and
      // must still return the requested number of recommendations.
      final wardrobe = <WardrobeItem>[
        for (var i = 0; i < 60; i++)
          _item(id: 'top-$i', category: ItemCategory.top),
        for (var i = 0; i < 60; i++)
          _item(id: 'bottom-$i', category: ItemCategory.bottom),
        _item(id: 'shoes', category: ItemCategory.shoes),
      ];
      final engine = RecommendationEngine();
      final countBefore = DateTime.now();

      final results = await engine.recommend(
        wardrobe: wardrobe,
        savedOutfits: const <Outfit>[],
        context: _winter,
        now: _now,
        limit: 5,
      );

      expect(results, hasLength(5));
      expect(results.every((r) => r.isNew), isTrue);
      // Responsive even on a wardrobe over the old hard cap.
      expect(
        DateTime.now().difference(countBefore).inSeconds,
        lessThan(5),
      );
    });

    test('a wardrobe that only fits the tail still recommends', () async {
      // Items near the start of each category list are winter-UNSUITABLE, so
      // only the tail (past index 0) can be combined. A candidate draw that
      // stops at the head would find nothing.
      final wardrobe = <WardrobeItem>[
        _item(
          id: 'top-0',
          category: ItemCategory.top,
          seasons: const <Season>{Season.summer},
        ),
        _item(
          id: 'bottom-0',
          category: ItemCategory.bottom,
          seasons: const <Season>{Season.summer},
        ),
        for (var i = 1; i < 40; i++)
          _item(id: 'top-$i', category: ItemCategory.top),
        for (var i = 1; i < 40; i++)
          _item(id: 'bottom-$i', category: ItemCategory.bottom),
        _item(id: 'shoes', category: ItemCategory.shoes),
      ];
      final engine = RecommendationEngine();

      final results = await engine.recommend(
        wardrobe: wardrobe,
        savedOutfits: const <Outfit>[],
        context: _winter,
        now: _now,
        limit: 5,
      );

      expect(results, isNotEmpty);
      // None of the winter-suitable (tail) items are excluded by the cap.
      final tops = results.take(1).expand((r) => r.itemIds).where(
            (id) => id.startsWith('top-'),
          );
      expect(tops, isNotEmpty);
    });

    test('the same input draws the same recommendations (stability)', () async {
      final wardrobe = <WardrobeItem>[
        for (var i = 0; i < 10; i++)
          _item(id: 'top-$i', category: ItemCategory.top),
        for (var i = 0; i < 10; i++)
          _item(id: 'bottom-$i', category: ItemCategory.bottom),
        _item(id: 'shoes', category: ItemCategory.shoes),
      ];
      final engine = RecommendationEngine();
      final a = await engine.recommend(
        wardrobe: wardrobe,
        savedOutfits: const <Outfit>[],
        context: _winter,
        now: _now,
        limit: 5,
      );
      final b = await engine.recommend(
        wardrobe: wardrobe,
        savedOutfits: const <Outfit>[],
        context: _winter,
        now: _now,
        limit: 5,
      );

      expect(
        a.map((r) => sortedKey(r.itemIds)).toList(),
        b.map((r) => sortedKey(r.itemIds)).toList(),
      );
    });
  });
}

String sortedKey(List<String> itemIds) {
  final sorted = itemIds.toList()..sort();
  return sorted.join(',');
}