import 'package:dressee/domain/utils/color_lab.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LabColor.fromRgb', () {
    test('converts white and black to the Lab endpoints', () {
      final white = LabColor.fromRgb(255, 255, 255);
      expect(white.l, closeTo(100, 0.01));
      expect(white.a, closeTo(0, 0.02));
      expect(white.b, closeTo(0, 0.02));

      final black = LabColor.fromRgb(0, 0, 0);
      expect(black.l, closeTo(0, 0.01));
      expect(black.a, closeTo(0, 0.01));
      expect(black.b, closeTo(0, 0.01));
    });

    test('matches reference values for pure red, green and blue', () {
      final red = LabColor.fromRgb(255, 0, 0);
      expect(red.l, closeTo(53.24, 0.05));
      expect(red.a, closeTo(80.09, 0.05));
      expect(red.b, closeTo(67.20, 0.05));

      final green = LabColor.fromRgb(0, 255, 0);
      expect(green.l, closeTo(87.73, 0.05));
      expect(green.a, closeTo(-86.18, 0.05));
      expect(green.b, closeTo(83.18, 0.05));

      final blue = LabColor.fromRgb(0, 0, 255);
      expect(blue.l, closeTo(32.30, 0.05));
      expect(blue.a, closeTo(79.19, 0.05));
      expect(blue.b, closeTo(-107.86, 0.05));
    });

    test('clamps out-of-range channels', () {
      expect(
        LabColor.fromRgb(300, -20, 999),
        LabColor.fromRgb(255, 0, 255),
      );
    });
  });

  group('LabColor.fromHex', () {
    test('parses valid hex colors', () {
      expect(LabColor.fromHex('#FF0000'), LabColor.fromRgb(255, 0, 0));
      expect(LabColor.fromHex('#1e8e3e'), LabColor.fromRgb(30, 142, 62));
    });

    test('rejects malformed values', () {
      expect(() => LabColor.fromHex('red'), throwsArgumentError);
      expect(() => LabColor.fromHex('#FFF'), throwsArgumentError);
    });
  });

  group('LabColor.distanceTo', () {
    test('is symmetric and zero for identical colors', () {
      final red = LabColor.fromRgb(255, 0, 0);
      final blue = LabColor.fromRgb(0, 0, 255);

      expect(red.distanceTo(red), 0);
      expect(red.distanceTo(blue), closeTo(blue.distanceTo(red), 1e-9));
      expect(red.distanceTo(blue), closeTo(176.3, 0.5));
    });

    test('ranks perceptually close shades nearer than distinct hues', () {
      final red = LabColor.fromRgb(255, 0, 0);
      final lightRed = LabColor.fromRgb(255, 60, 60);
      final green = LabColor.fromRgb(0, 255, 0);

      expect(
        red.distanceTo(lightRed),
        lessThan(red.distanceTo(green)),
      );
    });
  });
}
