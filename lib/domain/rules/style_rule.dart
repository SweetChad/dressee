import '../models/models.dart';

/// How serious a rule violation is.
enum RuleSeverity { warning, error }

/// A single problem found by a [StyleRule].
class RuleViolation {
  const RuleViolation({
    required this.ruleId,
    required this.severity,
    required this.message,
  });

  final String ruleId;
  final RuleSeverity severity;
  final String message;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RuleViolation &&
          other.ruleId == ruleId &&
          other.severity == severity &&
          other.message == message;

  @override
  int get hashCode => Object.hash(ruleId, severity, message);

  @override
  String toString() =>
      'RuleViolation(ruleId: $ruleId, severity: ${severity.name}, '
      'message: $message)';
}

/// A pure style check that evaluates a set of [WardrobeItem]s for a context.
abstract interface class StyleRule {
  String get id;

  /// Returns a [RuleViolation] when the outfit breaks the rule, or `null` when
  /// it passes.
  RuleViolation? evaluate(List<WardrobeItem> items, OutfitContext context);
}
