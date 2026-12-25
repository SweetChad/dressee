import 'package:dressee/domain/utils/color_lab.dart';

/// A human-readable color name paired with a representative hex value.
class NamedColor {
  const NamedColor(this.name, this.hex);

  final String name;
  final String hex;

  @override
  String toString() => 'NamedColor($name, $hex)';
}

/// Basic clothing colors used to name detected shades.
const List<NamedColor> namedColorPalette = <NamedColor>[
  NamedColor('Белый', '#FFFFFF'),
  NamedColor('Светло-серый', '#C0C0C0'),
  NamedColor('Серый', '#808080'),
  NamedColor('Тёмно-серый', '#404040'),
  NamedColor('Чёрный', '#000000'),
  NamedColor('Красный', '#D32F2F'),
  NamedColor('Бордовый', '#7A1F2B'),
  NamedColor('Оранжевый', '#E07A1F'),
  NamedColor('Жёлтый', '#E3C53A'),
  NamedColor('Зелёный', '#43A047'),
  NamedColor('Бирюзовый', '#26A69A'),
  NamedColor('Голубой', '#5AA9D6'),
  NamedColor('Синий', '#1E5BD6'),
  NamedColor('Тёмно-синий', '#1E3F73'),
  NamedColor('Фиолетовый', '#7B4FA3'),
  NamedColor('Розовый', '#D985A8'),
  NamedColor('Коричневый', '#7A4A2B'),
  NamedColor('Бежевый', '#D9C6A5'),
];

/// Returns the palette entry closest to [hex] in Lab space.
NamedColor nearestNamedColor(String hex) {
  final target = LabColor.fromHex(hex);
  var best = namedColorPalette.first;
  var bestDistance = target.distanceTo(LabColor.fromHex(best.hex));
  for (final entry in namedColorPalette.skip(1)) {
    final distance = target.distanceTo(LabColor.fromHex(entry.hex));
    if (distance < bestDistance) {
      best = entry;
      bestDistance = distance;
    }
  }
  return best;
}

/// Returns the Russian basic color name closest to [hex] in Lab space.
String colorNameForHex(String hex) => nearestNamedColor(hex).name;
