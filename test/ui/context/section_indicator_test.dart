import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/context/context_selector.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpSelector(
    WidgetTester tester, {
    required OutfitContext initial,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SizedBox(
            height: 160,
            child: ContextSelector(initial: initial, onChanged: (_) {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('context section indicator', () {
    testWidgets('shows the group header above the sections', (tester) async {
      await pumpSelector(tester, initial: const OutfitContext());

      expect(find.text('Подбор образа'), findsOneWidget);
    });

    testWidgets('each section title is prefixed with its icon', (tester) async {
      await pumpSelector(tester, initial: const OutfitContext());

      IconData? iconAbove(String title) {
        final rows = tester.widgetList<Row>(
          find.ancestor(of: find.text(title), matching: find.byType(Row)),
        );
        for (final row in rows) {
          for (final child in row.children) {
            if (child is Icon) {
              return child.icon;
            }
          }
        }
        return null;
      }

      expect(iconAbove('Сезон'), Icons.wb_sunny_outlined);
      expect(iconAbove('Погода'), Icons.cloud_outlined);
      expect(iconAbove('Время'), Icons.schedule);
      expect(iconAbove('Повод'), Icons.track_changes);
    });

    testWidgets('renders four markers; the current section shows its icon', (
      tester,
    ) async {
      await pumpSelector(tester, initial: const OutfitContext());

      for (var i = 0; i < 4; i++) {
        expect(find.byKey(Key('context-marker-$i')), findsOneWidget);
      }
      expect(
        find.descendant(
          of: find.byKey(const Key('context-marker-0')),
          matching: find.byType(Icon),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('context-marker-1')),
          matching: find.byType(Icon),
        ),
        findsNothing,
      );
    });

    testWidgets('scrolling the panel moves the indicator to a later section', (
      tester,
    ) async {
      await pumpSelector(tester, initial: const OutfitContext());

      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -400));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('context-marker-0')),
          matching: find.byType(Icon),
        ),
        findsNothing,
      );
      final active = [
        for (var i = 0; i < 4; i++)
          if (find
                  .descendant(
                    of: find.byKey(Key('context-marker-$i')),
                    matching: find.byType(Icon),
                  )
                  .evaluate()
                  .isNotEmpty)
            i,
      ];
      expect(active, isNotEmpty);
      expect(active.first, greaterThan(0));
    });
  });
}
