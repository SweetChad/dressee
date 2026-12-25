import '../models/models.dart';
import 'rules.dart';
import 'style_rule.dart';

/// One reason shown to the user together with its contribution to the score.
class StyleContribution {
  const StyleContribution({required this.text, required this.delta});

  final String text;

  /// Points added to the starting 100; rule violations are negative.
  final int delta;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StyleContribution && other.text == text && other.delta == delta;

  @override
  int get hashCode => Object.hash(text, delta);

  @override
  String toString() => 'StyleContribution(text: $text, delta: $delta)';
}

/// The aggregate outcome of running a set of [StyleRule]s over an outfit.
class StyleEvaluation {
  StyleEvaluation(List<RuleViolation> violations)
    : violations = List<RuleViolation>.unmodifiable(violations),
      contributions = List<StyleContribution>.unmodifiable(
        violations.map(
          (violation) => StyleContribution(
            text: violation.message,
            delta: -violation.penalty,
          ),
        ),
      );

  final List<RuleViolation> violations;

  /// Each violation as a reason with its negative score contribution.
  final List<StyleContribution> contributions;

  /// 100 minus the penalty of every violation (20 per error and 5 per warning
  /// by default), clamped to 0..100.
  int get score {
    var penalty = 0;
    for (final violation in violations) {
      penalty += violation.penalty;
    }
    final raw = 100 - penalty;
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
