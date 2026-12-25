import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/dominant_color_extractor.dart';
import 'package:dressee/services/recognition/local_recognition_service.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> redShadesPng() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 6, 10),
    ui.Paint()..color = const ui.Color(0xFFFF0000),
  );
  canvas.drawRect(
    const ui.Rect.fromLTWH(6, 0, 4, 10),
    ui.Paint()..color = const ui.Color(0xFFFF3030),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(10, 10);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
    picture.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Lab mode merges perceptually close shades into one color', () async {
    final bytes = await redShadesPng();

    final rgbResult = await LocalRecognitionService(
      loadBytes: (_) async => bytes,
    ).recognizeItem('/photos/top.jpg');
    expect(rgbResult.primary!.colors, hasLength(2));

    final labResult = await LocalRecognitionService(
      loadBytes: (_) async => bytes,
      useLabColors: true,
    ).recognizeItem('/photos/top.jpg');
    expect(labResult.primary!.colors, <String>['#FF1313']);
    expect(labResult.primary!.category, ItemCategory.top);
    expect(labResult.primary!.confidence, closeTo(0.9, 0.001));
  });

  test('Lab mode works on a data URL and leaves outfit flow intact', () async {
    final bytes = await redShadesPng();
    final dataUrl = 'data:image/png;base64,${base64Encode(bytes)}';
    final service = LocalRecognitionService(
      loadBytes: (_) async => bytes,
      useLabColors: true,
    );

    final itemResult = await service.recognizeItem(dataUrl);
    expect(itemResult.primary!.colors, <String>['#FF1313']);

    final outfitResult = await service.recognizeOutfit('/photos/look.jpg');
    expect(outfitResult.items, hasLength(2));
    for (final item in outfitResult.items) {
      expect(item.colors, <String>['#FF1313']);
    }
  });

  test('an explicit extractor is not overridden by the Lab flag', () async {
    final bytes = await redShadesPng();
    const extractor = DominantColorExtractorForTest();

    final result = await LocalRecognitionService(
      loadBytes: (_) async => bytes,
      colorExtractor: extractor,
      useLabColors: true,
    ).recognizeItem('/photos/top.jpg');

    expect(result.primary!.colors, <String>['#123456']);
  });
}

class DominantColorExtractorForTest extends DominantColorExtractor {
  const DominantColorExtractorForTest();

  @override
  ColorAnalysis extract(
    Uint8List rgba, {
    required int width,
    required int height,
  }) {
    return ColorAnalysis(
      colors: const <String>['#123456'],
      dominantShare: 1,
    );
  }
}
