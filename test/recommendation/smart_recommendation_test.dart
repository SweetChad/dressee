import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/outfit_feedback.dart';
import 'package:dressee/domain/recommendation/recommendation.dart';
import 'package:dressee/domain/recommendation/recommendation_engine.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:flutter_test/flutter_test.dart';

const OutfitContext summerSunny = OutfitContext(
  season: Season.summer,
  weather: Weather.sunny,
  dayPart: DayPart.day,
);

const OutfitContext workContext = OutfitContext(
  season: Season.summer,
  weather: Weather.sunny,
  dayPart: DayPart.day,
  occasion: Occasion.work,
);

final DateTime _now = DateTime.utc(2026, 12, 14, 12);
final DateTime _createdAt = DateTime.utc(2026, 12, 1, 9);

WardrobeItem item({
  required String id,
  required ItemCategory category,
  Formality formality = Formality.casual,
  Pattern pattern = Pattern.solid,
  List<String> colors = const <String>['#000000'],
  Set<Season> seasons = const <Season>{Season.summer},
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

Set<String> idsOf(Recommendation recommendation) =>
    recommendation.itemIds.toSet();

void main() {
  group('RecommendationEngine occasion', () {
    test('ranks work-appropriate outfits above casual ones', () async {
      final wardrobe = <WardrobeItem>[
        item(id: 'top-c', category: ItemCategory.top),
        item(id: 'bottom-c', category: ItemCategory.bottom),
        item(id: 'shoes-c', category: ItemCategory.shoes),
        item(
          id: 'top-b',
          category: ItemCategory.top,
          formality: Formality.business,
        ),
        item(
          id: 'bottom-b',
          category: ItemCategory.bottom,
          formality: Formality.business,
        ),
        item(
          id: 'shoes-b',
          category: ItemCategory.shoes,
          formality: Formality.business,
        ),
      ];

      final results = await RecommendationEngine().recommend(
        wardrobe: wardrobe,
        savedOutfits: const <Outfit>[],
        context: workContext,
        now: _now,
        limit: 2,
      );

      expect(results, hasLength(2));
      expect(idsOf(results.first), {'top-b', 'bottom-b', 'shoes-b'});
      expect(results.first.styleScore, 100);
      expect(
        results.first.reasons,
        contains('Подходит для повода «Работа».'),
      );

      expect(idsOf(results[1]), {'top-c', 'bottom-c', 'shoes-c'});
      expect(results[1].styleScore, lessThan(results.first.styleScore));
      expect(
        results[1].reasons.any((reason) => reason.contains('Работа')),
        isTrue,
      );
    });

    test('does not add occasion reasons for the everyday default', () async {
      final results = await RecommendationEngine().recommend(
        wardrobe: [
          item(id: 'top', category: ItemCategory.top),
          item(id: 'bottom', category: ItemCategory.bottom),
          item(id: 'shoes', category: ItemCategory.shoes),
        ],
        savedOutfits: const <Outfit>[],
        context: summerSunny,
        now: _now,
      );

      expect(results.single.reasons, isEmpty);
      expect(results.single.styleScore, 100);
    });
  });

  group('RecommendationEngine accessories', () {
    test('offers optional bag, accessory and headwear combinations', () async {
      final results = await RecommendationEngine().recommend(
        wardrobe: [
          item(id: 'top', category: ItemCategory.top),
          item(id: 'bottom', category: ItemCategory.bottom),
          item(id: 'shoes', category: ItemCategory.shoes),
          item(id: 'bag', category: ItemCategory.bag),
          item(id: 'scarf', category: ItemCategory.accessory),
          item(id: 'hat', category: ItemCategory.headwear),
        ],
        savedOutfits: const <Outfit>[],
        context: summerSunny,
        now: _now,
        limit: 5,
      );

      expect(results, hasLength(4));
      final optionals = <String>{'bag', 'scarf', 'hat'};
      expect(
        results.any((result) => idsOf(result).intersection(optionals).length == 1),
        isTrue,
      );
      for (final result in results) {
        expect(
          idsOf(result).intersection(optionals).length,
          lessThanOrEqualTo(1),
          reason: 'at most one optional add-on per generated outfit',
        );
      }
      expect(
        results
            .map((result) => (result.itemIds.toList()..sort()).join(','))
            .toSet(),
        containsAll(<String>[
          'bag,bottom,shoes,top',
          'bottom,scarf,shoes,top',
          'bottom,hat,shoes,top',
        ]),
      );
    });

    test('respects the candidate cap', () async {
      final engine = RecommendationEngine(maxCandidates: 1);
      final results = await engine.recommend(
        wardrobe: [
          item(id: 'top', category: ItemCategory.top),
          item(id: 'bottom', category: ItemCategory.bottom),
          item(id: 'shoes', category: ItemCategory.shoes),
          item(id: 'dress', category: ItemCategory.dress),
        ],
        savedOutfits: const <Outfit>[],
        context: summerSunny,
        now: _now,
      );

      expect(results, hasLength(1));
      expect(results.single.isNew, isTrue);
    });
  });

  group('RecommendationEngine diversity', () {
    test('prefers outfits that share fewer items with already picked looks',
        () async {
      final results = await RecommendationEngine().recommend(
        wardrobe: [
          item(id: 'top-a', category: ItemCategory.top),
          item(id: 'top-b', category: ItemCategory.top),
          item(id: 'bottom-a', category: ItemCategory.bottom),
          item(id: 'bottom-b', category: ItemCategory.bottom),
          item(id: 'shoes-a', category: ItemCategory.shoes),
          item(id: 'shoes-b', category: ItemCategory.shoes),
        ],
        savedOutfits: const <Outfit>[],
        context: summerSunny,
        now: _now,
        limit: 3,
      );

      expect(results, hasLength(3));
      expect(
        idsOf(results[0]).intersection(idsOf(results[1])),
        isEmpty,
        reason: 'the second look should be completely different from the first',
      );
      final keys = results
          .map((result) => (result.itemIds.toList()..sort()).join(','))
          .toSet();
      expect(keys, hasLength(3));
    });
  });

  group('RecommendationEngine feedback', () {
    List<WardrobeItem> wardrobe() => [
      item(id: 'top-a', category: ItemCategory.top),
      item(id: 'top-b', category: ItemCategory.top),
      item(id: 'bottom-a', category: ItemCategory.bottom),
      item(id: 'bottom-b', category: ItemCategory.bottom),
      item(id: 'shoes', category: ItemCategory.shoes),
    ];

    test('likes lift the exact outfit and outfits sharing its items', () async {
      final liked = OutfitFeedback(
        itemIds: const ['top-a', 'bottom-a', 'shoes'],
        verdict: OutfitVerdict.like,
        updatedAt: _now,
      );

      final results = await RecommendationEngine().recommend(
        wardrobe: wardrobe(),
        savedOutfits: const <Outfit>[],
        context: summerSunny,
        now: _now,
        limit: 4,
        feedback: [liked],
      );

      expect(idsOf(results.first), {'top-a', 'bottom-a', 'shoes'});
      expect(
        results.first.reasons,
        contains('Вы отметили этот образ как подходящий.'),
      );
    });

    test('item affinity lifts outfits that contain a liked item', () async {
      final liked = OutfitFeedback(
        itemIds: const ['top-b'],
        verdict: OutfitVerdict.like,
        updatedAt: _now,
      );

      final results = await RecommendationEngine().recommend(
        wardrobe: [
          item(id: 'top-a', category: ItemCategory.top),
          item(id: 'top-b', category: ItemCategory.top),
          item(id: 'bottom', category: ItemCategory.bottom),
          item(id: 'shoes', category: ItemCategory.shoes),
        ],
        savedOutfits: const <Outfit>[],
        context: summerSunny,
        now: _now,
        feedback: [liked],
      );

      expect(idsOf(results.first), contains('top-b'));
    });

    test('dislikes push the exact outfit to the end of the list', () async {
      final disliked = OutfitFeedback(
        itemIds: const ['top-a', 'bottom-a', 'shoes'],
        verdict: OutfitVerdict.dislike,
        updatedAt: _now,
      );

      final results = await RecommendationEngine().recommend(
        wardrobe: wardrobe(),
        savedOutfits: const <Outfit>[],
        context: summerSunny,
        now: _now,
        limit: 4,
        feedback: [disliked],
      );

      expect(idsOf(results.last), {'top-a', 'bottom-a', 'shoes'});
      expect(
        results.last.reasons,
        contains('Вы отметили этот образ как неподходящий.'),
      );
      expect(
        results.last.styleScore,
        lessThan(results.first.styleScore),
      );
    });

    test('recommendation service loads feedback from preferences', () async {
      final preferences = InMemoryPreferenceRepository(
        initialFeedback: [
          OutfitFeedback(
            itemIds: const ['top-a', 'bottom-a', 'shoes'],
            verdict: OutfitVerdict.dislike,
            updatedAt: _now,
          ),
        ],
      );
      final service = RecommendationService(
        wardrobe: InMemoryWardrobeRepository(initialItems: wardrobe()),
        outfits: InMemoryOutfitRepository(),
        preferences: preferences,
      );

      final results = await service.recommend(summerSunny, now: _now);

      expect(results, isNotEmpty);
      expect(idsOf(results.last), {'top-a', 'bottom-a', 'shoes'});
    });

    test('service keeps working when preferences cannot be loaded', () async {
      final service = RecommendationService(
        wardrobe: InMemoryWardrobeRepository(initialItems: wardrobe()),
        outfits: InMemoryOutfitRepository(),
        preferences: _FailingPreferenceRepository(),
      );

      final results = await service.recommend(summerSunny, now: _now);

      expect(results, hasLength(4));
    });
  });
}

class _FailingPreferenceRepository implements PreferenceRepository {
  @override
  Future<List<OutfitFeedback>> getAll() async {
    throw StateError('preferences unavailable');
  }

  @override
  Future<void> remove(List<String> itemIds) async {}

  @override
  Future<void> save(OutfitFeedback feedback) async {}
}
