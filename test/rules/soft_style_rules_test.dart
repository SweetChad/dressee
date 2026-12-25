import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation_engine.dart';
import 'package:dressee/domain/rules/style_engine.dart';
import 'package:dressee/domain/rules/style_rule.dart';
import 'package:flutter_test/flutter_test.dart';

const OutfitContext summerSunny = OutfitContext(
  season: Season.summer,
  weather: Weather.sunny,
  dayPart: DayPart.day,
);

final DateTime _now = DateTime.utc(2026, 12, 14, 12);

WardrobeItem _item({
  required String id,
  ItemCategory category = ItemCategory.top,
  Set<Season> seasons = const {Season.summer},
}) {
  return WardrobeItem(
    id: id,
    name: 'Item $id',
    category: category,
    colors: const <String>['#FFFFFF'],
    seasons: seasons,
    formality: Formality.casual,
    pattern: Pattern.solid,
    createdAt: DateTime.utc(2026, 12, 1),
  );
}

class _FixedPenaltyRule implements StyleRule {
  const _FixedPenaltyRule(this.penalty);

  final int penalty;

  @override
  String get id => 'fixed';

  @override
  RuleViolation? evaluate(List<WardrobeItem> items, OutfitContext context) {
    return RuleViolation(
      ruleId: id,
      severity: RuleSeverity.warning,
      penalty: penalty,
      message: 'fixed warning',
    );
  }
}

void main() {
  group('RuleViolation penalty', () {
    test('defaults to 20 for errors and 5 for warnings', () {
      const error = RuleViolation(
        ruleId: 'e',
        severity: RuleSeverity.error,
        message: 'error',
      );
      const warning = RuleViolation(
        ruleId: 'w',
        severity: RuleSeverity.warning,
        message: 'warning',
      );

      expect(error.penalty, 20);
      expect(warning.penalty, 5);
    });

    test('accepts an explicit soft penalty and includes it in equality', () {
      const custom = RuleViolation(
        ruleId: 'e',
        severity: RuleSeverity.error,
        message: 'error',
        penalty: 7,
      );
      const defaultError = RuleViolation(
        ruleId: 'e',
        severity: RuleSeverity.error,
        message: 'error',
      );

      expect(custom.penalty, 7);
      expect(custom, isNot(defaultError));
      expect(custom.toString(), contains('7'));
    });
  });

  group('StyleEvaluation contributions', () {
    test('subtracts explicit penalties and exposes each contribution', () {
      final result = StyleEngine(
        rules: const <StyleRule>[_FixedPenaltyRule(12)],
      ).evaluate(const <WardrobeItem>[], summerSunny);

      expect(result.score, 88);
      expect(result.passes, isTrue);
      expect(result.violations.single.penalty, 12);
      expect(result.contributions, hasLength(1));
      expect(result.contributions.single.text, 'fixed warning');
      expect(result.contributions.single.delta, -12);
      expect(() => result.contributions.clear(), throwsUnsupportedError);
    });

    test('sums rule penalties in the score', () {
      final result = StyleEngine().evaluate(
        const <WardrobeItem>[],
        summerSunny,
      );

      expect(result.violations.single.penalty, 20);
      expect(result.score, 80);
      expect(result.contributions.single.delta, -20);
    });
  });

  group('RecommendationEngine contributions', () {
    test('shows the penalty next to a rule reason', () async {
      final results = await RecommendationEngine().recommend(
        wardrobe: <WardrobeItem>[
          _item(id: 'top'),
          _item(id: 'bottom', category: ItemCategory.bottom),
          _item(id: 'shoes', category: ItemCategory.shoes),
          _item(
            id: 'winter-hat',
            category: ItemCategory.headwear,
            seasons: const {Season.winter},
          ),
        ],
        savedOutfits: <Outfit>[
          Outfit(
            id: 'cold',
            name: 'С зимней шапкой',
            itemIds: const <String>['top', 'bottom', 'shoes', 'winter-hat'],
            context: summerSunny,
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        ],
        context: summerSunny,
        now: _now,
        limit: 5,
      );

      final result = results.singleWhere((entry) => entry.outfitId == 'cold');
      expect(result.styleScore, 95);
      expect(result.reasons, contains('«Item winter-hat» не подходит для лета'));
      final contribution = result.contributions.singleWhere(
        (entry) => entry.text == '«Item winter-hat» не подходит для лета',
      );
      expect(contribution.delta, -5);
      expect(
        100 +
            result.contributions.fold<int>(
              0,
              (sum, entry) => sum + entry.delta,
            ),
        result.styleScore,
      );
    });
  });
}
