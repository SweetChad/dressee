import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/services/recognition/stub_recognition_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  RecognizedItem buildItem({
    ItemCategory category = ItemCategory.top,
    List<String> colors = const ['#1C1B1A'],
    Pattern pattern = Pattern.solid,
    double confidence = 0.8,
    String? suggestedName = 'Top',
  }) {
    return RecognizedItem(
      category: category,
      colors: colors,
      pattern: pattern,
      confidence: confidence,
      suggestedName: suggestedName,
    );
  }

  RecognitionResult buildResult({
    List<RecognizedItem>? items,
    double confidence = 0.8,
  }) {
    return RecognitionResult(
      items: items ?? [buildItem()],
      confidence: confidence,
    );
  }

  group('RecognizedItem', () {
    test('creates an instance with provided values', () {
      final item = buildItem(
        category: ItemCategory.dress,
        colors: const ['#FFFFFF', '#1C1B1A'],
        pattern: Pattern.floral,
        confidence: 0.65,
        suggestedName: 'Floral dress',
      );

      expect(item.category, ItemCategory.dress);
      expect(item.colors, ['#FFFFFF', '#1C1B1A']);
      expect(item.pattern, Pattern.floral);
      expect(item.confidence, 0.65);
      expect(item.suggestedName, 'Floral dress');
    });

    test('allows a null suggestedName', () {
      expect(buildItem(suggestedName: null).suggestedName, isNull);
    });

    test('accepts confidence bounds of 0 and 1', () {
      expect(buildItem(confidence: 0).confidence, 0);
      expect(buildItem(confidence: 1).confidence, 1);
    });

    test('rejects confidence outside the unit interval', () {
      for (final confidence in [-0.01, 1.01, double.negativeInfinity,
        double.infinity]) {
        expect(
          () => buildItem(confidence: confidence),
          throwsArgumentError,
          reason: 'confidence $confidence should be rejected',
        );
      }
    });

    test('rejects a NaN confidence', () {
      expect(() => buildItem(confidence: double.nan), throwsArgumentError);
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

    test('defensively copies colors', () {
      final colors = ['#FFFFFF'];
      final item = buildItem(colors: colors);

      colors.add('#000000');

      expect(item.colors, ['#FFFFFF']);
      expect(() => item.colors.add('#000000'), throwsUnsupportedError);
    });

    test('has value equality and matching hashCode', () {
      expect(buildItem(), buildItem());
      expect(buildItem().hashCode, buildItem().hashCode);
      expect(buildItem(category: ItemCategory.dress), isNot(buildItem()));
      expect(
        buildItem(colors: const ['#FFFFFF']),
        isNot(buildItem()),
      );
    });

    test('has a readable toString', () {
      final text = buildItem(category: ItemCategory.dress).toString();
      expect(text, contains('dress'));
      expect(text, contains('0.8'));
    });
  });

  group('RecognitionResult', () {
    test('creates an instance with provided values', () {
      final items = [buildItem(), buildItem(category: ItemCategory.bottom)];
      final result = buildResult(items: items, confidence: 0.7);

      expect(result.items, items);
      expect(result.confidence, 0.7);
    });

    test('rejects empty items', () {
      expect(() => buildResult(items: const []), throwsArgumentError);
    });

    test('rejects confidence outside the unit interval', () {
      for (final confidence in [-0.1, 1.1, double.nan]) {
        expect(
          () => buildResult(confidence: confidence),
          throwsArgumentError,
          reason: 'confidence $confidence should be rejected',
        );
      }
    });

    test('exposes items as an unmodifiable list', () {
      final result = buildResult();
      expect(() => result.items.add(buildItem()), throwsUnsupportedError);
    });

    test('exposes the first item as primary', () {
      final first = buildItem(category: ItemCategory.dress);
      final second = buildItem(category: ItemCategory.bottom);
      final result = buildResult(items: [first, second]);

      expect(result.primary, first);
    });

    test('has value equality and matching hashCode', () {
      expect(buildResult(), buildResult());
      expect(buildResult().hashCode, buildResult().hashCode);

      final other = buildResult(
        items: [buildItem(category: ItemCategory.dress)],
      );
      expect(other, isNot(buildResult()));
    });
  });

  group('StubRecognitionService', () {
    test('is usable through the RecognitionService interface', () async {
      final RecognitionService service = StubRecognitionService();

      final result = await service.recognizeItem('/photos/summer_dress.jpg');

      expect(result.items, isNotEmpty);
    });

    test('rejects an empty or blank path', () async {
      final service = StubRecognitionService();

      await expectLater(service.recognizeItem(''), throwsArgumentError);
      await expectLater(service.recognizeItem('   '), throwsArgumentError);
      await expectLater(service.recognizeOutfit(''), throwsArgumentError);
    });

    test('is deterministic for the same path', () async {
      final service = StubRecognitionService();

      final first = await service.recognizeItem('/photos/summer_dress.jpg');
      final second = await service.recognizeItem('/photos/summer_dress.jpg');

      expect(second, first);
      expect(second.hashCode, first.hashCode);
    });

    test('maps path keywords to categories', () async {
      final service = StubRecognitionService();

      final cases = <String, ItemCategory>{
        '/photos/summer_dress.jpg': ItemCategory.dress,
        '/photos/red_shoes.png': ItemCategory.shoes,
        '/photos/leather_boots.jpg': ItemCategory.shoes,
        '/photos/winter_coat.jpg': ItemCategory.outerwear,
        '/photos/denim_jacket.jpg': ItemCategory.outerwear,
        '/photos/blue_jeans.jpg': ItemCategory.bottom,
        '/photos/trousers.jpg': ItemCategory.bottom,
        '/photos/pants.jpg': ItemCategory.bottom,
        '/photos/plain_tshirt.jpg': ItemCategory.top,
        '/photos/mystery.jpg': ItemCategory.top,
      };

      for (final entry in cases.entries) {
        final result = await service.recognizeItem(entry.key);
        expect(
          result.items.single.category,
          entry.value,
          reason: 'path ${entry.key} should map to ${entry.value.name}',
        );
      }
    });

    test('uses default tag values for recognized items', () async {
      final service = StubRecognitionService();

      final item = (await service.recognizeItem('/photos/dress.jpg')).primary;

      expect(item, isNotNull);
      expect(item!.colors, ['#1C1B1A']);
      expect(item.pattern, Pattern.solid);
      expect(item.confidence, 0.8);
      expect(item.suggestedName, 'Dress');
    });

    test('returns a configured override for a known path', () async {
      final override = RecognitionResult(
        items: [
          RecognizedItem(
            category: ItemCategory.accessory,
            colors: const ['#ABCDEF'],
            pattern: Pattern.graphic,
            confidence: 0.99,
            suggestedName: 'Scarf',
          ),
        ],
        confidence: 0.95,
      );
      final service = StubRecognitionService(
        overrides: {'/photos/scarf.jpg': override},
      );

      expect(await service.recognizeItem('/photos/scarf.jpg'), override);
      expect(await service.recognizeOutfit('/photos/scarf.jpg'), override);
    });

    test('recognizes an outfit as a top and a bottom', () async {
      final service = StubRecognitionService();

      final result = await service.recognizeOutfit('/photos/look.jpg');

      expect(result.items, hasLength(2));
      expect(
        result.items.map((item) => item.category).toList(),
        [ItemCategory.top, ItemCategory.bottom],
      );
      expect(result.confidence, 0.7);
    });

    test('keeps all confidences within the unit interval', () async {
      final service = StubRecognitionService();

      final item = await service.recognizeItem('/photos/dress.jpg');
      final outfit = await service.recognizeOutfit('/photos/look.jpg');

      expect(item.confidence, inInclusiveRange(0, 1));
      for (final recognized in item.items) {
        expect(recognized.confidence, inInclusiveRange(0, 1));
      }
      expect(outfit.confidence, inInclusiveRange(0, 1));
      for (final recognized in outfit.items) {
        expect(recognized.confidence, inInclusiveRange(0, 1));
      }
    });
  });
}
