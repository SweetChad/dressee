import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/rules/rules.dart';
import 'package:dressee/domain/rules/style_engine.dart';
import 'package:dressee/domain/rules/style_rule.dart';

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
    final weights = _FeedbackWeights.from(feedback, itemsById);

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
    if (context.occasion != Occasion.everyday && occasionViolation == null) {
      reasons.add(
        'Подходит для повода «${occasionLabel(context.occasion)}».',
      );
    }
    switch (weights.verdictFor(key)) {
      case OutfitVerdict.like:
        reasons.add('Вы отметили этот образ как подходящий.');
      case OutfitVerdict.dislike:
        reasons.add('Вы отметили этот образ как неподходящий.');
      case null:
        break;
    }

    return _Candidate(
      recommendation: Recommendation(
        itemIds: itemIds,
        outfitId: outfitId,
        styleScore: styleScore,
        reasons: reasons,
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

    final layers = _needsOuterwear(context.weather) && outerwear.isNotEmpty
        ? outerwear
        : const <WardrobeItem?>[null];
    var emitted = 0;
    for (final base in bases) {
      for (final layer in layers) {
        final complete = layer == null ? base : [...base, layer];
        if (emitted >= maxCandidates) {
          return;
        }
        yield complete;
        emitted++;
        for (final optional in optionals) {
          if (emitted >= maxCandidates) {
            return;
          }
          yield [...complete, optional];
          emitted++;
        }
      }
    }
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
  _FeedbackWeights(this._verdicts, this._itemWeights, this._colorWeights);

  factory _FeedbackWeights.from(
    List<OutfitFeedback> feedback,
    Map<String, WardrobeItem> itemsById,
  ) {
    final verdicts = <String, OutfitVerdict>{};
    final itemWeights = <String, int>{};
    final colorWeights = <String, int>{};
    for (final entry in feedback) {
      verdicts[entry.combinationKey] = entry.verdict;
      final delta = entry.verdict == OutfitVerdict.like ? 1 : -1;
      for (final id in entry.itemIds) {
        itemWeights.update(id, (value) => value + delta, ifAbsent: () => delta);
        final item = itemsById[id];
        if (item == null) {
          continue;
        }
        for (final color in item.colors) {
          final normalized = color.toUpperCase();
          colorWeights.update(
            normalized,
            (value) => value + delta,
            ifAbsent: () => delta,
          );
        }
      }
    }
    return _FeedbackWeights(verdicts, itemWeights, colorWeights);
  }

  final Map<String, OutfitVerdict> _verdicts;
  final Map<String, int> _itemWeights;
  final Map<String, int> _colorWeights;

  OutfitVerdict? verdictFor(String key) => _verdicts[key];

  int deltaFor({required String key, required List<WardrobeItem> items}) {
    var delta = 0;
    switch (_verdicts[key]) {
      case OutfitVerdict.like:
        delta += 12;
      case OutfitVerdict.dislike:
        delta -= 25;
      case null:
        break;
    }
    for (final item in items) {
      delta += 2 * (_itemWeights[item.id] ?? 0);
      for (final color in item.colors) {
        delta += _colorWeights[color.toUpperCase()] ?? 0;
      }
    }
    return delta;
  }
}
