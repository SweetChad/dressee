import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('AppTheme.light', () {
    test('uses light brightness', () {
      final theme = AppTheme.light();

      expect(theme.brightness, Brightness.light);
    });

    test('uses the canvas color as scaffold background', () {
      final theme = AppTheme.light();

      expect(theme.scaffoldBackgroundColor, AppColors.canvas);
    });

    test('derives the color scheme primary from the accent color', () {
      final theme = AppTheme.light();
      final expected = ColorScheme.fromSeed(
        seedColor: AppColors.accent,
        brightness: Brightness.light,
      );

      expect(theme.colorScheme.primary, expected.primary);
      expect(theme.colorScheme.brightness, Brightness.light);
    });

    test('provides rounded cards, inputs and buttons', () {
      final theme = AppTheme.light();

      final cardShape = theme.cardTheme.shape;
      expect(cardShape, isA<RoundedRectangleBorder>());
      expect(
        (cardShape as RoundedRectangleBorder).borderRadius,
        BorderRadius.circular(AppSpacing.radiusLg),
      );

      final inputBorder = theme.inputDecorationTheme.border;
      expect(inputBorder, isA<OutlineInputBorder>());
      expect(
        (inputBorder as OutlineInputBorder).borderRadius,
        BorderRadius.circular(AppSpacing.radiusMd),
      );

      final buttonShape = theme.elevatedButtonTheme.style?.shape?.resolve({});
      expect(buttonShape, isA<RoundedRectangleBorder>());
      expect(
        (buttonShape as RoundedRectangleBorder).borderRadius,
        BorderRadius.circular(AppSpacing.radiusMd),
      );
    });

    testWidgets('renders an elevated button with a rounded shape',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {},
                child: const Text('Добавить вещь'),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(ElevatedButton), findsOneWidget);

      final material = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(ElevatedButton),
              matching: find.byType(Material),
            )
            .first,
      );
      final shape = material.shape;
      expect(shape, isA<RoundedRectangleBorder>());

      final radius = (shape as RoundedRectangleBorder).borderRadius;
      expect(radius, isA<BorderRadius>());
      expect((radius as BorderRadius).topLeft.x, greaterThan(0));
    });
  });

  group('Design tokens', () {
    test('expose the agreed spacing and radii scale', () {
      expect(AppSpacing.xs, 4);
      expect(AppSpacing.sm, 8);
      expect(AppSpacing.md, 12);
      expect(AppSpacing.lg, 16);
      expect(AppSpacing.xl, 24);
      expect(AppSpacing.xxl, 32);

      expect(AppSpacing.radiusSm, 8);
      expect(AppSpacing.radiusMd, 12);
      expect(AppSpacing.radiusLg, 20);
      expect(AppSpacing.radiusPill, 999);
    });
  });
}
