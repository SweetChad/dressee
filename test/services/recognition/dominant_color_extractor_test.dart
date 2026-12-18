import 'dart:typed_data';

import 'package:dressee/services/recognition/dominant_color_extractor.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List pixels(List<List<int>> rgba) {
  final bytes = BytesBuilder(copy: false);
  for (final pixel in rgba) {
    bytes.add(pixel);
  }
  return bytes.toBytes();
}

List<int> color(int r, int g, int b, [int a = 255]) => <int>[r, g, b, a];

void main() {
  const extractor = DominantColorExtractor();

  test('extracts a single uniform color', () {
    final result = extractor.extract(
      pixels(List<List<int>>.filled(4, color(255, 0, 0))),
      width: 2,
      height: 2,
    );

    expect(result.colors, <String>['#FF0000']);
    expect(result.dominantShare, 1.0);
  });

  test('orders colors by share and reports the dominant share', () {
    final rgba = <List<int>>[
      ...List<List<int>>.filled(6, color(0, 0, 255)),
      ...List<List<int>>.filled(3, color(255, 0, 0)),
      ...List<List<int>>.filled(1, color(255, 255, 255)),
    ];

    final result = extractor.extract(pixels(rgba), width: 10, height: 1);

    expect(result.colors, <String>['#0000FF', '#FF0000', '#FFFFFF']);
    expect(result.dominantShare, 0.6);
  });

  test('ignores transparent pixels', () {
    final rgba = <List<int>>[
      ...List<List<int>>.filled(3, color(10, 20, 30, 0)),
      color(0, 255, 0),
    ];

    final result = extractor.extract(pixels(rgba), width: 4, height: 1);

    expect(result.colors, <String>['#00FF00']);
    expect(result.dominantShare, 1.0);
  });

  test('merges close shades into one averaged color', () {
    final rgba = <List<int>>[
      ...List<List<int>>.filled(4, color(200, 30, 40)),
      ...List<List<int>>.filled(4, color(204, 32, 40)),
    ];

    final result = extractor.extract(pixels(rgba), width: 8, height: 1);

    expect(result.colors, <String>['#CA1F28']);
    expect(result.dominantShare, 1.0);
  });

  test('drops colors below five percent', () {
    final rgba = <List<int>>[
      ...List<List<int>>.filled(97, color(0, 0, 0)),
      ...List<List<int>>.filled(3, color(255, 0, 0)),
    ];

    final result = extractor.extract(pixels(rgba), width: 100, height: 1);

    expect(result.colors, <String>['#000000']);
    expect(result.dominantShare, 0.97);
  });

  test('keeps at most three colors', () {
    final rgba = <List<int>>[
      ...List<List<int>>.filled(40, color(0, 0, 0)),
      ...List<List<int>>.filled(30, color(255, 0, 0)),
      ...List<List<int>>.filled(20, color(0, 255, 0)),
      ...List<List<int>>.filled(10, color(0, 0, 255)),
    ];

    final result = extractor.extract(pixels(rgba), width: 100, height: 1);

    expect(result.colors, <String>['#000000', '#FF0000', '#00FF00']);
    expect(result.dominantShare, 0.4);
  });

  test('rejects invalid dimensions and buffers', () {
    expect(
      () => extractor.extract(Uint8List(0), width: 0, height: 1),
      throwsArgumentError,
    );
    expect(
      () => extractor.extract(Uint8List(3), width: 1, height: 1),
      throwsArgumentError,
    );
  });

  test('fails when the image has no visible pixels', () {
    expect(
      () => extractor.extract(
        pixels(List<List<int>>.filled(2, color(0, 0, 0, 0))),
        width: 2,
        height: 1,
      ),
      throwsFormatException,
    );
  });

  test('ignores a uniform background around the object', () {
    final rgba = List<List<int>>.filled(64, color(255, 255, 255));
    for (var y = 2; y < 6; y++) {
      for (var x = 2; x < 6; x++) {
        rgba[y * 8 + x] = color(255, 0, 0);
      }
    }

    final result = extractor.extract(pixels(rgba), width: 8, height: 8);

    expect(result.colors, <String>['#FF0000']);
    expect(result.dominantShare, 1.0);
  });

  test('ignores a softly varying background around several objects', () {
    const size = 12;
    final rgba = List<List<int>>.filled(size * size, color(255, 255, 255));
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        rgba[y * size + x] = (x + y) % 2 == 0
            ? color(245, 245, 245)
            : color(235, 235, 235);
      }
    }
    for (var y = 3; y < 7; y++) {
      for (var x = 2; x < 6; x++) {
        rgba[y * size + x] = color(255, 0, 0);
      }
    }
    for (var y = 4; y < 6; y++) {
      for (var x = 7; x < 11; x++) {
        rgba[y * size + x] = color(0, 0, 255);
      }
    }

    final result = extractor.extract(pixels(rgba), width: size, height: size);

    expect(result.colors, <String>['#FF0000', '#0000FF']);
    expect(result.dominantShare, closeTo(2 / 3, 0.001));
  });
}
