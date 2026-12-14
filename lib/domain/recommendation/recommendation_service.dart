import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';

import 'recommendation.dart';
import 'recommendation_engine.dart';

/// Loads repository data and delegates outfit suggestions to an engine.
class RecommendationService {
  RecommendationService({
    required this.wardrobe,
    required this.outfits,
    RecommendationEngine? engine,
  }) : engine = engine ?? RecommendationEngine();

  final WardrobeRepository wardrobe;
  final OutfitRepository outfits;
  final RecommendationEngine engine;

  Future<List<Recommendation>> recommend(
    OutfitContext context, {
    DateTime? now,
    int limit = 5,
  }) async {
    final items = await wardrobe.getAll();
    final savedOutfits = await outfits.getAll();
    return engine.recommend(
      wardrobe: items,
      savedOutfits: savedOutfits,
      context: context,
      now: now,
      limit: limit,
    );
  }
}
