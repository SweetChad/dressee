import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem _item(int index) => WardrobeItem(
  id: 'item-$index',
  name: 'Вещь $index',
  category: ItemCategory.top,
  colors: const <String>['#FFFFFF'],
  seasons: Season.values.toSet(),
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: DateTime.utc(2026, 12, 14),
);

void main() {
  testWidgets('builds only visible wardrobe cards and scrolls to the rest', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[
        for (var index = 0; index < 120; index++) _item(index),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: WardrobeScreen(repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    final last = find.byKey(const Key('wardrobe-item-item-119'));
    expect(last, findsNothing);

    await tester.scrollUntilVisible(
      last,
      400,
      scrollable: find.descendant(
        of: find.byKey(const Key('wardrobe-list')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    expect(last, findsOneWidget);
  });
}
