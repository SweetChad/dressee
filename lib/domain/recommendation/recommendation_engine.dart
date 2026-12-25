import 'dart:math' as math;

import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/rules/rules.dart';
import 'package:dressee/domain/rules/style_engine.dart';
import 'package:dressee/domain/rules/style_rule.dart';
import 'package:dressee/l10n/l10n.dart';

import 'outfit_feedback.dart';
import 'recommendation.dart';

/// Builds ranked outfit recommendations from saved outfits and new combinations.
class RecommendationEngine {
  RecommendationEngine({
    StyleEngine? styleEngine,
    this.recencyWindowDays = 7,
    this.maxCandidates = 2000,
  }) : _styleEngine = styleEngine ?? StyleEngine() {
    if (maxCandidates < 1) {
      throw ArgumentError.value(
        maxCandidates,
        'maxCandidates',
        'must be at least 1',
      );
    }
  }

  final StyleEngine _styleEngine;

  /// Outfits shown more recently than this many days are soft-deprioritized.
  final int recencyWindowDays;

  /// Upper bound on generated combinations to keep large wardrobes fast.
  final int maxCandidates;

  /// Cap on how many items of a single category are tried, so culture-heavy
  /// wardrobes rotate through all of them instead of stalling on the first
  /// arrivals. SAS/Style it deterministically: the pick is fixed per input so
  /// results are stable across runs.
  static const int itemsPerCategory = 24;

  Future<List<Recommendation>> recommend({
    required List<WardrobeItem> wardrobe,
    required List<Outfit> savedOutfits,
    required OutfitContext context,
    DateTime? now,
    int limit = 5,
    List<OutfitFeedback> feedback = const <OutfitFeedback>[],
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
    final weights = _FeedbackWeights.from(
      feedback,
      itemsById,
      effectiveNow,
    );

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

      final key = combinationKeyFor(outfit.itemIds);
      if (!seenKeys.add(key)) {
        continue;
      }
      if (_isSeasonExcluded(items, context)) {
        continue;
      }

      candidates.add(
        _buildCandidate(
          itemIds: outfit.itemIds,
          items: items,
          outfitId: outfit.id,
          isNew: false,
          isRecent: _isRecent(outfit.lastShownAt, effectiveNow),
          context: context,
          weights: weights,
        ),
      );
    }

    for (final combination in _generatedCombinations(wardrobe, context)) {
      final itemIds = combination
          .map((item) => item.id)
          .toList(growable: false);
      final key = combinationKeyFor(itemIds);
      if (!seenKeys.add(key)) {
        continue;
      }
      if (_isSeasonExcluded(combination, context)) {
        continue;
      }

      candidates.add(
        _buildCandidate(
          itemIds: itemIds,
          items: combination,
          outfitId: null,
          isNew: true,
          isRecent: false,
          context: context,
          weights: weights,
        ),
      );
    }

    candidates.sort(_compareCandidates);

    return List<Recommendation>.unmodifiable(
      _selectDiverse(candidates, limit).map(
        (candidate) => candidate.recommendation,
      ),
    );
  }

  /// True when two or more items do not suit the context season.
  bool _isSeasonExcluded(List<WardrobeItem> items, OutfitContext context) {
    return const SeasonRule().offenders(items, context).length >= 2;
  }

