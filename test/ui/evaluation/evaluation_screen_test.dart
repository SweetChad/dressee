import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/evaluation/evaluation_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem item(
  String name, {
  ItemCategory category = ItemCategory.top,
  Set<Season>? seasons,
}) {
  return WardrobeItem(
    id: 'id-$name',
    name: name,
    category: category,
    colors: const ['#000000'],
    seasons: seasons ?? Season.values.toSet(),
    formality: Formality.casual,
    pattern: Pattern.solid,
    createdAt: DateTime.utc(2026, 12, 1),
  );
}

Future<void> pumpEval(
  WidgetTester tester, {
  required InMemoryWardrobeRepository wardrobe,
  InMemoryOutfitRepository? outfits,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: EvaluationScreen(
        wardrobe: wardrobe,
        outfits: outfits ?? InMemoryOutfitRepository(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('empty selection shows the hint and disables evaluate', (
    tester,
  ) async {
    await pumpEval(
      tester,
      wardrobe: InMemoryWardrobeRepository(
        initialItems: [item('Рубашка')],
      ),
    );
    expect(find.byKey(const Key('evaluation-hint')), findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(find.byKey(const Key('evaluate-button')))
          .onPressed,
      isNull,
    );
    expect(find.byKey(const Key('evaluation-score')), findsNothing);
  });

  testWidgets('evaluates a complete matching combination with verdict Podkhodit', (
    tester,
  ) async {
    await pumpEval(
      tester,
      wardrobe: InMemoryWardrobeRepository(initialItems: [
        item('Рубашка', category: ItemCategory.top),
        item('Брюки', category: ItemCategory.bottom),
        item('Туфли', category: ItemCategory.shoes),
      ]),
    );
    await tester.tap(find.byKey(const Key('eval-item-id-Рубашка')));
    await tester.tap(find.byKey(const Key('eval-item-id-Брюки')));
    await tester.tap(find.byKey(const Key('eval-item-id-Туфли')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('evaluate-button')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('evaluation-score'))).data,
      '100',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('evaluation-verdict'))).data,
      'Подходит',
    );
  });

  testWidgets('one wrong-season item yields named reason and Est zamечania', (
    tester,
  ) async {
    await pumpEval(
      tester,
      wardrobe: InMemoryWardrobeRepository(initialItems: [
        item('Рубашка', category: ItemCategory.top, seasons: const {
          Season.winter,
        }),
        item('Брюки', category: ItemCategory.bottom),
        item('Туфли', category: ItemCategory.shoes),
      ]),
    );
    await tester.tap(find.byKey(const Key('eval-item-id-Рубашка')));
    await tester.tap(find.byKey(const Key('eval-item-id-Брюки')));
    await tester.tap(find.byKey(const Key('eval-item-id-Туфли')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('evaluate-button')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('evaluation-score'))).data,
      '95',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('evaluation-verdict'))).data,
      'Есть замечания',
    );
    expect(find.text('«Рубашка» не подходит для лета'), findsOneWidget);
  });

  testWidgets('saving stores selected items with the current context', (
    tester,
  ) async {
    final outfits = InMemoryOutfitRepository();
    final wardrobe = InMemoryWardrobeRepository(
      initialItems: [item('Рубашка'), item('Брюки')],
    );
    await pumpEval(tester, wardrobe: wardrobe, outfits: outfits);
    await tester.tap(find.byKey(const Key('eval-item-id-Рубашка')));
    await tester.tap(find.byKey(const Key('eval-item-id-Брюки')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('evaluate-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-look-button')));
    await tester.pumpAndSettle();

    final saved = await outfits.getAll();
    expect(saved, hasLength(1));
    expect(
      saved.single.itemIds,
      (await wardrobe.getAll()).map((i) => i.id).toList(),
    );
    expect(saved.single.context, const OutfitContext());
    expect(saved.single.name, 'Мой образ');
    expect(find.text('Образ сохранён'), findsOneWidget);
  });

  testWidgets('changing context clears the stale evaluation', (tester) async {
    await pumpEval(
      tester,
      wardrobe: InMemoryWardrobeRepository(
        initialItems: [item('Кепка', seasons: const {Season.winter})],
      ),
    );
    await tester.tap(find.byKey(const Key('eval-item-id-Кепка')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('evaluate-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('evaluation-score')), findsOneWidget);

    await tester.tap(find.byKey(const Key('season-winter')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('evaluation-score')), findsNothing);
  });
}
