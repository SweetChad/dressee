import 'dart:typed_data';

import 'package:dressee/services/recognition/color_names.dart';
import 'package:dressee/services/recognition/dominant_color_extractor.dart';
import 'package:flutter_test/flutter_test.dart';

/// Thirty synthetic "photo" cases standing in for the manual check on 30 real
/// wardrobe photos before the Lab flag is turned on by default.
///
/// Every case is a small RGBA image with a uniform background, a garment body
/// and optional shading or a second color, mirroring typical item photos.

const int _size = 24;

Uint8List _blank(int r, int g, int b) {
  final bytes = Uint8List(_size * _size * 4);
  for (var i = 0; i < _size * _size; i++) {
    bytes[i * 4] = r;
    bytes[i * 4 + 1] = g;
    bytes[i * 4 + 2] = b;
    bytes[i * 4 + 3] = 255;
  }
  return bytes;
}

List<int> _hexRgb(String hex) => <int>[
  int.parse(hex.substring(1, 3), radix: 16),
  int.parse(hex.substring(3, 5), radix: 16),
  int.parse(hex.substring(5, 7), radix: 16),
];

void _fillRect(
  Uint8List bytes,
  int left,
  int top,
  int right,
  int bottom,
  int r,
  int g,
  int b, {
  int shadeStep = 0,
}) {
  for (var y = top; y < bottom; y++) {
    for (var x = left; x < right; x++) {
      final offset = (y * _size + x) * 4;
      final shade = shadeStep == 0 ? 0 : ((x + y) % 5 - 2) * shadeStep;
      bytes[offset] = (r + shade).clamp(0, 255);
      bytes[offset + 1] = (g + shade).clamp(0, 255);
      bytes[offset + 2] = (b + shade).clamp(0, 255);
      bytes[offset + 3] = 255;
    }
  }
}

ColorAnalysis _analyze(
  String background,
  String body, {
  String? accent,
  bool shaded = false,
}) {
  final bg = _hexRgb(background);
  final primary = _hexRgb(body);
  final bytes = _blank(bg[0], bg[1], bg[2]);
  _fillRect(bytes, 4, 4, 20, 20, primary[0], primary[1], primary[2],
      shadeStep: shaded ? 4 : 0);
  if (accent != null) {
    final second = _hexRgb(accent);
    _fillRect(bytes, 14, 4, 20, 20, second[0], second[1], second[2]);
  }
  return const DominantColorExtractor(useLab: true)
      .extract(bytes, width: _size, height: _size);
}

List<String> _names(ColorAnalysis analysis) =>
    analysis.colors.map(colorNameForHex).toList(growable: false);

void main() {
  group('30-photo Lab color check — single-color garments', () {
    const cases = <(String, String, String)>[
      ('red', '#FFFFFF', '#C81E28'),
      ('burgundy', '#FFFFFF', '#7A1F2B'),
      ('orange', '#FFFFFF', '#E07A1F'),
      ('yellow', '#FFFFFF', '#E3C53A'),
      ('green', '#FFFFFF', '#1E8E3E'),
      ('turquoise', '#FFFFFF', '#2AA6A0'),
      ('light blue', '#FFFFFF', '#5AA9D6'),
      ('blue', '#FFFFFF', '#1E5BD6'),
      ('navy', '#FFFFFF', '#2B4C7E'),
      ('purple', '#FFFFFF', '#7B4FA3'),
      ('pink', '#FFFFFF', '#D985A8'),
      ('brown', '#FFFFFF', '#7A4A2B'),
      ('beige', '#666666', '#D9C6A5'),
      ('gray', '#FFFFFF', '#808080'),
      ('black', '#FFFFFF', '#121212'),
      ('white', '#707070', '#F5F5F5'),
    ];

    for (var index = 0; index < cases.length; index++) {
      final (label, background, body) = cases[index];
      test('sample ${index + 1}: $label on a plain background', () {
        final analysis = _analyze(background, body);
        expect(analysis.colors, hasLength(1));
        expect(_names(analysis).single, colorNameForHex(body));
      });
    }
  });

  group('30-photo Lab color check — shading and fabric variation', () {
    const cases = <(String, String, String)>[
      ('shaded red', '#FFFFFF', '#C81E28'),
      ('shaded blue', '#FFFFFF', '#1E5BD6'),
      ('shaded green', '#FFFFFF', '#1E8E3E'),
      ('shaded beige', '#666666', '#D9C6A5'),
      ('shaded gray', '#FFFFFF', '#808080'),
      ('shaded black', '#FFFFFF', '#1A1A1A'),
    ];

    for (var index = 0; index < cases.length; index++) {
      final (label, background, body) = cases[index];
      test('sample ${index + 17}: $label', () {
        final analysis = _analyze(background, body, shaded: true);
        expect(analysis.colors, hasLength(1));
        expect(_names(analysis).single, colorNameForHex(body));
      });
    }
  });

  group('30-photo Lab color check — two-color garments', () {
    const cases = <(String, String, String, String, String)>[
      ('red + white', '#808080', '#C81E28', '#F5F5F5', 'Белый'),
      ('blue + yellow', '#FFFFFF', '#1E5BD6', '#E3C53A', 'Жёлтый'),
      ('green + beige', '#666666', '#1E8E3E', '#D9C6A5', 'Бежевый'),
      ('black + white', '#808080', '#1A1A1A', '#F5F5F5', 'Белый'),
      ('beige + brown', '#FFFFFF', '#D9C6A5', '#7A4A2B', 'Коричневый'),
      ('pink + burgundy', '#C0C0C0', '#D985A8', '#7A1F2B', 'Бордовый'),
      ('turquoise + navy', '#FFFFFF', '#2AA6A0', '#2B4C7E', 'Тёмно-синий'),
      ('orange + purple', '#808080', '#E07A1F', '#7B4FA3', 'Фиолетовый'),
    ];

    for (var index = 0; index < cases.length; index++) {
      final (label, background, body, accent, accentName) = cases[index];
      test('sample ${index + 23}: $label', () {
        final analysis = _analyze(background, body, accent: accent);
        expect(analysis.colors, hasLength(2));
        final names = _names(analysis);
        expect(names.first, colorNameForHex(body));
        expect(names, contains(accentName));
      });
    }
  });
}
