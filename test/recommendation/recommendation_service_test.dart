import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:flutter_test/flutter_test.dart';

const OutfitContext summerSunny = OutfitContext(
  season: Season.summer,
  weather: Weather.sunny,
  dayPart: DayPart.day,
);

final DateTime _now = DateTime.utc(2026, 12, 14, 12);
final DateTime _createdAt = DateTime.utc(2026, 12, 1, 9);

WardrobeItem item(String id, ItemCategory category) => WardrobeItem(
  id: id,
  name: 'Item $id',
  category: category,
  colors: const ['#000000'],
  seasons: const {Season.summer},
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: _createdAt,
);

Outfit savedOutfit() => Outfit(
  id: 'saved',
  name: 'Saved',
  itemIds: const ['top', 'bottom', 'shoes'],
  context: summerSunny,
  createdAt: _createdAt,
);

List<WardrobeItem> wardrobeItems() => [
  item('top', ItemCategory.top),
  item('bottom', ItemCategory.bottom),
  item('shoes', ItemCategory.shoes),
  item('dress', ItemCategory.dress),
];

void main() {
  test('reads the wardrobe and outfits from the repositories', () async {
    final wardrobe = InMemoryWardrobeRepository(
      initialItems: wardrobeItems(),
    );
    final outfits = InMemoryOutfitRepository(initialOutfits: [savedOutfit()]);
    final service = RecommendationService(
      wardrobe: wardrobe,
      outfits: outfits,
    );

    final results = await service.recommend(summerSunny, now: _now);

    final saved = results.where((result) => result.outfitId == 'saved');
    expect(saved, hasLength(1));
    expect(saved.single.isNew, isFalse);
    expect(results.any((result) => result.isNew), isTrue);
  });

  test('forwards the limit to the engine', () async {
    final service = RecommendationService(
      wardrobe: InMemoryWardrobeRepository(initialItems: wardrobeItems()),
      outfits: InMemoryOutfitRepository(initialOutfits: [savedOutfit()]),
    );

    final results = await service.recommend(
      summerSunny,
      now: _now,
      limit: 1,
    );

    expect(results, hasLength(1));
  });
}
