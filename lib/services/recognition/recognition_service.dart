import 'recognition_result.dart';

/// Suggests categories, colors and tags for photos of garments and outfits.
///
/// Implementations may call cloud or on-device models; callers must always
/// keep a fully manual fallback in case recognition is unavailable.
abstract interface class RecognitionService {
  /// Recognizes a single garment in the image at [imagePath].
  Future<RecognitionResult> recognizeItem(String imagePath);

  /// Recognizes the garments that make up a complete outfit in [imagePath].
  Future<RecognitionResult> recognizeOutfit(String imagePath);
}
