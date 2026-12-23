import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('item photos expose the item name to accessibility', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: WardrobeScreen(
          repository: InMemoryWardrobeRepository(
            initialItems: <WardrobeItem>[
              WardrobeItem(
                id: 'item-1',
                name: 'Синяя рубашка',
                category: ItemCategory.top,
                colors: const <String>['#2B4C7E'],
                seasons: Season.values.toSet(),
                formality: Formality.casual,
                pattern: Pattern.solid,
                photoPath: '/photos/missing-shirt.jpg',
                createdAt: DateTime.utc(2026, 12, 14),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Фото: Синяя рубашка'), findsOneWidget);
    handle.dispose();
  });
}
