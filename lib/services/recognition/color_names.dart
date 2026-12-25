import 'package:dressee/domain/utils/color_lab.dart';
import 'package:dressee/l10n/l10n.dart';

/// A human-readable color name paired with a representative hex value.
class NamedColor {
  const NamedColor(this.name, this.hex);

  final String name;
  final String hex;

  @override
  String toString() => 'NamedColor($name, $hex)';
}

/// Basic clothing colors used to name detected shades.
final List<NamedColor> namedColorPalette = List.unmodifiable(<NamedColor>[
  NamedColor(appStrings.colorWhite, '#FFFFFF'),
  NamedColor(appStrings.colorLightGray, '#C0C0C0'),
  NamedColor(appStrings.colorGray, '#808080'),
  NamedColor(appStrings.colorDarkGray, '#404040'),
  NamedColor(appStrings.colorBlack, '#000000'),
  NamedColor(appStrings.colorRed, '#D32F2F'),
  NamedColor(appStrings.colorBurgundy, '#7A1F2B'),
  NamedColor(appStrings.colorOrange, '#E07A1F'),
  NamedColor(appStrings.colorYellow, '#E3C53A'),
  NamedColor(appStrings.colorGreen, '#43A047'),
  NamedColor(appStrings.colorTurquoise, '#26A69A'),
  NamedColor(appStrings.colorLightBlue, '#5AA9D6'),
  NamedColor(appStrings.colorBlue, '#1E5BD6'),
  NamedColor(appStrings.colorDarkBlue, '#1E3F73'),
  NamedColor(appStrings.colorPurple, '#7B4FA3'),
  NamedColor(appStrings.colorPink, '#D985A8'),
  NamedColor(appStrings.colorBrown, '#7A4A2B'),
  NamedColor(appStrings.colorBeige, '#D9C6A5'),
]);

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
