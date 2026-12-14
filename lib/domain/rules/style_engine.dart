import '../models/models.dart';
import 'rules.dart';
import 'style_rule.dart';

/// The aggregate outcome of running a set of [StyleRule]s over an outfit.
class StyleEvaluation {
  StyleEvaluation(List<RuleViolation> violations)
    : violations = List<RuleViolation>.unmodifiable(violations);

  final List<RuleViolation> violations;

  /// 100 minus 20 per error and 5 per warning, clamped to 0..100.
  int get score {
    var errors = 0;
    var warnings = 0;
    for (final violation in violations) {
      if (violation.severity == RuleSeverity.error) {
        errors++;
      } else {
        warnings++;
      }
    }
    final raw = 100 - 20 * errors - 5 * warnings;
    return raw.clamp(0, 100).toInt();
  }

  /// An outfit passes when it has no error-level violations.
  bool get passes =>
      !violations.any((violation) => violation.severity == RuleSeverity.error);

  /// Human-readable reasons for each violation, in rule order.
  List<String> get messages =>
      List<String>.unmodifiable(violations.map((violation) => violation.message));

  @override
  String toString() =>
      'StyleEvaluation(score: $score, passes: $passes, '
      'violations: ${violations.length})';
}

/// Runs a list of [StyleRule]s over wardrobe items and aggregates the result.
class StyleEngine {
  StyleEngine({List<StyleRule>? rules})
    : rules = List<StyleRule>.unmodifiable(rules ?? defaultStyleRules);

  /// All rules run by default, in evaluation order.
  static const List<StyleRule> defaultStyleRules = [
    CompletenessRule(),
    FormalityRule(),
    PatternRule(),
    ColorRule(),
    SeasonRule(),
    WeatherRule(),
  ];

  final List<StyleRule> rules;

  StyleEvaluation evaluate(List<WardrobeItem> items, OutfitContext context) {
    final violations = <RuleViolation>[];
    for (final rule in rules) {
      final violation = rule.evaluate(items, context);
      if (violation != null) {
        violations.add(violation);
      }
    }
    return StyleEvaluation(violations);
  }
}
