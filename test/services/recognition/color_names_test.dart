import 'package:dressee/services/recognition/color_names.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every palette entry names itself', () {
    for (final entry in namedColorPalette) {
      expect(colorNameForHex(entry.hex), entry.name);
    }
  });

  test('names common clothing colors by nearest Lab entry', () {
    expect(colorNameForHex('#F5F5F5'), 'Белый');
    expect(colorNameForHex('#000000'), 'Чёрный');
    expect(colorNameForHex('#808080'), 'Серый');
    expect(colorNameForHex('#C0C0C0'), 'Светло-серый');
    expect(colorNameForHex('#C81E28'), 'Красный');
    expect(colorNameForHex('#7A1F2B'), 'Бордовый');
    expect(colorNameForHex('#E07A1F'), 'Оранжевый');
    expect(colorNameForHex('#E3C53A'), 'Жёлтый');
    expect(colorNameForHex('#1E8E3E'), 'Зелёный');
    expect(colorNameForHex('#2AA6A0'), 'Бирюзовый');
    expect(colorNameForHex('#5AA9D6'), 'Голубой');
    expect(colorNameForHex('#2B4C7E'), 'Тёмно-синий');
    expect(colorNameForHex('#7B4FA3'), 'Фиолетовый');
    expect(colorNameForHex('#D985A8'), 'Розовый');
    expect(colorNameForHex('#7A4A2B'), 'Коричневый');
    expect(colorNameForHex('#D9C6A5'), 'Бежевый');
  });

  test('handles vivid primaries and black-ish shades', () {
    expect(colorNameForHex('#FF0000'), 'Красный');
    expect(colorNameForHex('#00FF00'), 'Зелёный');
    expect(colorNameForHex('#0000FF'), 'Синий');
    expect(colorNameForHex('#FFFF00'), 'Жёлтый');
    expect(colorNameForHex('#121212'), 'Чёрный');
  });

  test('rejects malformed hex values', () {
    expect(() => colorNameForHex('green'), throwsArgumentError);
  });
}
