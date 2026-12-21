import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/evaluation/evaluation_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem _item(
  String name, {
  ItemCategory category = ItemCategory.top,
  Set<Season>? seasons,
}) {
  return WardrobeItem(
    id: 'id-$name',
    name: name,
    category: category,
    colors: const <String>['#000000'],
    seasons: seasons ?? Season.values.toSet(),
    formality: Formality.casual,
    pattern: Pattern.solid,
    createdAt: DateTime.utc(2026, 12, 1),
  );
}

Future<void> _pumpEval(
  WidgetTester tester, {
  required InMemoryWardrobeRepository wardrobe,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: EvaluationScreen(
        wardrobe: wardrobe,
        outfits: InMemoryOutfitRepository(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'evaluation shows its own compact context bar without duplicating the looks context panel',
    (tester) async {
      await _pumpEval(
        tester,
        wardrobe: InMemoryWardrobeRepository(
          initialItems: <WardrobeItem>[
            _item('Рубашка'),
            _item('Брюки', category: ItemCategory.bottom),
            _item('Туфли', category: ItemCategory.shoes),
          ],
        ),
      );

      expect(find.text('Подбор образа'), findsNothing);
      expect(find.byKey(const Key('context-selector')), findsNothing);
      expect(find.byKey(const Key('evaluation-context')), findsOneWidget);
      expect(find.byKey(const Key('season-winter')), findsOneWidget);
      expect(find.byKey(const Key('weather-rain')), findsOneWidget);
    },
  );

  testWidgets(
    'changing season or weather in the compact bar clears the stale evaluation',
    (tester) async {
      await _pumpEval(
        tester,
        wardrobe: InMemoryWardrobeRepository(
          initialItems: <WardrobeItem>[
            _item('Рубашка'),
            _item('Брюки', category: ItemCategory.bottom),
            _item('Туфли', category: ItemCategory.shoes),
          ],
        ),
      );

      await tester.tap(find.byKey(const Key('eval-item-id-Рубашка')));
      await tester.tap(find.byKey(const Key('eval-item-id-Брюки')));
      await tester.tap(find.byKey(const Key('eval-item-id-Туфли')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('evaluate-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('evaluation-score')), findsOneWidget);

      await tester.tap(find.byKey(const Key('season-winter')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('evaluation-score')), findsNothing);

      await tester.tap(find.byKey(const Key('weather-snow')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('evaluation-verdict')), findsNothing);

      await tester.tap(find.byKey(const Key('season-summer')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('weather-snow')), findsNothing);
      expect(find.byKey(const Key('weather-sunny')), findsOneWidget);
    },
  );
}
