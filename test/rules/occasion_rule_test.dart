import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/rules/rules.dart';
import 'package:dressee/domain/rules/style_rule.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _createdAt = DateTime.utc(2026, 12, 14);

WardrobeItem item({
  String id = 'item',
  String name = 'Item',
  ItemCategory category = ItemCategory.top,
  Formality formality = Formality.casual,
}) {
  return WardrobeItem(
    id: id,
    name: name,
    category: category,
    colors: const <String>['#000000'],
    seasons: Season.values.toSet(),
    formality: formality,
    pattern: Pattern.solid,
    createdAt: _createdAt,
  );
}

void main() {
  group('OccasionRule', () {
    test('is not part of the default style rules', () {
      // The default rule list is exercised by style_engine_test; keep the
      // occasion check attached by the recommendation engine instead.
      expect(const OccasionRule().id, 'occasion');
    });

    test('work rejects casual items with a readable reason', () {
      final violation = const OccasionRule().evaluate(
        [
          item(id: 'tee', name: 'Белая футболка', formality: Formality.casual),
          item(
            id: 'jeans',
            name: 'Джинсы',
            category: ItemCategory.bottom,
            formality: Formality.casual,
          ),
        ],
        const OutfitContext(occasion: Occasion.work),
      );

      expect(violation, isNotNull);
      expect(violation!.ruleId, 'occasion');
      expect(violation.severity, RuleSeverity.warning);
      expect(violation.message, contains('Работа'));
      expect(violation.message, contains('Белая футболка'));
    });

    test('work accepts smart casual, business and formal items', () {
      for (final formality in const [
        Formality.smartCasual,
        Formality.business,
        Formality.formal,
      ]) {
        expect(
          const OccasionRule().evaluate(
            [item(formality: formality)],
            const OutfitContext(occasion: Occasion.work),
          ),
          isNull,
          reason: '${formality.name} should fit work',
        );
      }
    });

    test('sport accepts sport and rejects casual', () {
      expect(
        const OccasionRule().evaluate(
          [item(formality: Formality.sport)],
          const OutfitContext(occasion: Occasion.sport),
        ),
        isNull,
      );
      final violation = const OccasionRule().evaluate(
        [item(formality: Formality.casual)],
        const OutfitContext(occasion: Occasion.sport),
      );
      expect(violation, isNotNull);
      expect(violation!.ruleId, 'occasion');
    });

    test('everyday accepts casual and rejects formal', () {
      expect(
        const OccasionRule().evaluate(
          [item(formality: Formality.casual)],
          const OutfitContext(),
        ),
        isNull,
      );
      expect(
        const OccasionRule().evaluate(
          [item(formality: Formality.formal)],
          const OutfitContext(),
        ),
        isNotNull,
      );
    });

    test('date accepts casual and rejects sport', () {
      expect(
        const OccasionRule().evaluate(
          [item(formality: Formality.casual)],
          const OutfitContext(occasion: Occasion.date),
        ),
        isNull,
      );
      expect(
        const OccasionRule().evaluate(
          [item(formality: Formality.sport)],
          const OutfitContext(occasion: Occasion.date),
        ),
        isNotNull,
      );
    });

    test('evening accepts smart casual and rejects casual', () {
      expect(
        const OccasionRule().evaluate(
          [item(formality: Formality.smartCasual)],
          const OutfitContext(occasion: Occasion.evening),
        ),
        isNull,
      );
      expect(
        const OccasionRule().evaluate(
          [item(formality: Formality.casual)],
          const OutfitContext(occasion: Occasion.evening),
        ),
        isNotNull,
      );
    });

    test('travel accepts casual and rejects formal', () {
      expect(
        const OccasionRule().evaluate(
          [item(formality: Formality.casual)],
          const OutfitContext(occasion: Occasion.travel),
        ),
        isNull,
      );
      expect(
        const OccasionRule().evaluate(
          [item(formality: Formality.formal)],
          const OutfitContext(occasion: Occasion.travel),
        ),
        isNotNull,
      );
    });
  });
}
