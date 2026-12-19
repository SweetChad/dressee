import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/rules/rules.dart';
import 'package:dressee/domain/rules/style_rule.dart';
import 'package:flutter_test/flutter_test.dart';

WardrobeItem item(
  String name, {
  ItemCategory category = ItemCategory.top,
  Set<Season> seasons = const {Season.summer},
}) {
  return WardrobeItem(
    id: name,
    name: name,
    category: category,
    colors: const ['#000000'],
    seasons: seasons,
    formality: Formality.casual,
    pattern: Pattern.solid,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

const OutfitContext winterCtx = OutfitContext(season: Season.winter);

void main() {
  group('SeasonRule named reasons', () {
    test('offenders lists every wrong-season item name in input order', () {
      expect(
        const SeasonRule().offenders([
          item('Пальто', seasons: const {Season.summer}),
          item('Шорты', seasons: const {Season.winter}),
          item('Юбка', seasons: const {Season.summer}),
        ], winterCtx),
        ['Пальто', 'Юбка'],
      );
    });

    test('message names each item on its own line with the genitive season', () {
      final v = const SeasonRule().evaluate([
        item('Пальто', seasons: const {Season.summer}),
        item('Юбка', seasons: const {Season.summer}),
      ], winterCtx);
      expect(v, isNotNull);
      expect(v!.ruleId, 'season');
      expect(v.severity, RuleSeverity.warning);
      expect(v.message.split('\n'), const [
        '«Пальто» не подходит для зимы',
        '«Юбка» не подходит для зимы',
      ]);
    });

    test('a single offender yields a single genitive line for summer', () {
      final v = const SeasonRule().evaluate([
        item('Кепка', seasons: const {Season.winter}),
      ], const OutfitContext(season: Season.summer));
      expect(v, isNotNull);
      expect(v!.message, '«Кепка» не подходит для лета');
    });
  });
}
