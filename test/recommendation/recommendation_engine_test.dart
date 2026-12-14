import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation.dart';
import 'package:dressee/domain/recommendation/recommendation_engine.dart';
import 'package:flutter_test/flutter_test.dart';

const OutfitContext summerSunny = OutfitContext(
  season: Season.summer,
  weather: Weather.sunny,
  dayPart: DayPart.day,
);

final DateTime _now = DateTime.utc(2026, 12, 14, 12);
final DateTime _createdAt = DateTime.utc(2026, 12, 1, 9);

WardrobeItem item({
  required String id,
  required ItemCategory category,
  Set<Season> seasons = const {Season.summer},
  Formality formality = Formality.casual,
  Pattern pattern = Pattern.solid,
  List<String> colors = const ['#000000'],
}) {
  return WardrobeItem(
    id: id,
    name: 'Item $id',
    category: category,
    colors: colors,
    seasons: seasons,
    formality: formality,
    pattern: pattern,
    createdAt: _createdAt,
  );
}

Outfit outfit({
  required String id,
  required List<String> itemIds,
  DateTime? lastShownAt,
  OutfitContext context = summerSunny,
}) {
  return Outfit(
    id: id,
    name: 'Outfit $id',
    itemIds: itemIds,
    context: context,
    createdAt: _createdAt,
    lastShownAt: lastShownAt,
  );
}

List<WardrobeItem> basicWardrobe() => [
  item(id: 'top', category: ItemCategory.top),
  item(id: 'bottom', category: ItemCategory.bottom),
  item(id: 'shoes', category: ItemCategory.shoes),
  item(id: 'dress', category: ItemCategory.dress),
];

String sortedKey(List<String> itemIds) {
  final sorted = itemIds.toList()..sort();
  return sorted.join(',');
}

