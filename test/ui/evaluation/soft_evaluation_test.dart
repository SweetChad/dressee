import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/evaluation/evaluation_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem _item(
  String name, {
  required ItemCategory category,
  Set<Season>? seasons,
  Formality formality = Formality.casual,
  Pattern pattern = Pattern.solid,
  List<String> colors = const <String>['#000000'],
  String? id,
}) {
  return WardrobeItem(
    id: id ?? 'id-$name',
    name: name,
    category: category,
    colors: colors,
    seasons: seasons ?? Season.values.toSet(),
    formality: formality,
    pattern: pattern,
    createdAt: DateTime.utc(2026, 12, 1),
  );
}

void main() {
  testWidgets('soft verdict and penalty breakdown for a flawed outfit', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: EvaluationScreen(
          wardrobe: InMemoryWardrobeRepository(
            initialItems: <WardrobeItem>[
              _item(
                'Рубашка',
                id: 'top',
                category: ItemCategory.top,
                formality: Formality.sport,
                pattern: Pattern.striped,
                colors: const <String>['#FF0000', '#00FF00'],
              ),
              _item(
                'Брюки',
                id: 'bottom',
                category: ItemCategory.bottom,
                formality: Formality.formal,
                pattern: Pattern.checkered,
                colors: const <String>['#0000FF'],
              ),
            ],
          ),
          outfits: InMemoryOutfitRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('eval-item-top')));
    await tester.tap(find.byKey(const Key('eval-item-bottom')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('evaluate-button')));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.byKey(const Key('evaluation-score'))).data,
      '50',
    );
    expect(find.text('Не подходит'), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const Key('evaluation-verdict'))).data,
      'Есть что улучшить',
    );
    expect(find.text('-20'), findsNWidgets(2));
    expect(find.text('-5'), findsNWidgets(2));
    expect(
      find.text('Образ неполный: не хватает обувь.'),
      findsOneWidget,
    );
  });
}
