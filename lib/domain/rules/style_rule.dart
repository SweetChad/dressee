import '../models/models.dart';

/// How serious a rule violation is.
enum RuleSeverity { warning, error }

/// A single problem found by a [StyleRule].
///
/// A violation is a soft penalty rather than a hard pass/fail verdict: its
/// [penalty] is subtracted from the style score and shown as a contribution.
class RuleViolation {
  const RuleViolation({
    required this.ruleId,
    required this.severity,
    required this.message,
    int? penalty,
  }) : penalty = penalty ?? (severity == RuleSeverity.error ? 20 : 5);

  final String ruleId;
  final RuleSeverity severity;
  final String message;

  /// Points subtracted from 100; defaults to 20 for errors and 5 for warnings.
  final int penalty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RuleViolation &&
          other.ruleId == ruleId &&
          other.severity == severity &&
          other.message == message &&
          other.penalty == penalty;

  @override
  int get hashCode => Object.hash(ruleId, severity, message, penalty);

  @override
  String toString() =>
      'RuleViolation(ruleId: $ruleId, severity: ${severity.name}, '
      'penalty: $penalty, message: $message)';
}

/// A pure style check that evaluates a set of [WardrobeItem]s for a context.
abstract interface class StyleRule {
  String get id;

  /// Returns a [RuleViolation] when the outfit breaks the rule, or `null` when
  /// it passes.
  RuleViolation? evaluate(List<WardrobeItem> items, OutfitContext context);
}
