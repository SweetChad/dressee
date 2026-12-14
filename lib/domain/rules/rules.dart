import '../models/models.dart';
import 'style_rule.dart';

/// Colors that never count as an accent when checking color harmony.
const Set<String> _neutralColors = {
  '#000000',
  '#FFFFFF',
  '#808080',
  '#C0C0C0',
  '#D3D3D3',
  '#F5F5DC',
  '#000080',
};

/// Requires (a top and a bottom) or a dress, plus shoes.
class CompletenessRule implements StyleRule {
  const CompletenessRule();

  @override
  String get id => 'completeness';

  @override
  RuleViolation? evaluate(List<WardrobeItem> items, OutfitContext context) {
    final hasTop = items.any((item) => item.category == ItemCategory.top);
    final hasBottom = items.any((item) => item.category == ItemCategory.bottom);
    final hasDress = items.any((item) => item.category == ItemCategory.dress);
    final hasShoes = items.any((item) => item.category == ItemCategory.shoes);

    final missing = <String>[];
    if (!hasDress && !(hasTop && hasBottom)) {
      missing.add('a top and bottom, or a dress');
    }
    if (!hasShoes) {
      missing.add('shoes');
    }

    if (missing.isEmpty) {
      return null;
    }
    return RuleViolation(
      ruleId: id,
      severity: RuleSeverity.error,
      message: 'Outfit is incomplete: missing ${missing.join(' and ')}.',
    );
  }
}

/// Requires every item to sit within one step of the same formality level.
class FormalityRule implements StyleRule {
  const FormalityRule();

  @override
  String get id => 'formality';

  @override
  RuleViolation? evaluate(List<WardrobeItem> items, OutfitContext context) {
    if (items.isEmpty) {
      return null;
    }
    var lowest = items.first.formality.index;
    var highest = lowest;
    for (final item in items) {
      final index = item.formality.index;
      if (index < lowest) {
        lowest = index;
      }
      if (index > highest) {
        highest = index;
      }
    }
    if (highest - lowest <= 1) {
      return null;
    }
    return RuleViolation(
      ruleId: id,
      severity: RuleSeverity.error,
      message:
          'Formality levels differ too much: items range from '
          '${Formality.values[lowest].name} to '
          '${Formality.values[highest].name}.',
    );
  }
}

/// Allows at most one item that is not a solid color.
class PatternRule implements StyleRule {
  const PatternRule();

  @override
  String get id => 'pattern';

  @override
  RuleViolation? evaluate(List<WardrobeItem> items, OutfitContext context) {
    final patterned = items
        .where((item) => item.pattern != Pattern.solid)
        .toList(growable: false);
    if (patterned.length <= 1) {
      return null;
    }
    return RuleViolation(
      ruleId: id,
      severity: RuleSeverity.warning,
      message:
          'Too many patterns (${patterned.length}). Keep at most one '
          'patterned item.',
    );
  }
}

/// Allows at most two distinct non-neutral colors across the outfit.
class ColorRule implements StyleRule {
  const ColorRule();

  @override
  String get id => 'color';

  @override
  RuleViolation? evaluate(List<WardrobeItem> items, OutfitContext context) {
    final accents = <String>{};
    for (final item in items) {
      for (final color in item.colors) {
        final normalized = color.toUpperCase();
        if (!_neutralColors.contains(normalized)) {
          accents.add(normalized);
        }
      }
    }
    if (accents.length <= 2) {
      return null;
    }
    return RuleViolation(
      ruleId: id,
      severity: RuleSeverity.warning,
      message:
          'Too many accent colors (${accents.length}). Use at most two '
          'non-neutral colors.',
    );
  }
}

/// Requires every item to be suitable for the context season.
class SeasonRule implements StyleRule {
  const SeasonRule();

  @override
  String get id => 'season';

  @override
  RuleViolation? evaluate(List<WardrobeItem> items, OutfitContext context) {
    final offenders = items
        .where((item) => !item.seasons.contains(context.season))
        .map((item) => item.name)
        .toList(growable: false);
    if (offenders.isEmpty) {
      return null;
    }
    return RuleViolation(
      ruleId: id,
      severity: RuleSeverity.warning,
      message:
          'Some items are not suited for ${context.season.name}: '
          '${offenders.join(', ')}.',
    );
  }
}

/// Checks outerwear against the context weather.
class WeatherRule implements StyleRule {
  const WeatherRule();

  @override
  String get id => 'weather';

  @override
  RuleViolation? evaluate(List<WardrobeItem> items, OutfitContext context) {
    final hasOuterwear = items.any(
      (item) => item.category == ItemCategory.outerwear,
    );

    switch (context.weather) {
      case Weather.rain:
      case Weather.snow:
      case Weather.cold:
        if (!hasOuterwear) {
          return RuleViolation(
            ruleId: id,
            severity: RuleSeverity.warning,
            message:
                '${context.weather.name} weather requires an outerwear item.',
          );
        }
      case Weather.hot:
        if (hasOuterwear) {
          return RuleViolation(
            ruleId: id,
            severity: RuleSeverity.warning,
            message: 'Too warm for outerwear on a hot day.',
          );
        }
      case Weather.sunny:
      case Weather.cloudy:
        break;
    }
    return null;
  }
}
