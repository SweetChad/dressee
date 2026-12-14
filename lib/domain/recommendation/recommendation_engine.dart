import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/rules/style_engine.dart';

import 'recommendation.dart';

/// Builds ranked outfit recommendations from saved outfits and new combinations.
class RecommendationEngine {
  RecommendationEngine({
    StyleEngine? styleEngine,
    this.recencyWindowDays = 7,
  }) : _styleEngine = styleEngine ?? StyleEngine();

  final StyleEngine _styleEngine;

  /// Outfits shown more recently than this many days are soft-deprioritized.
  final int recencyWindowDays;

  Future<List<Recommendation>> recommend({
    required List<WardrobeItem> wardrobe,
    required List<Outfit> savedOutfits,
    required OutfitContext context,
    DateTime? now,
    int limit = 5,
  }) async {
    if (limit < 1 || limit > 5) {
      throw ArgumentError.value(
        limit,
        'limit',
        'must be between 1 and 5 inclusive',
      );
    }

    final effectiveNow = now ?? DateTime.now();
    final itemsById = <String, WardrobeItem>{
      for (final item in wardrobe) item.id: item,
    };

    final candidates = <_Candidate>[];
    final seenKeys = <String>{};

    for (final outfit in savedOutfits) {
      final items = <WardrobeItem>[];
      var hasAllItems = true;
      for (final itemId in outfit.itemIds) {
        final item = itemsById[itemId];
        if (item == null) {
          hasAllItems = false;
          break;
        }
        items.add(item);
      }
      if (!hasAllItems) {
        continue;
      }

      final key = _dedupKey(outfit.itemIds);
      if (!seenKeys.add(key)) {
        continue;
      }

      final evaluation = _styleEngine.evaluate(items, context);
      candidates.add(
        _Candidate(
          recommendation: Recommendation(
            itemIds: outfit.itemIds,
            outfitId: outfit.id,
            styleScore: evaluation.score,
            reasons: evaluation.messages,
            isNew: false,
          ),
          sortedItemIds: _sortedItemIds(outfit.itemIds),
          isRecent: _isRecent(outfit.lastShownAt, effectiveNow),
        ),
      );
    }

    for (final combination in _generatedCombinations(wardrobe, context)) {
      final itemIds = combination
          .map((item) => item.id)
          .toList(growable: false);
      final key = _dedupKey(itemIds);
      if (!seenKeys.add(key)) {
        continue;
      }

      final evaluation = _styleEngine.evaluate(combination, context);
      candidates.add(
        _Candidate(
          recommendation: Recommendation(
            itemIds: itemIds,
            styleScore: evaluation.score,
            reasons: evaluation.messages,
            isNew: true,
          ),
          sortedItemIds: _sortedItemIds(itemIds),
          isRecent: false,
        ),
      );
    }

    candidates.sort(_compareCandidates);

    return List<Recommendation>.unmodifiable(
      candidates.take(limit).map((candidate) => candidate.recommendation),
    );
  }

  bool _isRecent(DateTime? lastShownAt, DateTime now) {
    if (lastShownAt == null) {
      return false;
    }
    return now.difference(lastShownAt) <
        Duration(days: recencyWindowDays);
  }

  Iterable<List<WardrobeItem>> _generatedCombinations(
    List<WardrobeItem> wardrobe,
    OutfitContext context,
  ) sync* {
    final tops = <WardrobeItem>[];
    final bottoms = <WardrobeItem>[];
    final dresses = <WardrobeItem>[];
    final shoes = <WardrobeItem>[];
    final outerwear = <WardrobeItem>[];

    for (final item in wardrobe) {
      switch (item.category) {
        case ItemCategory.top:
          tops.add(item);
        case ItemCategory.bottom:
          bottoms.add(item);
        case ItemCategory.dress:
          dresses.add(item);
        case ItemCategory.shoes:
          shoes.add(item);
        case ItemCategory.outerwear:
          outerwear.add(item);
        case ItemCategory.accessory:
        case ItemCategory.bag:
        case ItemCategory.headwear:
        case ItemCategory.other:
          break;
      }
    }

    final bases = <List<WardrobeItem>>[];
    for (final dress in dresses) {
      for (final shoe in shoes) {
        bases.add([dress, shoe]);
      }
    }
    for (final top in tops) {
      for (final bottom in bottoms) {
        for (final shoe in shoes) {
          bases.add([top, bottom, shoe]);
        }
      }
    }

    if (_needsOuterwear(context.weather) && outerwear.isNotEmpty) {
      for (final base in bases) {
        for (final layering in outerwear) {
          yield [...base, layering];
        }
      }
      return;
    }

    yield* bases;
  }

  bool _needsOuterwear(Weather weather) =>
      weather == Weather.rain ||
      weather == Weather.snow ||
      weather == Weather.cold;

  int _compareCandidates(_Candidate a, _Candidate b) {
    if (a.isRecent != b.isRecent) {
      return a.isRecent ? 1 : -1;
    }
    final byScore = b.recommendation.styleScore.compareTo(
      a.recommendation.styleScore,
    );
    if (byScore != 0) {
      return byScore;
    }
    return _compareItemIds(a.sortedItemIds, b.sortedItemIds);
  }

  int _compareItemIds(List<String> a, List<String> b) {
    final shared = a.length < b.length ? a.length : b.length;
    for (var index = 0; index < shared; index++) {
      final byId = a[index].compareTo(b[index]);
      if (byId != 0) {
        return byId;
      }
    }
    return a.length.compareTo(b.length);
  }

  List<String> _sortedItemIds(List<String> itemIds) => itemIds.toList()..sort();

  String _dedupKey(List<String> itemIds) =>
      _sortedItemIds(itemIds).join('\u0000');
}

class _Candidate {
  _Candidate({
    required this.recommendation,
    required this.sortedItemIds,
    required this.isRecent,
  });

  final Recommendation recommendation;
  final List<String> sortedItemIds;
  final bool isRecent;
}
