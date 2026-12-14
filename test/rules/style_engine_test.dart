import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/rules/rules.dart';
import 'package:dressee/domain/rules/style_engine.dart';
import 'package:dressee/domain/rules/style_rule.dart';
import 'package:flutter_test/flutter_test.dart';

const OutfitContext summerSunny = OutfitContext(
  season: Season.summer,
  weather: Weather.sunny,
  dayPart: DayPart.day,
);

final DateTime _createdAt = DateTime.utc(2026, 12, 14);

class _AlwaysFailsRule implements StyleRule {
  const _AlwaysFailsRule(this.id, this.severity);

  @override
  final String id;
  final RuleSeverity severity;

  @override
  RuleViolation? evaluate(List<WardrobeItem> items, OutfitContext context) {
    return RuleViolation(
      ruleId: id,
      severity: severity,
      message: 'failure from $id',
    );
  }
}

class _AlwaysPassesRule implements StyleRule {
  const _AlwaysPassesRule(this.id);

  @override
  final String id;

  @override
  RuleViolation? evaluate(List<WardrobeItem> items, OutfitContext context) {
    return null;
  }
}

WardrobeItem item({
  String id = 'item-1',
  String name = 'Item',
  ItemCategory category = ItemCategory.top,
  List<String> colors = const ['#FFFFFF'],
  Set<Season> seasons = const {Season.summer},
  Formality formality = Formality.casual,
  Pattern pattern = Pattern.solid,
}) {
  return WardrobeItem(
    id: id,
    name: '$name $id',
    category: category,
    colors: colors,
    seasons: seasons,
    formality: formality,
    pattern: pattern,
    createdAt: _createdAt,
  );
}

List<WardrobeItem> validOutfit() => [
  item(id: 'top', category: ItemCategory.top),
  item(id: 'bottom', category: ItemCategory.bottom),
  item(id: 'shoes', category: ItemCategory.shoes),
];

