import 'package:dressee/l10n/l10n.dart';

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

String _seasonGenitive(Season season) {
  switch (season) {
    case Season.winter:
      return appStrings.seasonWinterGenitive;
    case Season.spring:
      return appStrings.seasonSpringGenitive;
    case Season.summer:
      return appStrings.seasonSummerGenitive;
    case Season.autumn:
      return appStrings.seasonAutumnGenitive;
  }
}

String _weatherLabel(Weather weather) {
  switch (weather) {
    case Weather.sunny:
      return appStrings.weatherSunnyLower;
    case Weather.cloudy:
      return appStrings.weatherCloudyLower;
    case Weather.rain:
      return appStrings.weatherRainLower;
    case Weather.snow:
      return appStrings.weatherSnowLower;
    case Weather.hot:
      return appStrings.weatherHotLower;
    case Weather.cold:
      return appStrings.weatherColdLower;
  }
}

String _formalityLabel(Formality formality) {
  switch (formality) {
    case Formality.sport:
      return appStrings.formalitySportLower;
    case Formality.casual:
      return appStrings.formalityCasualLower;
    case Formality.smartCasual:
      return appStrings.formalitySmartCasualLower;
    case Formality.business:
      return appStrings.formalityBusinessLower;
    case Formality.formal:
      return appStrings.formalityFormalLower;
  }
}

String occasionLabel(Occasion occasion) {
  switch (occasion) {
    case Occasion.everyday:
      return appStrings.occasionEveryday;
    case Occasion.work:
      return appStrings.occasionWork;
    case Occasion.date:
      return appStrings.occasionDate;
    case Occasion.sport:
      return appStrings.occasionSport;
    case Occasion.evening:
      return appStrings.occasionEvening;
    case Occasion.travel:
      return appStrings.occasionTravel;
  }
}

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
      missing.add(appStrings.ruleMissingTopBottom);
    }
    if (!hasShoes) {
      missing.add(appStrings.ruleMissingShoes);
    }

    if (missing.isEmpty) {
      return null;
    }
    return RuleViolation(
      ruleId: id,
      severity: RuleSeverity.error,
      message: appStrings.ruleIncomplete(
        missing.join(appStrings.ruleMissingJoin),
      ),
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
      message: appStrings.ruleFormalityMix(
        _formalityLabel(Formality.values[lowest]),
        _formalityLabel(Formality.values[highest]),
      ),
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
      message: appStrings.rulePatternTooMany(patterned.length),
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
    final clusters = <_Rgb>[];
    for (final item in items) {
      for (final color in item.colors) {
        if (_isNeutralColor(color)) {
          continue;
        }
        final rgb = _parseRgb(color);
        if (rgb == null) {
          continue;
        }
        final isKnown = clusters.any(
          (center) =>
              center.distanceTo(rgb) <=
              _sameAccentDistance * _sameAccentDistance,
        );
        if (!isKnown) {
          clusters.add(rgb);
        }
      }
    }
    if (clusters.length <= 2) {
      return null;
    }
    return RuleViolation(
      ruleId: id,
      severity: RuleSeverity.warning,
      message: appStrings.ruleColorTooMany(clusters.length),
    );
  }
}

/// RGB distance below which two accent colors are treated as the same hue.
const double _sameAccentDistance = 60;

bool _isNeutralColor(String hex) {
  final normalized = hex.toUpperCase();
  if (_neutralColors.contains(normalized)) {
    return true;
  }
  final rgb = _parseRgb(normalized);
  if (rgb == null) {
    return true;
  }
  final maxChannel = [rgb.r, rgb.g, rgb.b]
      .reduce((a, b) => a > b ? a : b)
      .toDouble();
  final minChannel = [rgb.r, rgb.g, rgb.b]
      .reduce((a, b) => a < b ? a : b)
      .toDouble();
  final lightness = (maxChannel + minChannel) / 2 / 255;
  final delta = maxChannel - minChannel;
  final saturation = delta == 0
      ? 0.0
      : delta /
            (lightness <= 0.5
                ? maxChannel + minChannel
                : 510 - maxChannel - minChannel);
  return saturation < 0.15 || lightness < 0.12 || lightness > 0.90;
}

