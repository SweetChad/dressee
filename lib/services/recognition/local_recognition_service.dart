import 'dart:typed_data';
import 'dart:ui' as ui;

import 'color_detection_flag.dart';
import 'dominant_color_extractor.dart';
import 'recognition_image_loader.dart';
import 'recognition_result.dart';
import 'recognition_service.dart';
import 'stub_recognition_service.dart';

/// Loads raw image bytes for recognition from a path or URL.
typedef RecognitionBytesLoader = Future<Uint8List> Function(String path);

/// On-device recognition that extracts dominant colors from actual pixels.
///
/// Images are decoded and analyzed locally through `dart:ui`; nothing is sent
/// to the network. Category, name and pattern still come from the lightweight
/// [fallback] heuristic until a real category model is wired in.
class LocalRecognitionService implements RecognitionService {
  LocalRecognitionService({
    RecognitionService? fallback,
    DominantColorExtractor? colorExtractor,
    RecognitionBytesLoader? loadBytes,
    bool? useLabColors,
  }) : _fallback = fallback ?? StubRecognitionService(),
       _colorExtractor =
           colorExtractor ??
           DominantColorExtractor(
             useLab: useLabColors ?? kLabColorDetectionEnabled,
           ),
       _loadBytes = loadBytes ?? loadRecognitionImageBytes;

  static const int _analysisWidth = 64;

  final RecognitionService _fallback;
  final DominantColorExtractor _colorExtractor;
  final RecognitionBytesLoader _loadBytes;

  @override
  Future<RecognitionResult> recognizeItem(String imagePath) async {
    _validatePath(imagePath);
    final base = await _fallback.recognizeItem(imagePath);
    final analysis = await _analyze(imagePath);
    return _withColors(base, analysis);
  }

  @override
  Future<RecognitionResult> recognizeOutfit(String imagePath) async {
    _validatePath(imagePath);
    final base = await _fallback.recognizeOutfit(imagePath);
    final analysis = await _analyze(imagePath);
    return _withColors(base, analysis);
  }

  void _validatePath(String imagePath) {
    if (imagePath.trim().isEmpty) {
      throw ArgumentError.value(imagePath, 'imagePath', 'must not be blank');
    }
  }

  Future<ColorAnalysis> _analyze(String imagePath) async {
    final bytes = await _loadBytes(imagePath);
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: _analysisWidth,
      allowUpscaling: false,
    );
    try {
      final frame = await codec.getNextFrame();
      final image = frame.image;
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (data == null) {
          throw const FormatException('Cannot read image pixels');
        }
        final rgba = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        return _colorExtractor.extract(
          rgba,
          width: image.width,
          height: image.height,
        );
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  RecognitionResult _withColors(
    RecognitionResult base,
    ColorAnalysis analysis,
  ) {
    final confidence = (0.5 + 0.4 * analysis.dominantShare)
        .clamp(0.0, 1.0)
        .toDouble();
    final items = <RecognizedItem>[
      for (final item in base.items)
        RecognizedItem(
          category: item.category,
          colors: analysis.colors,
          pattern: item.pattern,
          confidence: confidence,
          suggestedName: item.suggestedName,
        ),
    ];
    return RecognitionResult(items: items, confidence: confidence);
  }
}
