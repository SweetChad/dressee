import 'dart:math' as math;

import 'hex_color.dart';

/// A color in the CIE L*a*b* (D65) perceptual color space.
///
/// Distances in Lab approximate how different two colors look to a person
/// much better than Euclidean RGB distances do, which makes it suitable for
/// merging and naming detected garment colors.
class LabColor {
  const LabColor(this.l, this.a, this.b);

  /// Converts 8-bit sRGB channels to CIE L*a*b* under a D65 white point.
  factory LabColor.fromRgb(int red, int green, int blue) {
    final r = _linearChannel(red.clamp(0, 255));
    final g = _linearChannel(green.clamp(0, 255));
    final b = _linearChannel(blue.clamp(0, 255));

    final x = (0.4124564 * r + 0.3575761 * g + 0.1804375 * b) / 0.95047;
    final y = 0.2126729 * r + 0.7151522 * g + 0.0721750 * b;
    final z = (0.0193339 * r + 0.1191920 * g + 0.9503041 * b) / 1.08883;

    final fx = _f(x);
    final fy = _f(y);
    final fz = _f(z);

    return LabColor(116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz));
  }

  /// Parses a `#RRGGBB` string into Lab.
  factory LabColor.fromHex(String hex) {
    final value = parseHexRgb(hex);
    if (value == null) {
      throw ArgumentError.value(hex, 'hex', 'must be in the #RRGGBB format');
    }
    return LabColor.fromRgb(
      (value >> 16) & 0xFF,
      (value >> 8) & 0xFF,
      value & 0xFF,
    );
  }

  final double l;
  final double a;
  final double b;

  /// CIE76 color difference (Delta E) between two Lab colors.
  double distanceTo(LabColor other) {
    final dl = l - other.l;
    final da = a - other.a;
    final db = b - other.b;
    return math.sqrt(dl * dl + da * da + db * db);
  }

  static double _linearChannel(int channel) {
    final value = channel / 255.0;
    return value <= 0.04045
        ? value / 12.92
        : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  static double _f(double value) {
    const delta = 6 / 29;
    return value > delta * delta * delta
        ? math.pow(value, 1 / 3).toDouble()
        : value / (3 * delta * delta) + 4 / 29;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LabColor && other.l == l && other.a == a && other.b == b;

  @override
  int get hashCode => Object.hash(l, a, b);

  @override
  String toString() => 'LabColor(l: $l, a: $a, b: $b)';
}
