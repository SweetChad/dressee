import 'package:dressee/data/data.dart';
import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/evaluation/evaluation_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem _item(String id, String name) => WardrobeItem(
  id: id,
  name: name,
  category: ItemCategory.top,
  colors: const ['#000000'],
  seasons: Season.values.toSet(),
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: DateTime.utc(2026, 12, 1),
);

void main() {
  testWidgets('evaluation tab reloads when wardrobe changes in another tab', (
    tester,
  ) async {
    final storage = InMemoryLocalStorage();
    final changes = LocalDataChanges();
    final wardrobe = LocalWardrobeRepository(
      storage: storage,
      changes: changes,
    );
    await wardrobe.save(_item('shirt', 'Рубашка'));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: EvaluationScreen(
          wardrobe: wardrobe,
          outfits: InMemoryOutfitRepository(),
          dataChanges: changes,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('eval-item-shirt')), findsOneWidget);
    expect(find.byKey(const Key('eval-item-pants')), findsNothing);

    await wardrobe.save(_item('pants', 'Брюки'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('eval-item-pants')), findsOneWidget);
  });
}
