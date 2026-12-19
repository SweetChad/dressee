import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation_engine.dart';
import 'package:flutter_test/flutter_test.dart';

WardrobeItem item(
  String id, {
  ItemCategory category = ItemCategory.top,
  Set<Season> seasons = const {Season.summer},
}) {
  return WardrobeItem(
    id: id,
    name: id,
    category: category,
    colors: const ['#000000'],
    seasons: seasons,
    formality: Formality.casual,
    pattern: Pattern.solid,
    createdAt: DateTime.utc(2026, 12, 1),
  );
}

Outfit outfit(String id, List<String> itemIds) {
  return Outfit(
    id: id,
    name: id,
    itemIds: itemIds,
    context: const OutfitContext(),
    createdAt: DateTime.utc(2026, 12, 1),
  );
}

const OutfitContext summerCtx = OutfitContext();
final DateTime _now = DateTime.utc(2026, 12, 1, 12);

void main() {
  group('season exclusion in RecommendationEngine', () {
    test('drops a saved outfit with two wrong-season items', () async {
      final results = await RecommendationEngine().recommend(
        wardrobe: [
          item(
            'cold-top',
            category: ItemCategory.top,
            seasons: const {Season.winter},
          ),
          item(
            'cold-bottom',
            category: ItemCategory.bottom,
            seasons: const {Season.winter},
          ),
          item(
            'shoes',
            category: ItemCategory.shoes,
            seasons: Season.values.toSet(),
          ),
        ],
        savedOutfits: [
          outfit('bad', const ['cold-top', 'cold-bottom']),
          outfit('good', const ['shoes']),
        ],
        context: summerCtx,
        now: _now,
      );
      expect(results.map((r) => r.outfitId), isNot(contains('bad')));
      expect(results.map((r) => r.outfitId), contains('good'));
    });

    test('keeps a saved outfit with exactly one wrong-season item and names it', () async {
      final results = await RecommendationEngine().recommend(
        wardrobe: [
          item(
            'cold-top',
            category: ItemCategory.top,
            seasons: const {Season.winter},
          ),
          item(
            'shoes',
            category: ItemCategory.shoes,
            seasons: Season.values.toSet(),
          ),
        ],
        savedOutfits: [outfit('one', const ['cold-top', 'shoes'])],
        context: summerCtx,
        now: _now,
      );
      final kept = results.singleWhere((r) => r.outfitId == 'one');
      expect(kept.reasons, contains('«cold-top» не подходит для лета'));
    });

    test('generated combinations with two wrong-season items are never offered', () async {
      final results = await RecommendationEngine().recommend(
        wardrobe: [
          item(
            'cold-top',
            category: ItemCategory.top,
            seasons: const {Season.winter},
          ),
          item(
            'cold-bottom',
            category: ItemCategory.bottom,
            seasons: const {Season.winter},
          ),
          item(
            'shoes',
            category: ItemCategory.shoes,
            seasons: Season.values.toSet(),
          ),
        ],
        savedOutfits: const [],
        context: summerCtx,
        now: _now,
      );
      expect(results, isEmpty);
    });
  });
}
