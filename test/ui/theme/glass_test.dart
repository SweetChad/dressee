import 'dart:ui' as ui;

import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('GlassCard blurs the backdrop and shows its child', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GlassCard(child: const Text('Стекло'))),
      ),
    );

    expect(find.text('Стекло'), findsOneWidget);
    final filters = find.byType(BackdropFilter);
    expect(filters, findsOneWidget);
    expect(
      tester.widget<BackdropFilter>(filters).filter,
      isA<ui.ImageFilter>(),
    );
  });

  testWidgets('GlassBackground and GlassSheet render their child', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GlassBackground(child: GlassSheet(child: const Text('Лист'))),
      ),
    );

    expect(find.text('Лист'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('theme uses glass surfaces and transparent app bars', () {
    final theme = AppTheme.light();

    expect(theme.appBarTheme.backgroundColor, Colors.transparent);
    expect(theme.bottomSheetTheme.backgroundColor, Colors.transparent);
    expect(theme.inputDecorationTheme.fillColor?.a, lessThan(1.0));
    expect(theme.navigationBarTheme.backgroundColor, Colors.transparent);
  });
}
