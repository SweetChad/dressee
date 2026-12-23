import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';

import 'outfit_feedback.dart';
import 'recommendation.dart';
import 'recommendation_engine.dart';

/// Loads repository data and delegates outfit suggestions to an engine.
class RecommendationService {
  RecommendationService({
    required this.wardrobe,
    required this.outfits,
    RecommendationEngine? engine,
    this.preferences,
  }) : engine = engine ?? RecommendationEngine();

  final WardrobeRepository wardrobe;
  final OutfitRepository outfits;
  final RecommendationEngine engine;

  /// Optional local feedback repository; preferences enrich ranking.
  final PreferenceRepository? preferences;

  Future<List<Recommendation>> recommend(
    OutfitContext context, {
    DateTime? now,
    int limit = 5,
  }) async {
    final items = await wardrobe.getAll();
    final savedOutfits = await outfits.getAll();
    var feedback = const <OutfitFeedback>[];
    final preferenceRepository = preferences;
    if (preferenceRepository != null) {
      try {
        feedback = await preferenceRepository.getAll();
      } on Object catch (_) {
        feedback = const <OutfitFeedback>[];
      }
    }
    return engine.recommend(
      wardrobe: items,
      savedOutfits: savedOutfits,
      context: context,
      now: now,
      limit: limit,
      feedback: feedback,
    );
  }
}