void main() {
  group('Recommendation', () {
    test('exposes unmodifiable lists and value equality', () {
      final a = Recommendation(
        itemIds: ['top', 'bottom', 'shoes'],
        outfitId: 'outfit-1',
        styleScore: 90,
        reasons: ['reason'],
        isNew: false,
      );
      final b = Recommendation(
        itemIds: ['top', 'bottom', 'shoes'],
        outfitId: 'outfit-1',
        styleScore: 90,
        reasons: ['reason'],
        isNew: false,
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.toString(), contains('outfit-1'));
      expect(a.itemIds, ['top', 'bottom', 'shoes']);
      expect(() => a.itemIds.add('extra'), throwsUnsupportedError);
      expect(() => a.reasons.add('extra'), throwsUnsupportedError);
      expect(
        a,
        isNot(
          Recommendation(
            itemIds: ['top', 'bottom', 'shoes'],
            outfitId: 'outfit-1',
            styleScore: 90,
            reasons: ['reason'],
            isNew: true,
          ),
        ),
      );
    });
  });

  group('RecommendationEngine generated combinations', () {
    test('generates new dress and top/bottom combinations', () async {
      final results = await RecommendationEngine().recommend(
        wardrobe: basicWardrobe(),
        savedOutfits: const <Outfit>[],
        context: summerSunny,
        now: _now,
      );

      expect(results, hasLength(2));
      expect(results.every((result) => result.isNew), isTrue);
      expect(results.every((result) => result.outfitId == null), isTrue);
      expect(
        results.map((result) => sortedKey(result.itemIds)).toSet(),
        {'dress,shoes', 'bottom,shoes,top'},
      );

      final topBottom = results.singleWhere(
        (result) => result.itemIds.contains('top'),
      );
      expect(topBottom.itemIds, ['top', 'bottom', 'shoes']);
      expect(topBottom.styleScore, 100);
      expect(topBottom.reasons, isEmpty);
    });

    test('adds outerwear only for wet or cold weather', () async {
      final wardrobe = [
        ...basicWardrobe(),
        item(id: 'coat', category: ItemCategory.outerwear),
      ];
      const rain = OutfitContext(
        season: Season.summer,
        weather: Weather.rain,
        dayPart: DayPart.day,
      );

      final rainy = await RecommendationEngine().recommend(
        wardrobe: wardrobe,
        savedOutfits: const <Outfit>[],
        context: rain,
        now: _now,
      );
      expect(rainy, isNotEmpty);
      expect(rainy.every((result) => result.itemIds.contains('coat')), isTrue);

      final sunny = await RecommendationEngine().recommend(
        wardrobe: wardrobe,
        savedOutfits: const <Outfit>[],
        context: summerSunny,
        now: _now,
      );
      expect(sunny.every((result) => !result.itemIds.contains('coat')), isTrue);
    });
  });

  group('RecommendationEngine limit', () {
    test('respects the limit and returns fewer when scarce', () async {
      final wardrobe = [
        item(id: 'top-a', category: ItemCategory.top),
        item(id: 'top-b', category: ItemCategory.top),
        item(id: 'bottom-a', category: ItemCategory.bottom),
        item(id: 'bottom-b', category: ItemCategory.bottom),
        item(id: 'shoes', category: ItemCategory.shoes),
      ];

      final limited = await RecommendationEngine().recommend(
        wardrobe: wardrobe,
        savedOutfits: const <Outfit>[],
        context: summerSunny,
        now: _now,
        limit: 2,
      );
      expect(limited, hasLength(2));

      final scarce = await RecommendationEngine().recommend(
        wardrobe: basicWardrobe(),
        savedOutfits: const <Outfit>[],
        context: summerSunny,
        now: _now,
      );
      expect(scarce, hasLength(2));
    });

    test('rejects a limit outside 1..5', () async {
      final engine = RecommendationEngine();

      await expectLater(
        engine.recommend(
          wardrobe: basicWardrobe(),
          savedOutfits: const <Outfit>[],
          context: summerSunny,
          now: _now,
          limit: 0,
        ),
        throwsArgumentError,
      );
      await expectLater(
        engine.recommend(
          wardrobe: basicWardrobe(),
          savedOutfits: const <Outfit>[],
          context: summerSunny,
          now: _now,
          limit: 6,
        ),
        throwsArgumentError,
      );
    });
  });

  group('RecommendationEngine saved outfits', () {
    test('includes a saved outfit and suppresses its generated duplicate', () async {
      final saved = [outfit(id: 'saved', itemIds: ['top', 'bottom', 'shoes'])];

      final results = await RecommendationEngine().recommend(
        wardrobe: basicWardrobe(),
        savedOutfits: saved,
        context: summerSunny,
        now: _now,
      );

      final duplicates = results
          .where((result) => sortedKey(result.itemIds) == 'bottom,shoes,top')
          .toList();
      expect(duplicates, hasLength(1));
      expect(duplicates.single.isNew, isFalse);
      expect(duplicates.single.outfitId, 'saved');
      expect(duplicates.single.itemIds, ['top', 'bottom', 'shoes']);
    });

    test('skips saved outfits that reference missing wardrobe items', () async {
      final results = await RecommendationEngine().recommend(
        wardrobe: basicWardrobe(),
        savedOutfits: [
          outfit(id: 'missing', itemIds: ['top', 'ghost']),
          outfit(id: 'partial', itemIds: ['bottom']),
        ],
        context: summerSunny,
        now: _now,
      );

      expect(results.every((result) => result.outfitId != 'missing'), isTrue);
      expect(results.any((result) => result.outfitId == 'partial'), isTrue);
    });

    test('exposes style violation messages as reasons', () async {
      final results = await RecommendationEngine().recommend(
        wardrobe: [
          item(id: 'top', category: ItemCategory.top),
          item(id: 'shoes', category: ItemCategory.shoes),
        ],
        savedOutfits: [
          outfit(id: 'incomplete', itemIds: ['top', 'shoes']),
        ],
        context: summerSunny,
        now: _now,
      );

      expect(
        results.singleWhere((result) => result.outfitId == 'incomplete').reasons,
        isNotEmpty,
      );
    });
  });

  group('RecommendationEngine ordering', () {
    test('recent outfit moves to the end but stays in the results', () async {
      final wardrobe = [
        item(id: 'dress', category: ItemCategory.dress),
        item(id: 'shoes', category: ItemCategory.shoes),
        item(id: 'acc-a', category: ItemCategory.accessory),
        item(id: 'acc-b', category: ItemCategory.accessory),
      ];
      final recent = outfit(
        id: 'recent',
        itemIds: ['acc-b'],
        lastShownAt: _now.subtract(const Duration(days: 2)),
      );
      final old = outfit(
        id: 'old',
        itemIds: ['acc-a'],
        lastShownAt: _now.subtract(const Duration(days: 30)),
      );

      final results = await RecommendationEngine().recommend(
        wardrobe: wardrobe,
        savedOutfits: [recent, old],
        context: summerSunny,
        now: _now,
      );

      final outfitIds = results.map((result) => result.outfitId).toList();
      expect(outfitIds, contains('recent'));
      expect(outfitIds, contains('old'));
      expect(outfitIds.last, 'recent');
      expect(outfitIds.indexOf('old'), lessThan(outfitIds.indexOf('recent')));
    });

    test('an outfit shown outside the window is not deprioritized', () async {
      final wardrobe = [
        item(id: 'nice', category: ItemCategory.accessory),
        item(
          id: 'cold',
          category: ItemCategory.accessory,
          seasons: const {Season.winter},
        ),
      ];
      final old = outfit(
        id: 'old',
        itemIds: ['nice'],
        lastShownAt: _now.subtract(const Duration(days: 30)),
      );
      final mismatched = outfit(
        id: 'mismatched',
        itemIds: ['cold'],
        context: const OutfitContext(
          season: Season.winter,
          weather: Weather.sunny,
          dayPart: DayPart.day,
        ),
      );

      final results = await RecommendationEngine().recommend(
        wardrobe: wardrobe,
        savedOutfits: [mismatched, old],
        context: summerSunny,
        now: _now,
      );

      final outfitIds = results.map((result) => result.outfitId).toList();
      expect(outfitIds, ['old', 'mismatched']);
      expect(
        results.firstWhere((result) => result.outfitId == 'old').styleScore,
        greaterThan(
          results
              .firstWhere((result) => result.outfitId == 'mismatched')
              .styleScore,
        ),
      );
    });

    test('orders non-recent results by style score descending', () async {
      final wardrobe = [
        item(id: 'top-good', category: ItemCategory.top),
        item(id: 'bottom-good', category: ItemCategory.bottom),
        item(id: 'shoes-good', category: ItemCategory.shoes),
        item(
          id: 'top-cold',
          category: ItemCategory.top,
          seasons: const {Season.winter},
        ),
        item(id: 'bottom-cold', category: ItemCategory.bottom),
        item(id: 'shoes-cold', category: ItemCategory.shoes),
      ];
      final high = outfit(
        id: 'high',
        itemIds: ['top-good', 'bottom-good', 'shoes-good'],
      );
      final low = outfit(
        id: 'low',
        itemIds: ['top-cold', 'bottom-cold', 'shoes-cold'],
      );

      final results = await RecommendationEngine().recommend(
        wardrobe: wardrobe,
        savedOutfits: [low, high],
        context: summerSunny,
        now: _now,
      );

      final outfitIds = results.map((result) => result.outfitId).toList();
      expect(outfitIds.indexOf('high'), lessThan(outfitIds.indexOf('low')));
      expect(
        results.firstWhere((result) => result.outfitId == 'high').styleScore,
        greaterThan(
          results.firstWhere((result) => result.outfitId == 'low').styleScore,
        ),
      );
    });
  });

  group('RecommendationEngine empty input', () {
    test('returns no results for an empty wardrobe', () async {
      final results = await RecommendationEngine().recommend(
        wardrobe: const <WardrobeItem>[],
        savedOutfits: [outfit(id: 'ghost', itemIds: ['top'])],
        context: summerSunny,
        now: _now,
      );

      expect(results, isEmpty);
    });
  });
}
