import 'package:dressee/domain/models/json_utils.dart';

/// Whether the user liked or disliked an outfit combination.
enum OutfitVerdict { like, dislike }

/// A stable, order-insensitive key for a set of wardrobe item ids.
String combinationKeyFor(Iterable<String> itemIds) {
  final sorted = itemIds.toList()..sort();
  return sorted.join('\u0000');
}

/// A stored like/dislike for one outfit combination.
class OutfitFeedback {
  OutfitFeedback({
    required List<String> itemIds,
    required this.verdict,
    required this.updatedAt,
  }) : itemIds = List<String>.unmodifiable(_normalize(itemIds)) {
    if (itemIds.isEmpty) {
      throw ArgumentError('itemIds must contain at least one item id');
    }
  }

  factory OutfitFeedback.fromJson(Map<String, dynamic> json) {
    return OutfitFeedback(
      itemIds: requireStringList(json['itemIds'], 'itemIds'),
      verdict: enumFromName(OutfitVerdict.values, json['verdict'], 'verdict'),
      updatedAt: requireDateTime(json['updatedAt'], 'updatedAt'),
    );
  }

  /// Sorted wardrobe item ids making up the combination.
  final List<String> itemIds;

  final OutfitVerdict verdict;
  final DateTime updatedAt;

  String get combinationKey => combinationKeyFor(itemIds);

  Map<String, dynamic> toJson() => {
    'itemIds': itemIds,
    'verdict': verdict.name,
    'updatedAt': updatedAt.toIso8601String(),
  };

  static List<String> _normalize(List<String> itemIds) {
    final sorted = itemIds.toList()..sort();
    for (var index = 1; index < sorted.length; index++) {
      if (sorted[index] == sorted[index - 1]) {
        throw ArgumentError.value(
          itemIds,
          'itemIds',
          'must not contain duplicate item ids',
        );
      }
    }
    return sorted;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OutfitFeedback &&
          listEquals(other.itemIds, itemIds) &&
          other.verdict == verdict &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      Object.hash(listHash(itemIds), verdict, updatedAt);

  @override
  String toString() =>
      'OutfitFeedback(itemIds: $itemIds, verdict: ${verdict.name})';
}
