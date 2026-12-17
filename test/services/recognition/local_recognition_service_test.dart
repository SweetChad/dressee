import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/local_recognition_service.dart';
import 'package:flutter_test/flutter_test.dart';

const ui.Color _blue = ui.Color(0xFF0000FF);
const ui.Color _red = ui.Color(0xFFFF0000);

Future<Uint8List> solidPng(ui.Color color, {int size = 10}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
    ui.Paint()..color = color,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
    picture.dispose();
  }
}

Future<Uint8List> twoColorPng() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 10, 10),
    ui.Paint()..color = _blue,
  );
  canvas.drawRect(
    const ui.Rect.fromLTWH(6, 0, 4, 10),
    ui.Paint()..color = _red,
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

  test('reads pixels from a real file and keeps the path category', () async {
    final directory = await Directory.systemTemp.createTemp('recognition-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File(
      '${directory.path}${Platform.pathSeparator}summer_dress.png',
    );
    await file.writeAsBytes(await solidPng(const ui.Color(0xFFC81E28)));

    final result = await LocalRecognitionService().recognizeItem(file.path);

    final item = result.primary!;
    expect(item.category, ItemCategory.dress);
    expect(item.suggestedName, 'Dress');
    expect(item.colors, <String>['#C81E28']);
    expect(item.confidence, 0.9);
    expect(result.confidence, 0.9);
  });

  test('accepts a data URL as the image source', () async {
    final bytes = await solidPng(const ui.Color(0xFF1E8E3E));
    final dataUrl = 'data:image/png;base64,${base64Encode(bytes)}';

    final result = await LocalRecognitionService().recognizeItem(dataUrl);

    expect(result.primary!.colors, <String>['#1E8E3E']);
  });

  test(
    'uses the dominant share to lower confidence for mixed colors',
    () async {
      final bytes = await twoColorPng();

      final result = await LocalRecognitionService(
        loadBytes: (_) async => bytes,
      ).recognizeItem('/photos/top.jpg');

      final item = result.primary!;
      expect(item.category, ItemCategory.top);
      expect(item.colors, <String>['#0000FF', '#FF0000']);
      expect(item.confidence, closeTo(0.74, 0.001));
      expect(item.confidence, lessThan(0.9));
    },
  );

  test('applies analyzed colors to every item in an outfit', () async {
    final bytes = await twoColorPng();

    final result = await LocalRecognitionService(loadBytes: (_) async => bytes)
        .recognizeOutfit('/photos/look.jpg');

    expect(result.items, hasLength(2));
    expect(result.items.map((item) => item.category).toList(), <ItemCategory>[
      ItemCategory.top,
      ItemCategory.bottom,
    ]);
    for (final item in result.items) {
      expect(item.colors, <String>['#0000FF', '#FF0000']);
      expect(item.confidence, inInclusiveRange(0, 1));
    }
    expect(result.confidence, inInclusiveRange(0, 1));
  });

  test('rejects a blank path before loading bytes', () async {
    final service = LocalRecognitionService(
      loadBytes: (_) async => throw StateError('should not be called'),
    );

    await expectLater(service.recognizeItem(''), throwsArgumentError);
    await expectLater(service.recognizeItem('   '), throwsArgumentError);
    await expectLater(service.recognizeOutfit(''), throwsArgumentError);
  });

  test(
    'propagates a missing or corrupted image so the UI falls back manually',
    () async {
      final service = LocalRecognitionService(
        loadBytes: (_) async => Uint8List.fromList(<int>[1, 2, 3, 4]),
      );

      await expectLater(
        service.recognizeItem('/photos/top.jpg'),
        throwsA(anything),
      );
    },
  );
}
