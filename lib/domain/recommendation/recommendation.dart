import 'package:dressee/domain/models/json_utils.dart';
import 'package:dressee/domain/rules/style_engine.dart';

/// A single outfit suggestion produced by the recommendation engine.
class Recommendation {
  Recommendation({
    required List<String> itemIds,
    this.outfitId,
    required this.styleScore,
    required List<String> reasons,
    List<StyleContribution> contributions = const <StyleContribution>[],
    required this.isNew,
  }) : itemIds = List<String>.unmodifiable(itemIds),
       reasons = List<String>.unmodifiable(reasons),
       contributions = List<StyleContribution>.unmodifiable(contributions);

  /// Wardrobe item ids in a stable order.
  final List<String> itemIds;

  /// The saved outfit id for existing outfits, or `null` for new combinations.
  final String? outfitId;

  /// Style score from `StyleEngine`, in the range 0..100.
  final int styleScore;

  /// Human-readable violation messages explaining the score.
  final List<String> reasons;

  /// Reasons paired with their signed contribution to the style score.
  final List<StyleContribution> contributions;

  /// Whether this recommendation is a freshly generated combination.
  final bool isNew;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Recommendation &&
          listEquals(other.itemIds, itemIds) &&
          other.outfitId == outfitId &&
          other.styleScore == styleScore &&
          listEquals(other.reasons, reasons) &&
          listEquals(other.contributions, contributions) &&
          other.isNew == isNew;

  @override
  int get hashCode => Object.hash(
    listHash(itemIds),
    outfitId,
    styleScore,
    listHash(reasons),
    listHash(contributions),
    isNew,
  );

  @override
  String toString() =>
      'Recommendation(itemIds: $itemIds, outfitId: $outfitId, '
      'styleScore: $styleScore, reasons: $reasons, '
      'contributions: $contributions, isNew: $isNew)';
}
