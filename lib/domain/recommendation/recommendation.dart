import 'package:dressee/domain/models/json_utils.dart';

/// A single outfit suggestion produced by the recommendation engine.
class Recommendation {
  Recommendation({
    required List<String> itemIds,
    this.outfitId,
    required this.styleScore,
    required List<String> reasons,
    required this.isNew,
  }) : itemIds = List<String>.unmodifiable(itemIds),
       reasons = List<String>.unmodifiable(reasons);

  /// Wardrobe item ids in a stable order.
  final List<String> itemIds;

  /// The saved outfit id for existing outfits, or `null` for new combinations.
  final String? outfitId;

  /// Style score from `StyleEngine`, in the range 0..100.
  final int styleScore;

  /// Human-readable violation messages explaining the score.
  final List<String> reasons;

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
          other.isNew == isNew;

  @override
  int get hashCode => Object.hash(
    listHash(itemIds),
    outfitId,
    styleScore,
    listHash(reasons),
    isNew,
  );

  @override
  String toString() =>
      'Recommendation(itemIds: $itemIds, outfitId: $outfitId, '
      'styleScore: $styleScore, reasons: $reasons, isNew: $isNew)';
}
