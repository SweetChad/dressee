import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/rules/rules.dart';
import 'package:flutter_test/flutter_test.dart';

WardrobeItem _item(String id, List<String> colors) => WardrobeItem(
  id: id,
  name: id,
  category: ItemCategory.top,
  colors: colors,
  seasons: Season.values.toSet(),
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: DateTime.utc(2026, 12, 1),
);

void main() {
  test('photo-averaged black, white and grey count as neutral', () {
    final violation = const ColorRule().evaluate([
      _item('a', const ['#0B0A09', '#F7F6F2', '#7D7F82']),
      _item('b', const ['#FF0000', '#00FF00']),
    ], const OutfitContext());

    expect(violation, isNull);
  });

  test('near shades of one hue count as a single accent color', () {
    final violation = const ColorRule().evaluate([
      _item('a', const ['#D02020']),
      _item('b', const ['#C81E28']),
      _item('c', const ['#00FF00']),
    ], const OutfitContext());

    expect(violation, isNull);
  });

  test('three distinct hue groups still trigger the warning', () {
    final violation = const ColorRule().evaluate([
      _item('a', const ['#D02020']),
      _item('b', const ['#C81E28']),
      _item('c', const ['#00FF00']),
      _item('d', const ['#0000FF']),
    ], const OutfitContext());

    expect(violation, isNotNull);
    expect(violation!.ruleId, 'color');
    expect(violation.message, contains('(3)'));
  });
}