_Rgb? _parseRgb(String hex) {
  if (!RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(hex)) {
    return null;
  }
  final value = int.parse(hex.substring(1), radix: 16);
  return _Rgb(
    (value >> 16) & 0xFF,
    (value >> 8) & 0xFF,
    value & 0xFF,
  );
}

class _Rgb {
  const _Rgb(this.r, this.g, this.b);

  final int r;
  final int g;
  final int b;

  double distanceTo(_Rgb other) {
    final dr = (r - other.r).toDouble();
    final dg = (g - other.g).toDouble();
    final db = (b - other.b).toDouble();
    return dr * dr + dg * dg + db * db;
  }
}

/// Requires every item to be suitable for the context season.
class SeasonRule implements StyleRule {
  const SeasonRule();

  @override
  String get id => 'season';

  /// Names of the items that do not suit the context season, in input order.
  List<String> offenders(List<WardrobeItem> items, OutfitContext context) {
    return items
        .where((item) => !item.seasons.contains(context.season))
        .map((item) => item.name)
        .toList(growable: false);
  }

  @override
  RuleViolation? evaluate(List<WardrobeItem> items, OutfitContext context) {
    final names = offenders(items, context);
    if (names.isEmpty) {
      return null;
    }
    return RuleViolation(
      ruleId: id,
      severity: RuleSeverity.warning,
      message: names
          .map(
            (name) => appStrings.ruleSeasonMismatch(
              name,
              _seasonGenitive(context.season),
            ),
          )
          .join('\n'),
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
            message: appStrings.ruleWeatherNeedsOuterwear(
              _weatherLabel(context.weather),
            ),
          );
        }
      case Weather.hot:
        if (hasOuterwear) {
          return RuleViolation(
            ruleId: id,
            severity: RuleSeverity.warning,
            message: appStrings.ruleHotOuterwear,
          );
        }
      case Weather.sunny:
      case Weather.cloudy:
        break;
    }
    return null;
  }
}

/// Checks that item formality fits the chosen occasion.
///
/// It is not part of the default style rules; the recommendation engine adds
/// it explicitly so saved outfits can still be scored without an occasion.
class OccasionRule implements StyleRule {
  const OccasionRule();

  @override
  String get id => 'occasion';

  @override
  RuleViolation? evaluate(List<WardrobeItem> items, OutfitContext context) {
    final allowed = _allowedFormality[context.occasion]!;
    final offenders = items
        .where((item) => !allowed.contains(item.formality))
        .toList(growable: false);
    if (offenders.isEmpty) {
      return null;
    }
    final details = offenders
        .map(
          (item) => '${item.name} (${_formalityLabel(item.formality)})',
        )
        .join(', ');
    return RuleViolation(
      ruleId: id,
      severity: RuleSeverity.warning,
      message: appStrings.ruleOccasionMismatch(
        occasionLabel(context.occasion),
        details,
      ),
    );
  }

  static const Map<Occasion, Set<Formality>> _allowedFormality = {
    Occasion.everyday: {
      Formality.sport,
      Formality.casual,
      Formality.smartCasual,
    },
    Occasion.work: {
      Formality.smartCasual,
      Formality.business,
      Formality.formal,
    },
    Occasion.date: {
      Formality.casual,
      Formality.smartCasual,
      Formality.business,
      Formality.formal,
    },
    Occasion.sport: {Formality.sport},
    Occasion.evening: {
      Formality.smartCasual,
      Formality.business,
      Formality.formal,
    },
    Occasion.travel: {
      Formality.sport,
      Formality.casual,
      Formality.smartCasual,
    },
  };
}
