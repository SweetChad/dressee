import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('starts on wardrobe and switches between tabs', (tester) async {
    await tester.pumpWidget(
      DresseeApp(
        wardrobe: InMemoryWardrobeRepository(),
        outfits: InMemoryOutfitRepository(),
        library: InMemoryLibraryRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Гардероб'), findsWidgets);
    expect(find.byKey(const Key('wardrobe-empty')), findsOneWidget);

    await tester.tap(find.byIcon(Icons.auto_awesome_outlined));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('looks-empty')), findsOneWidget);

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.text('Избранное'), findsWidgets);
    expect(find.text('История'), findsWidgets);
  });

  testWidgets('shows generated looks for a complete wardrobe', (tester) async {
    final createdAt = DateTime.utc(2026, 12, 15);

    WardrobeItem item(String id, ItemCategory category) => WardrobeItem(
      id: id,
      name: id,
      category: category,
      colors: const ['#1C1B1A'],
      seasons: Season.values.toSet(),
      formality: Formality.casual,
      pattern: Pattern.solid,
      createdAt: createdAt,
    );

    await tester.pumpWidget(
      DresseeApp(
        wardrobe: InMemoryWardrobeRepository(
          initialItems: [
            item('top-1', ItemCategory.top),
            item('bottom-1', ItemCategory.bottom),
            item('shoes-1', ItemCategory.shoes),
          ],
        ),
        outfits: InMemoryOutfitRepository(),
        library: InMemoryLibraryRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.auto_awesome_outlined));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('looks-list')), findsOneWidget);
    expect(find.text('Новый образ'), findsWidgets);
  });
}
