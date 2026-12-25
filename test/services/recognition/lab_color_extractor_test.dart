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
  test('Lab mode merges shades that RGB distance keeps apart', () {
    // #FF0000 and #FF3030 are 68 apart in RGB (above the default 48) but
    // only ~17 in Lab, so Lab mode merges them into one cluster.
    final rgba = <List<int>>[
      ...List<List<int>>.filled(6, color(255, 0, 0)),
      ...List<List<int>>.filled(4, color(255, 48, 48)),
    ];

    final rgb = const DominantColorExtractor().extract(
      pixels(rgba),
      width: 10,
      height: 1,
    );
    expect(rgb.colors, hasLength(2));

    final lab = const DominantColorExtractor(useLab: true).extract(
      pixels(rgba),
      width: 10,
      height: 1,
    );
    expect(lab.colors, <String>['#FF1313']);
    expect(lab.dominantShare, 1.0);
  });

  test('Lab mode separates neutral and tinted grays merged by RGB', () {
    // #808080 and #8080AC are 44 apart in RGB (below 48) but ~25 in Lab.
    final rgba = <List<int>>[
      ...List<List<int>>.filled(5, color(128, 128, 128)),
      ...List<List<int>>.filled(5, color(128, 128, 172)),
    ];

    final rgb = const DominantColorExtractor().extract(
      pixels(rgba),
      width: 10,
      height: 1,
    );
    expect(rgb.colors, hasLength(1));

    final lab = const DominantColorExtractor(useLab: true).extract(
      pixels(rgba),
      width: 10,
      height: 1,
    );
    expect(lab.colors, <String>['#808080', '#8080AC']);
    expect(lab.dominantShare, 0.5);
  });

  test('Lab mode respects a custom merge distance', () {
    final rgba = <List<int>>[
      ...List<List<int>>.filled(5, color(255, 0, 0)),
      ...List<List<int>>.filled(5, color(255, 48, 48)),
    ];

    final merged = const DominantColorExtractor(
      useLab: true,
      labMergeDistance: 18,
    ).extract(pixels(rgba), width: 10, height: 1);
    expect(merged.colors, hasLength(1));

    final split = const DominantColorExtractor(
      useLab: true,
      labMergeDistance: 5,
    ).extract(pixels(rgba), width: 10, height: 1);
    expect(split.colors, <String>['#FF0000', '#FF3030']);
  });

  test('Lab mode still removes a uniform background', () {
    final rgba = List<List<int>>.filled(64, color(255, 255, 255));
    for (var y = 2; y < 6; y++) {
      for (var x = 2; x < 6; x++) {
        rgba[y * 8 + x] = color(200, 30, 40);
      }
    }

    final result = const DominantColorExtractor(useLab: true).extract(
      pixels(rgba),
      width: 8,
      height: 8,
    );

    expect(result.colors, <String>['#C81E28']);
    expect(result.dominantShare, 1.0);
  });
}
