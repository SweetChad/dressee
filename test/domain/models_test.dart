import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final createdAt = DateTime.utc(2026, 12, 14, 9, 30, 15);
  final lastShownAt = DateTime.utc(2026, 12, 15, 18, 0);

  WardrobeItem buildItem({
    String id = 'item-1',
    String name = 'White shirt',
    ItemCategory category = ItemCategory.top,
    List<String> colors = const ['#FFFFFF'],
    Set<Season> seasons = const {Season.summer, Season.spring},
    Formality formality = Formality.casual,
    Pattern pattern = Pattern.solid,
    String? photoPath = '/photos/shirt.jpg',
    DateTime? createdAtOverride,
    List<String> tags = const ['basic'],
  }) {
    return WardrobeItem(
      id: id,
      name: name,
      category: category,
      colors: colors,
      seasons: seasons,
      formality: formality,
      pattern: pattern,
      photoPath: photoPath,
      createdAt: createdAtOverride ?? createdAt,
      tags: tags,
    );
  }

  OutfitContext buildContext() => const OutfitContext(
    season: Season.summer,
    weather: Weather.sunny,
    dayPart: DayPart.day,
  );

  Outfit buildOutfit({
    String id = 'outfit-1',
    String name = 'Summer walk',
    List<String> itemIds = const ['item-1', 'item-2'],
    OutfitContext? context,
    DateTime? createdAtOverride,
    DateTime? lastShownAtOverride,
    bool favorite = false,
    OutfitSource source = OutfitSource.existing,
    String? photoPath = '/photos/outfit.jpg',
  }) {
    return Outfit(
      id: id,
      name: name,
      itemIds: itemIds,
      context: context ?? buildContext(),
      createdAt: createdAtOverride ?? createdAt,
      lastShownAt: lastShownAtOverride,
      favorite: favorite,
      source: source,
      photoPath: photoPath,
    );
  }

  group('enums', () {
    test('declare the expected values', () {
      expect(ItemCategory.values.map((value) => value.name).toList(), [
        'top',
        'bottom',
        'dress',
        'outerwear',
        'shoes',
        'accessory',
        'bag',
        'headwear',
        'other',
      ]);
      expect(Season.values.map((value) => value.name).toList(), [
        'winter',
        'spring',
        'summer',
        'autumn',
      ]);
      expect(Weather.values.map((value) => value.name).toList(), [
        'sunny',
        'cloudy',
        'rain',
        'snow',
        'hot',
        'cold',
      ]);
      expect(DayPart.values.map((value) => value.name).toList(), [
        'morning',
        'day',
        'evening',
        'night',
      ]);
      expect(Formality.values.map((value) => value.name).toList(), [
        'sport',
        'casual',
        'smartCasual',
        'business',
        'formal',
      ]);
      expect(Pattern.values.map((value) => value.name).toList(), [
        'solid',
        'striped',
        'checkered',
        'floral',
        'graphic',
        'other',
      ]);
      expect(OutfitSource.values.map((value) => value.name).toList(), [
        'existing',
        'generated',
      ]);
    });
  });

  group('OutfitContext', () {
    test('uses default values when none are provided', () {
      const context = OutfitContext();
      expect(context.season, Season.summer);
      expect(context.weather, Weather.sunny);
      expect(context.dayPart, DayPart.day);
    });

    test('creates an instance with provided values', () {
      final context = buildContext();
      expect(context.season, Season.summer);
      expect(context.weather, Weather.sunny);
      expect(context.dayPart, DayPart.day);
    });

    test('round-trips through JSON', () {
      final context = buildContext();
      final json = context.toJson();
      expect(json, {
        'season': 'summer',
        'weather': 'sunny',
        'dayPart': 'day',
      });
      expect(OutfitContext.fromJson(json), context);
    });

    test('has value equality and matching hashCode', () {
      expect(buildContext(), buildContext());
      expect(buildContext().hashCode, buildContext().hashCode);
      expect(
        buildContext().copyWith(season: Season.winter),
        isNot(buildContext()),
      );
    });

    test('copyWith replaces only the requested fields', () {
      final updated = buildContext().copyWith(
        weather: Weather.rain,
        dayPart: DayPart.evening,
      );
      expect(updated.season, Season.summer);
      expect(updated.weather, Weather.rain);
      expect(updated.dayPart, DayPart.evening);
    });

    test('rejects unknown enum values in JSON', () {
      expect(
        () => OutfitContext.fromJson({
          'season': 'monsoon',
          'weather': 'sunny',
          'dayPart': 'day',
        }),
        throwsArgumentError,
      );
    });
  });

  group('WardrobeItem', () {
    test('creates an instance with provided values', () {
      final item = buildItem();
      expect(item.id, 'item-1');
      expect(item.name, 'White shirt');
      expect(item.category, ItemCategory.top);
      expect(item.colors, ['#FFFFFF']);
      expect(item.seasons, {Season.summer, Season.spring});
      expect(item.formality, Formality.casual);
      expect(item.pattern, Pattern.solid);
      expect(item.photoPath, '/photos/shirt.jpg');
      expect(item.createdAt, createdAt);
      expect(item.tags, ['basic']);
    });

    test('allows a null photoPath and empty tags', () {
      final item = buildItem(photoPath: null, tags: const []);
      expect(item.photoPath, isNull);
      expect(item.tags, isEmpty);
    });

    test('defensively copies mutable collections', () {
      final colors = ['#FFFFFF'];
      final seasons = {Season.summer};
      final tags = ['basic'];
      final item = WardrobeItem(
        id: 'item-1',
        name: 'White shirt',
        category: ItemCategory.top,
        colors: colors,
        seasons: seasons,
        formality: Formality.casual,
        pattern: Pattern.solid,
        createdAt: createdAt,
        tags: tags,
      );

      colors.add('#000000');
      seasons.add(Season.winter);
      tags.add('sale');

      expect(item.colors, ['#FFFFFF']);
      expect(item.seasons, {Season.summer});
      expect(item.tags, ['basic']);
      expect(() => item.colors.add('#000000'), throwsUnsupportedError);
    });

    test('rejects an empty id', () {
      expect(() => buildItem(id: '  '), throwsArgumentError);
    });

    test('rejects an empty name', () {
      expect(() => buildItem(name: ''), throwsArgumentError);
    });

    test('rejects empty colors', () {
      expect(() => buildItem(colors: const []), throwsArgumentError);
    });

    test('rejects malformed hex colors', () {
      for (final color in ['red', '#FFF', '#GGGGGG', '#1234567']) {
        expect(
          () => buildItem(colors: [color]),
          throwsArgumentError,
          reason: 'color $color should be rejected',
        );
      }
    });

    test('round-trips through JSON', () {
      final item = buildItem();
      final json = item.toJson();
      expect(json['category'], 'top');
      expect(json['formality'], 'casual');
      expect(json['seasons'], ['summer', 'spring']);
      expect(json['createdAt'], createdAt.toIso8601String());

      final restored = WardrobeItem.fromJson(json);
      expect(restored, item);
      expect(restored.hashCode, item.hashCode);
    });

    test('round-trips through JSON without a photo', () {
      final item = buildItem(photoPath: null);
      expect(WardrobeItem.fromJson(item.toJson()), item);
    });

    test('rejects an unknown enum value in JSON', () {
      final json = buildItem().toJson()..['category'] = 'hat';
      expect(() => WardrobeItem.fromJson(json), throwsArgumentError);
    });

    test('rejects malformed colors in JSON', () {
      final json = buildItem().toJson()..['colors'] = ['nope'];
      expect(() => WardrobeItem.fromJson(json), throwsArgumentError);
    });

    test('has value equality and matching hashCode', () {
      expect(buildItem(), buildItem());
      expect(buildItem().hashCode, buildItem().hashCode);
      expect(buildItem(name: 'Other shirt'), isNot(buildItem()));
      expect(
        buildItem(seasons: const {Season.winter}),
        isNot(buildItem()),
      );
    });

    test('copyWith replaces only the requested fields', () {
      final item = buildItem();
      final updated = item.copyWith(
        name: 'Linen shirt',
        category: ItemCategory.dress,
        colors: const ['#000000', '#FFFFFF'],
        seasons: const {Season.summer},
        formality: Formality.formal,
        pattern: Pattern.striped,
        tags: const ['linen'],
      );

      expect(updated.id, item.id);
      expect(updated.name, 'Linen shirt');
      expect(updated.category, ItemCategory.dress);
      expect(updated.colors, ['#000000', '#FFFFFF']);
      expect(updated.seasons, {Season.summer});
      expect(updated.formality, Formality.formal);
      expect(updated.pattern, Pattern.striped);
      expect(updated.photoPath, item.photoPath);
      expect(updated.createdAt, item.createdAt);
      expect(updated.tags, ['linen']);
    });

    test('copyWith can clear the photo', () {
      final cleared = buildItem().copyWith(photoPath: null);
      expect(cleared.photoPath, isNull);
      expect(cleared, isNot(buildItem()));
    });
  });

  group('Outfit', () {
    test('creates an instance with provided values', () {
      final outfit = buildOutfit(
        lastShownAtOverride: lastShownAt,
        favorite: true,
        source: OutfitSource.generated,
      );
      expect(outfit.id, 'outfit-1');
      expect(outfit.name, 'Summer walk');
      expect(outfit.itemIds, ['item-1', 'item-2']);
      expect(outfit.context, buildContext());
      expect(outfit.createdAt, createdAt);
      expect(outfit.lastShownAt, lastShownAt);
      expect(outfit.favorite, isTrue);
      expect(outfit.source, OutfitSource.generated);
      expect(outfit.photoPath, '/photos/outfit.jpg');
    });

    test('defaults to not favorite and an existing source', () {
      final outfit = Outfit(
        id: 'outfit-1',
        name: 'Summer walk',
        itemIds: const ['item-1'],
        context: buildContext(),
        createdAt: createdAt,
      );
      expect(outfit.favorite, isFalse);
      expect(outfit.source, OutfitSource.existing);
      expect(outfit.lastShownAt, isNull);
      expect(outfit.photoPath, isNull);
    });

    test('defensively copies itemIds', () {
      final itemIds = ['item-1'];
      final outfit = Outfit(
        id: 'outfit-1',
        name: 'Summer walk',
        itemIds: itemIds,
        context: buildContext(),
        createdAt: createdAt,
      );
      itemIds.add('item-2');
      expect(outfit.itemIds, ['item-1']);
      expect(() => outfit.itemIds.add('item-2'), throwsUnsupportedError);
    });

    test('rejects an empty id', () {
      expect(() => buildOutfit(id: ''), throwsArgumentError);
    });

    test('rejects an empty name', () {
      expect(() => buildOutfit(name: '   '), throwsArgumentError);
    });

    test('rejects empty itemIds', () {
      expect(() => buildOutfit(itemIds: const []), throwsArgumentError);
    });

    test('rejects duplicate itemIds', () {
      expect(
        () => buildOutfit(itemIds: const ['item-1', 'item-1']),
        throwsArgumentError,
      );
    });

    test('round-trips through JSON', () {
      final outfit = buildOutfit(
        lastShownAtOverride: lastShownAt,
        favorite: true,
        source: OutfitSource.generated,
      );
      final json = outfit.toJson();
      expect(json['createdAt'], createdAt.toIso8601String());
      expect(json['lastShownAt'], lastShownAt.toIso8601String());
      expect(json['favorite'], isTrue);
      expect(json['source'], 'generated');
      expect(json['context'], isA<Map<String, dynamic>>());

      final restored = Outfit.fromJson(json);
      expect(restored, outfit);
      expect(restored.hashCode, outfit.hashCode);
    });

    test('round-trips through JSON without optional dates and photo', () {
      final outfit = buildOutfit(photoPath: null);
      final restored = Outfit.fromJson(outfit.toJson());
      expect(restored, outfit);
      expect(restored.lastShownAt, isNull);
      expect(restored.photoPath, isNull);
    });

    test('rejects an unknown source in JSON', () {
      final json = buildOutfit().toJson()..['source'] = 'borrowed';
      expect(() => Outfit.fromJson(json), throwsArgumentError);
    });

    test('has value equality and matching hashCode', () {
      expect(buildOutfit(), buildOutfit());
      expect(buildOutfit().hashCode, buildOutfit().hashCode);
      expect(buildOutfit(name: 'Other look'), isNot(buildOutfit()));
      expect(
        buildOutfit(itemIds: const ['item-1', 'item-2', 'item-3']),
        isNot(buildOutfit()),
      );
    });

    test('copyWith replaces only the requested fields', () {
      final outfit = buildOutfit();
      final updated = outfit.copyWith(
        name: 'Evening walk',
        itemIds: const ['item-3'],
        context: const OutfitContext(
          season: Season.winter,
          weather: Weather.snow,
          dayPart: DayPart.night,
        ),
        lastShownAt: lastShownAt,
        favorite: true,
        source: OutfitSource.generated,
        photoPath: null,
      );

      expect(updated.id, outfit.id);
      expect(updated.name, 'Evening walk');
      expect(updated.itemIds, ['item-3']);
      expect(updated.context.season, Season.winter);
      expect(updated.createdAt, outfit.createdAt);
      expect(updated.lastShownAt, lastShownAt);
      expect(updated.favorite, isTrue);
      expect(updated.source, OutfitSource.generated);
      expect(updated.photoPath, isNull);
    });

    test('copyWith can clear lastShownAt', () {
      final shown = buildOutfit(lastShownAtOverride: lastShownAt);
      final cleared = shown.copyWith(lastShownAt: null);
      expect(cleared.lastShownAt, isNull);
      expect(cleared, isNot(shown));
    });
  });
}
