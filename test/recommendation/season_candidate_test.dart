import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/outfit_feedback.dart';
import 'package:dressee/domain/recommendation/recommendation_engine.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _now = DateTime.utc(2026, 12, 14, 12);

WardrobeItem _item(
  String id,
  ItemCategory category, {
  Set<Season> seasons = const {Season.summer},
  Formality formality = Formality.casual,
  Pattern pattern = Pattern.solid,
  List<String> colors = const ['#000000'],
}) => WardrobeItem(
  id: id,
  name: id,
  category: category,
  colors: colors,
  seasons: seasons,
  formality: formality,
  pattern: pattern,
  createdAt: DateTime.utc(2026, 11, 1),
);

const OutfitContext _summer = OutfitContext(
  season: Season.summer,
  weather: Weather.sunny,
  dayPart: DayPart.day,
);

void main() {
  test('nonseasonal combinations do not exhaust the candidate budget', () async {
    final wardrobe = <WardrobeItem>[
      for (var i = 0; i < 15; i++)
        _item('winter-top-$i', ItemCategory.top,
            seasons: const {Season.winter}),
      for (var i = 0; i < 8; i++)
        _item('winter-bottom-$i', ItemCategory.bottom,
            seasons: const {Season.winter}),
      for (var i = 0; i < 5; i++)
        _item('winter-shoes-$i', ItemCategory.shoes,
            seasons: const {Season.winter}),
      _item('summer-top', ItemCategory.top),
      _item('summer-bottom', ItemCategory.bottom),
      _item('summer-shoes', ItemCategory.shoes),
    ];

    final results = await RecommendationEngine(maxCandidates: 5).recommend(
      wardrobe: wardrobe,
      savedOutfits: const <Outfit>[],
      context: _summer,
      now: _now,
      limit: 5,
    );

    expect(results, isNotEmpty);
    expect(
      results.first.itemIds,
      containsAll(<String>['summer-top', 'summer-bottom', 'summer-shoes']),
    );
  });

  test('recent feedback outweighs old feedback for similar outfits', () async {
    final wardrobe = <WardrobeItem>[
      _item('a-top', ItemCategory.top),
      _item('a-bottom', ItemCategory.bottom),
      _item('a-shoes', ItemCategory.shoes),
      _item('b-top', ItemCategory.top),
      _item('b-bottom', ItemCategory.bottom),
      _item('b-shoes', ItemCategory.shoes),
    ];
    final oldLike = OutfitFeedback(
      itemIds: const ['a-top', 'a-bottom', 'a-shoes'],
      verdict: OutfitVerdict.like,
      updatedAt: _now.subtract(const Duration(days: 365)),
    );
    final recentLike = OutfitFeedback(
      itemIds: const ['b-top', 'b-bottom', 'b-shoes'],
      verdict: OutfitVerdict.like,
      updatedAt: _now,
    );

    final results = await RecommendationEngine().recommend(
      wardrobe: wardrobe,
      savedOutfits: const <Outfit>[],
      context: _summer,
      now: _now,
      limit: 4,
      feedback: [oldLike, recentLike],
    );

    expect(
      results.first.itemIds.toSet(),
      containsAll(<String>['b-top', 'b-bottom', 'b-shoes']),
    );
  });

  test('feedback influence is capped so rules still matter', () async {
    final badItems = <String>['bad-top', 'bad-bottom', 'bad-shoes'];
    final wardrobe = <WardrobeItem>[
      _item('bad-top', ItemCategory.top,
          seasons: const {Season.winter},
          formality: Formality.sport,
          pattern: Pattern.striped,
          colors: const ['#FF0000']),
      _item('bad-bottom', ItemCategory.bottom,
          formality: Formality.formal,
          pattern: Pattern.striped,
          colors: const ['#00FF00']),
      _item('bad-shoes', ItemCategory.shoes,
          pattern: Pattern.striped,
          colors: const ['#0000FF']),
      _item('good-top', ItemCategory.top),
      _item('good-bottom', ItemCategory.bottom),
      _item('good-shoes', ItemCategory.shoes),
    ];
    final likes = List<OutfitFeedback>.generate(
      30,
      (_) => OutfitFeedback(
        itemIds: badItems,
        verdict: OutfitVerdict.like,
        updatedAt: _now,
      ),
    );

    final results = await RecommendationEngine().recommend(
      wardrobe: wardrobe,
      savedOutfits: const <Outfit>[],
      context: const OutfitContext(
        season: Season.summer,
        weather: Weather.sunny,
        dayPart: DayPart.day,
        occasion: Occasion.work,
      ),
      now: _now,
      limit: 1,
      feedback: likes,
    );

    expect(
      results.single.itemIds,
      containsAll(<String>['good-top', 'good-bottom']),
    );
    expect(
      results.single.itemIds.toSet(),
      isNot(equals(badItems.toSet())),
    );
  });
}