void main() {
  group('RuleViolation', () {
    test('has value equality and a readable toString', () {
      const a = RuleViolation(
        ruleId: 'r',
        severity: RuleSeverity.error,
        message: 'm',
      );
      const b = RuleViolation(
        ruleId: 'r',
        severity: RuleSeverity.error,
        message: 'm',
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.toString(), contains('r'));
      expect(
        a,
        isNot(
          const RuleViolation(
            ruleId: 'r',
            severity: RuleSeverity.warning,
            message: 'm',
          ),
        ),
      );
    });
  });

  group('CompletenessRule', () {
    test('passes with top, bottom and shoes', () {
      expect(
        const CompletenessRule().evaluate(validOutfit(), summerSunny),
        isNull,
      );
    });

    test('passes with a dress and shoes', () {
      final violation = const CompletenessRule().evaluate([
        item(id: 'dress', category: ItemCategory.dress),
        item(id: 'shoes', category: ItemCategory.shoes),
      ], summerSunny);
      expect(violation, isNull);
    });

    test('fails when shoes are missing', () {
      final violation = const CompletenessRule().evaluate([
        item(id: 'top', category: ItemCategory.top),
        item(id: 'bottom', category: ItemCategory.bottom),
      ], summerSunny);
      expect(violation, isNotNull);
      expect(violation!.ruleId, 'completeness');
      expect(violation.severity, RuleSeverity.error);
    });

    test('fails when neither top/bottom nor dress is present', () {
      final violation = const CompletenessRule().evaluate([
        item(id: 'shoes', category: ItemCategory.shoes),
        item(id: 'bag', category: ItemCategory.bag),
      ], summerSunny);
      expect(violation, isNotNull);
      expect(violation!.severity, RuleSeverity.error);
    });

    test('fails on an empty outfit', () {
      final violation = const CompletenessRule().evaluate(
        const <WardrobeItem>[],
        summerSunny,
      );
      expect(violation, isNotNull);
      expect(violation!.ruleId, 'completeness');
      expect(violation.severity, RuleSeverity.error);
    });
  });

  group('FormalityRule', () {
    test('passes when formality differs by at most one step', () {
      final violation = const FormalityRule().evaluate([
        item(id: 'a', formality: Formality.casual),
        item(id: 'b', formality: Formality.smartCasual),
      ], summerSunny);
      expect(violation, isNull);
    });

    test('fails when formality differs by more than one step', () {
      final violation = const FormalityRule().evaluate([
        item(id: 'a', formality: Formality.sport),
        item(id: 'b', formality: Formality.smartCasual),
      ], summerSunny);
      expect(violation, isNotNull);
      expect(violation!.ruleId, 'formality');
      expect(violation.severity, RuleSeverity.error);
    });

    test('passes with a single item', () {
      expect(
        const FormalityRule().evaluate([
          item(formality: Formality.formal),
        ], summerSunny),
        isNull,
      );
    });

    test('passes with no items', () {
      expect(
        const FormalityRule().evaluate(
          const <WardrobeItem>[],
          summerSunny,
        ),
        isNull,
      );
    });
  });

  group('PatternRule', () {
    test('passes with no or one patterned item', () {
      expect(
        const PatternRule().evaluate([
          item(pattern: Pattern.striped),
        ], summerSunny),
        isNull,
      );
      expect(
        const PatternRule().evaluate([
          item(id: 'a'),
          item(id: 'b', pattern: Pattern.floral),
        ], summerSunny),
        isNull,
      );
    });

    test('fails with more than one patterned item', () {
      final violation = const PatternRule().evaluate([
        item(id: 'a', pattern: Pattern.striped),
        item(id: 'b', pattern: Pattern.checkered),
      ], summerSunny);
      expect(violation, isNotNull);
      expect(violation!.ruleId, 'pattern');
      expect(violation.severity, RuleSeverity.warning);
    });
  });

  group('ColorRule', () {
    test('ignores neutral colors and case differences', () {
      final violation = const ColorRule().evaluate([
        item(
          id: 'a',
          colors: const ['#000000', '#FFFFFF', '#808080', '#FF0000'],
        ),
        item(id: 'b', colors: const ['#c0c0c0', '#00ff00']),
      ], summerSunny);
      expect(violation, isNull);
    });

    test('passes with two distinct accent colors', () {
      final violation = const ColorRule().evaluate([
        item(id: 'a', colors: const ['#FF0000']),
        item(id: 'b', colors: const ['#00FF00']),
      ], summerSunny);
      expect(violation, isNull);
    });

    test('fails with more than two distinct accent colors', () {
      final violation = const ColorRule().evaluate([
        item(id: 'a', colors: const ['#FF0000', '#00FF00']),
        item(id: 'b', colors: const ['#0000FF']),
      ], summerSunny);
      expect(violation, isNotNull);
      expect(violation!.ruleId, 'color');
      expect(violation.severity, RuleSeverity.warning);
    });
  });

  group('SeasonRule', () {
    test('passes when every item suits the season', () {
      expect(
        const SeasonRule().evaluate([
          item(seasons: const {Season.summer}),
        ], summerSunny),
        isNull,
      );
    });

    test('fails when an item does not suit the season', () {
      final violation = const SeasonRule().evaluate([
        item(id: 'a', seasons: const {Season.winter}),
        item(id: 'b', seasons: const {Season.summer}),
      ], summerSunny);
      expect(violation, isNotNull);
      expect(violation!.ruleId, 'season');
      expect(violation.severity, RuleSeverity.warning);
    });
  });

  group('WeatherRule', () {
    test('rain requires outerwear', () {
      const rain = OutfitContext(season: Season.autumn, weather: Weather.rain);
      final violation = const WeatherRule().evaluate([item()], rain);
      expect(violation, isNotNull);
      expect(violation!.ruleId, 'weather');
      expect(violation.severity, RuleSeverity.warning);
      expect(
        const WeatherRule().evaluate([
          item(),
          item(id: 'coat', category: ItemCategory.outerwear),
        ], rain),
        isNull,
      );
    });

    test('snow and cold require outerwear', () {
      for (final weather in [Weather.snow, Weather.cold]) {
        final context = OutfitContext(
          season: Season.winter,
          weather: weather,
        );
        expect(
          const WeatherRule().evaluate([item()], context),
          isNotNull,
          reason: '${weather.name} without outerwear should fail',
        );
        expect(
          const WeatherRule().evaluate([
            item(id: 'coat', category: ItemCategory.outerwear),
          ], context),
          isNull,
          reason: '${weather.name} with outerwear should pass',
        );
      }
    });

    test('hot forbids outerwear', () {
      const hot = OutfitContext(season: Season.summer, weather: Weather.hot);
      final violation = const WeatherRule().evaluate([
        item(category: ItemCategory.outerwear),
      ], hot);
      expect(violation, isNotNull);
      expect(violation!.ruleId, 'weather');
      expect(violation.severity, RuleSeverity.warning);
      expect(const WeatherRule().evaluate([item()], hot), isNull);
    });

    test('sunny and cloudy are fine with or without outerwear', () {
      for (final weather in [Weather.sunny, Weather.cloudy]) {
        final context = OutfitContext(
          season: Season.summer,
          weather: weather,
        );
        expect(const WeatherRule().evaluate([item()], context), isNull);
        expect(
          const WeatherRule().evaluate([
            item(category: ItemCategory.outerwear),
          ], context),
          isNull,
        );
      }
    });
  });

  group('StyleEngine', () {
    test('returns a passing evaluation for a valid outfit', () {
      final result = StyleEngine().evaluate(validOutfit(), summerSunny);
      expect(result.passes, isTrue);
      expect(result.score, 100);
      expect(result.violations, isEmpty);
      expect(result.messages, isEmpty);
    });

    test('applies all six default rules in order', () {
      final items = [
        item(
          id: 'top',
          category: ItemCategory.top,
          colors: const ['#FF0000', '#00FF00'],
          seasons: const {Season.winter},
          formality: Formality.sport,
          pattern: Pattern.striped,
        ),
        item(
          id: 'bottom',
          category: ItemCategory.bottom,
          colors: const ['#0000FF'],
          formality: Formality.formal,
          pattern: Pattern.checkered,
        ),
      ];
      const context = OutfitContext(
        season: Season.summer,
        weather: Weather.rain,
      );
      final result = StyleEngine().evaluate(items, context);
      expect(
        result.violations.map((violation) => violation.ruleId).toList(),
        ['completeness', 'formality', 'pattern', 'color', 'season', 'weather'],
      );
      expect(
        result.violations
            .where((violation) => violation.severity == RuleSeverity.error)
            .length,
        2,
      );
      expect(result.passes, isFalse);
      expect(result.score, 40);
      expect(result.messages, hasLength(6));
    });

    test('empty items produce a completeness error', () {
      final result = StyleEngine().evaluate(
        const <WardrobeItem>[],
        summerSunny,
      );
      expect(result.violations, hasLength(1));
      expect(result.violations.single.ruleId, 'completeness');
      expect(result.violations.single.severity, RuleSeverity.error);
      expect(result.passes, isFalse);
      expect(result.score, 80);
    });

    test('score subtracts for errors and warnings and is clamped', () {
      final warningsEngine = StyleEngine(
        rules: List.generate(
          21,
          (index) =>
              _AlwaysFailsRule('w$index', RuleSeverity.warning),
        ),
      );
      final warningsResult = warningsEngine.evaluate(
        const <WardrobeItem>[],
        summerSunny,
      );
      expect(warningsResult.score, 0);
      expect(warningsResult.passes, isTrue);

      final errorsEngine = StyleEngine(
        rules: List.generate(
          3,
          (index) => _AlwaysFailsRule('e$index', RuleSeverity.error),
        ),
      );
      final errorsResult = errorsEngine.evaluate(
        const <WardrobeItem>[],
        summerSunny,
      );
      expect(errorsResult.score, 40);
      expect(errorsResult.passes, isFalse);
    });

    test('exposes violations as an unmodifiable list', () {
      final result = StyleEngine().evaluate(
        const <WardrobeItem>[],
        summerSunny,
      );
      expect(
        () => result.violations.add(
          const RuleViolation(
            ruleId: 'x',
            severity: RuleSeverity.warning,
            message: 'x',
          ),
        ),
        throwsUnsupportedError,
      );
      expect(() => result.violations.clear(), throwsUnsupportedError);
    });

    test('supports custom rule injection', () {
      final passing = StyleEngine(
        rules: const [_AlwaysPassesRule('noop')],
      ).evaluate(validOutfit(), summerSunny);
      expect(passing.violations, isEmpty);
      expect(passing.score, 100);

      final failing = StyleEngine(
        rules: const [_AlwaysFailsRule('custom', RuleSeverity.warning)],
      ).evaluate(validOutfit(), summerSunny);
      expect(failing.violations.single.ruleId, 'custom');
      expect(failing.score, 95);
      expect(failing.passes, isTrue);
    });
  });
}
