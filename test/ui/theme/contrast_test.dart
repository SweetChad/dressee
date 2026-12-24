import 'dart:math' as math;

import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _relativeLuminance(Color color) {
  final channels = <double>[color.r, color.g, color.b];
  final linear = channels.map((channel) {
    if (channel <= 0.03928) {
      return channel / 12.92;
    }
    return math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }).toList();
  return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2];
}

double _contrastRatio(Color first, Color second) {
  final firstLuminance = _relativeLuminance(first);
  final secondLuminance = _relativeLuminance(second);
  final lighter = math.max(firstLuminance, secondLuminance);
  final darker = math.min(firstLuminance, secondLuminance);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('WCAG contrast', () {
    test('status text colors reach 4.5:1 on white and canvas', () {
      expect(AppColors.successText, const Color(0xFF2F7D55));
      expect(AppColors.warningText, const Color(0xFF8A5A00));

      for (final background in <Color>[AppColors.surface, AppColors.canvas]) {
        expect(
          _contrastRatio(AppColors.successText, background),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(AppColors.warningText, background),
          greaterThanOrEqualTo(4.5),
        );
      }
    });

    test('input border reaches 3:1 on white and canvas', () {
      expect(AppColors.inputBorder, const Color(0xFF7C828A));

      for (final background in <Color>[AppColors.surface, AppColors.canvas]) {
        expect(
          _contrastRatio(AppColors.inputBorder, background),
          greaterThanOrEqualTo(3.0),
        );
      }
    });

    test('input decoration uses inputBorder for resting outlines only', () {
      final inputTheme = AppTheme.light().inputDecorationTheme;

      expect(
        (inputTheme.border! as OutlineInputBorder).borderSide.color,
        AppColors.inputBorder,
      );
      expect(
        (inputTheme.enabledBorder! as OutlineInputBorder).borderSide.color,
        AppColors.inputBorder,
      );
      expect(
        (inputTheme.focusedBorder! as OutlineInputBorder).borderSide.color,
        AppColors.accent,
      );
      expect(
        (inputTheme.errorBorder! as OutlineInputBorder).borderSide.color,
        AppColors.danger,
      );
      expect(
        (inputTheme.focusedErrorBorder! as OutlineInputBorder).borderSide.color,
        AppColors.danger,
      );
    });
  });
}