  _Candidate _buildCandidate({
    required List<String> itemIds,
    required List<WardrobeItem> items,
    required String? outfitId,
    required bool isNew,
    required bool isRecent,
    required OutfitContext context,
    required _FeedbackWeights weights,
  }) {
    final baseEvaluation = _styleEngine.evaluate(items, context);
    final violations = <RuleViolation>[...baseEvaluation.violations];
    final occasionViolation = const OccasionRule().evaluate(items, context);
    if (occasionViolation != null) {
      violations.add(occasionViolation);
    }
    final evaluation = StyleEvaluation(violations);

    final key = combinationKeyFor(itemIds);
    final preferenceDelta = weights.deltaFor(key: key, items: items);
    final rankScore = evaluation.score + preferenceDelta;
    final styleScore = rankScore.clamp(0, 100).toInt();

    final reasons = <String>[...evaluation.messages];
    final contributions = <StyleContribution>[...evaluation.contributions];
    if (context.occasion != Occasion.everyday && occasionViolation == null) {
      final reason = appStrings.reasonOccasionFit(
        occasionLabel(context.occasion),
      );
      reasons.add(reason);
      contributions.add(StyleContribution(text: reason, delta: 0));
    }
    switch (weights.verdictFor(key)) {
      case OutfitVerdict.like:
        final reason = appStrings.reasonLikedOutfit;
        reasons.add(reason);
        contributions.add(
          StyleContribution(text: reason, delta: preferenceDelta),
        );
      case OutfitVerdict.dislike:
        final reason = appStrings.reasonDislikedOutfit;
        reasons.add(reason);
        contributions.add(
          StyleContribution(text: reason, delta: preferenceDelta),
        );
      case null:
        if (preferenceDelta != 0) {
          final reason = preferenceDelta > 0
              ? appStrings.reasonSimilarLiked
              : appStrings.reasonSimilarDisliked;
          reasons.add(reason);
          contributions.add(
            StyleContribution(text: reason, delta: preferenceDelta),
          );
        }
    }

    return _Candidate(
      recommendation: Recommendation(
        itemIds: itemIds,
        outfitId: outfitId,
        styleScore: styleScore,
        reasons: reasons,
        contributions: contributions,
        isNew: isNew,
      ),
      sortedItemIds: _sortedItemIds(itemIds),
      isRecent: isRecent,
      rankScore: rankScore,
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
    final optionals = <WardrobeItem>[];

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
          optionals.add(item);
        case ItemCategory.other:
          break;
      }
    }

    final seasonalTops = _seasonFirst(tops, context);
    final seasonalBottoms = _seasonFirst(bottoms, context);
    final seasonalDresses = _seasonFirst(dresses, context);
    final seasonalShoes = _seasonFirst(shoes, context);
    final seasonalOuterwear = _seasonFirst(outerwear, context);
    final seasonalOptionals = _seasonFirst(optionals, context);

    final bases = <List<WardrobeItem>>[];
    for (final dress in seasonalDresses) {
      for (final shoe in seasonalShoes) {
        bases.add([dress, shoe]);
      }
    }
    for (final top in seasonalTops) {
      for (final bottom in seasonalBottoms) {
        for (final shoe in seasonalShoes) {
          bases.add([top, bottom, shoe]);
        }
      }
    }

    final layers =
        _needsOuterwear(context.weather) && seasonalOuterwear.isNotEmpty
        ? seasonalOuterwear
        : const <WardrobeItem?>[null];
    var emitted = 0;
    for (final base in bases) {
      for (final layer in layers) {
        final complete = layer == null ? base : [...base, layer];
        if (!_isSeasonExcluded(complete, context)) {
          if (emitted >= maxCandidates) {
            return;
          }
          yield complete;
          emitted++;
        }
        for (final optional in seasonalOptionals) {
          final withOptional = [...complete, optional];
          if (_isSeasonExcluded(withOptional, context)) {
            continue;
          }
          if (emitted >= maxCandidates) {
            return;
          }
          yield withOptional;
          emitted++;
        }
      }
    }
  }

  /// Season-first, capped candidate list.
  ///
  /// Items suitable for the context season come first. Within each group the
  /// order is a stable scramble of the array id, so the sample covers the
  /// whole wardrobe (not just its head), while still being deterministic for
  /// the same input. At most [itemsPerCategory] items are kept so big
  /// wardrobes stay responsive.
  List<WardrobeItem> _seasonFirst(
    List<WardrobeItem> items,
    OutfitContext context,
  ) {
    final inSeason = <WardrobeItem>[];
    final outOfSeason = <WardrobeItem>[];
    for (final item in items) {
      if (item.seasons.contains(context.season)) {
        inSeason.add(item);
      } else {
        outOfSeason.add(item);
      }
    }
    return <WardrobeItem>[
      ..._cappedDraw(inSeason),
      ..._cappedDraw(outOfSeason),
    ];
  }

  /// Deterministic slice of up to [itemsPerCategory] entries that spreads
  /// uniformly over the list instead of taking its head, so the tail of a
  /// large wardrobe is still reachable.
  List<WardrobeItem> _cappedDraw(List<WardrobeItem> items) {
    if (items.length <= itemsPerCategory) {
      return items;
    }
    final step = items.length / itemsPerCategory;
    return <WardrobeItem>[
      for (var i = 0; i < itemsPerCategory; i++)
        items[(i * step).floor()],
    ];
  }

  bool _needsOuterwear(Weather weather) =>
      weather == Weather.rain ||
      weather == Weather.snow ||
      weather == Weather.cold;

  int _compareCandidates(_Candidate a, _Candidate b) {
    if (a.isRecent != b.isRecent) {
      return a.isRecent ? 1 : -1;
    }
    final byScore = b.rankScore.compareTo(a.rankScore);
    if (byScore != 0) {
      return byScore;
    }
    return _compareItemIds(a.sortedItemIds, b.sortedItemIds);
  }

  List<_Candidate> _selectDiverse(List<_Candidate> sorted, int limit) {
    final remaining = List<_Candidate>.of(sorted);
    final selected = <_Candidate>[];
    while (selected.length < limit && remaining.isNotEmpty) {
      var bestIndex = 0;
      var bestRank = _diversityRank(remaining[0], selected);
      for (var index = 1; index < remaining.length; index++) {
        final rank = _diversityRank(remaining[index], selected);
        if (rank > bestRank) {
          bestRank = rank;
          bestIndex = index;
        }
      }
      selected.add(remaining.removeAt(bestIndex));
    }
    return selected;
  }

  int _diversityRank(_Candidate candidate, List<_Candidate> selected) {
    final recencyPenalty = candidate.isRecent ? -1000000 : 0;
    var maxOverlap = 0;
    for (final other in selected) {
      final overlap = _overlapCount(
        candidate.sortedItemIds,
        other.sortedItemIds,
      );
      if (overlap > maxOverlap) {
        maxOverlap = overlap;
      }
    }
    return recencyPenalty + candidate.rankScore - 4 * maxOverlap;
  }

  int _overlapCount(List<String> a, List<String> b) {
    var shared = 0;
    var i = 0;
    var j = 0;
    while (i < a.length && j < b.length) {
      final compare = a[i].compareTo(b[j]);
      if (compare == 0) {
        shared++;
        i++;
        j++;
      } else if (compare < 0) {
        i++;
      } else {
        j++;
      }
    }
    return shared;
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
}

