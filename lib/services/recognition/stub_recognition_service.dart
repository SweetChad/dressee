import 'package:dressee/domain/models/models.dart';

import 'recognition_result.dart';
import 'recognition_service.dart';

/// A deterministic [RecognitionService] used until a real model is wired in.
///
/// Results depend only on the image path, so tests and demos stay stable.
/// [overrides] lets callers pin exact results for specific paths.
class StubRecognitionService implements RecognitionService {
  StubRecognitionService({
    Map<String, RecognitionResult>? overrides,
    this.delay = Duration.zero,
  }) : _overrides = Map<String, RecognitionResult>.unmodifiable(
         overrides ?? const <String, RecognitionResult>{},
       );

  final Map<String, RecognitionResult> _overrides;
  final Duration delay;

  static const List<String> _defaultColors = ['#1C1B1A'];
  static const double _itemConfidence = 0.8;
  static const double _outfitConfidence = 0.7;

  @override
  Future<RecognitionResult> recognizeItem(String imagePath) async {
    _validatePath(imagePath);
    await _wait();

    final override = _overrides[imagePath];
    if (override != null) {
      return override;
    }

    final category = _categoryForPath(imagePath);
    return RecognitionResult(
      items: [
        RecognizedItem(
          category: category,
          colors: _defaultColors,
          pattern: Pattern.solid,
          confidence: _itemConfidence,
          suggestedName: _suggestedName(category),
        ),
      ],
      confidence: _itemConfidence,
    );
  }

  @override
  Future<RecognitionResult> recognizeOutfit(String imagePath) async {
    _validatePath(imagePath);
    await _wait();

    final override = _overrides[imagePath];
    if (override != null) {
      return override;
    }

    if (_looksLikeOutfit(imagePath)) {
      return RecognitionResult(
        items: [
          RecognizedItem(
            category: ItemCategory.top,
            colors: _defaultColors,
            pattern: Pattern.solid,
            confidence: _outfitConfidence,
            suggestedName: _suggestedName(ItemCategory.top),
          ),
          RecognizedItem(
            category: ItemCategory.bottom,
            colors: _defaultColors,
            pattern: Pattern.solid,
            confidence: _outfitConfidence,
            suggestedName: _suggestedName(ItemCategory.bottom),
          ),
        ],
        confidence: _outfitConfidence,
      );
    }

    final category = _categoryForPath(imagePath);
    return RecognitionResult(
      items: [
        RecognizedItem(
          category: category,
          colors: _defaultColors,
          pattern: Pattern.solid,
          confidence: _outfitConfidence,
          suggestedName: _suggestedName(category),
        ),
      ],
      confidence: _outfitConfidence,
    );
  }

  static bool _looksLikeOutfit(String imagePath) {
    final path = imagePath.toLowerCase();
    return path.contains('look') ||
        path.contains('outfit') ||
        path.contains('образ') ||
        path.contains('комплект');
  }

  void _validatePath(String imagePath) {
    if (imagePath.trim().isEmpty) {
      throw ArgumentError.value(imagePath, 'imagePath', 'must not be blank');
    }
  }

  Future<void> _wait() async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
  }

  ItemCategory _categoryForPath(String imagePath) {
    final path = imagePath.toLowerCase();
    if (path.contains('dress')) {
      return ItemCategory.dress;
    }
    if (path.contains('shoe') || path.contains('boot')) {
      return ItemCategory.shoes;
    }
    if (path.contains('coat') || path.contains('jacket')) {
      return ItemCategory.outerwear;
    }
    if (path.contains('jean') ||
        path.contains('trouser') ||
        path.contains('pant')) {
      return ItemCategory.bottom;
    }
    return ItemCategory.top;
  }

  String _suggestedName(ItemCategory category) {
    final name = category.name;
    return name.isEmpty ? name : name[0].toUpperCase() + name.substring(1);
  }
}
