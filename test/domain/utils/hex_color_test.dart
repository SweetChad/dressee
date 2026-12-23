import 'package:dressee/domain/utils/hex_color.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('validates #RRGGBB colors case-insensitively', () {
    expect(isValidHexColor('#A1B2C3'), isTrue);
    expect(isValidHexColor('#a1b2c3'), isTrue);
    expect(isValidHexColor('A1B2C3'), isFalse);
    expect(isValidHexColor('#ABC'), isFalse);
    expect(isValidHexColor('#GGGGGG'), isFalse);
  });

  test('parses comma-separated colors and rejects invalid input', () {
    expect(parseHexColors(' #FFFFFF , #2b4c7e, '), <String>[
      '#FFFFFF',
      '#2b4c7e',
    ]);
    expect(parseHexColors(''), isNull);
    expect(parseHexColors(' , '), isNull);
    expect(parseHexColors('#FFFFFF, nope'), isNull);
  });

  test('converts a valid hex color to a 24-bit integer', () {
    expect(parseHexRgb('#2B4C7E'), 0x2B4C7E);
    expect(parseHexRgb('#ffffff'), 0xFFFFFF);
    expect(parseHexRgb('bad'), isNull);
  });
}