class _Candidate {
  _Candidate({
    required this.recommendation,
    required this.sortedItemIds,
    required this.isRecent,
    required this.rankScore,
  });

  final Recommendation recommendation;
  final List<String> sortedItemIds;
  final bool isRecent;
  final int rankScore;
}

class _FeedbackWeights {
  _FeedbackWeights(
    this._verdicts,
    this._verdictWeights,
    this._itemWeights,
    this._colorWeights,
  );

  static const int maxInfluence = 30;
  static const double _halfLifeDays = 90;

  factory _FeedbackWeights.from(
    List<OutfitFeedback> feedback,
    Map<String, WardrobeItem> itemsById,
    DateTime now,
  ) {
    final verdicts = <String, OutfitVerdict>{};
    final verdictWeights = <String, double>{};
    final itemWeights = <String, double>{};
    final colorWeights = <String, double>{};
    for (final entry in feedback) {
      verdicts[entry.combinationKey] = entry.verdict;
      final ageDays = now.difference(entry.updatedAt).inMinutes / (60 * 24);
      final decay = ageDays <= 0
          ? 1.0
          : math.pow(0.5, ageDays / _halfLifeDays).toDouble();
      final direction = entry.verdict == OutfitVerdict.like ? 1.0 : -1.0;
      final weighted = direction * decay;
      final baseVerdict = entry.verdict == OutfitVerdict.like ? 12.0 : -25.0;
      verdictWeights.update(
        entry.combinationKey,
        (value) => value + baseVerdict * decay,
        ifAbsent: () => baseVerdict * decay,
      );
      for (final id in entry.itemIds) {
        itemWeights.update(
          id,
          (value) => value + weighted,
          ifAbsent: () => weighted,
        );
        final item = itemsById[id];
        if (item == null) {
          continue;
        }
        for (final color in item.colors) {
          final normalized = color.toUpperCase();
          colorWeights.update(
            normalized,
            (value) => value + weighted,
            ifAbsent: () => weighted,
          );
        }
      }
    }
    return _FeedbackWeights(
      verdicts,
      verdictWeights,
      itemWeights,
      colorWeights,
    );
  }

  final Map<String, OutfitVerdict> _verdicts;
  final Map<String, double> _verdictWeights;
  final Map<String, double> _itemWeights;
  final Map<String, double> _colorWeights;

  OutfitVerdict? verdictFor(String key) => _verdicts[key];

  int deltaFor({required String key, required List<WardrobeItem> items}) {
    var delta = _verdictWeights[key] ?? 0;
    for (final item in items) {
      delta += 2 * (_itemWeights[item.id] ?? 0);
      for (final color in item.colors) {
        delta += _colorWeights[color.toUpperCase()] ?? 0;
      }
    }
    return delta
        .round()
        .clamp(-maxInfluence, maxInfluence);
  }
}
