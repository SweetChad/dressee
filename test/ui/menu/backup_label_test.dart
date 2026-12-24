import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('quick actions call backup "Резервная копия"', (tester) async {
    await tester.pumpWidget(
      DresseeApp(
        wardrobe: InMemoryWardrobeRepository(),
        outfits: InMemoryOutfitRepository(),
        library: InMemoryLibraryRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('lower-menu-button')));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const Key('lower-menu-action-backup')),
        matching: find.text('Резервная копия'),
      ),
      findsOneWidget,
    );
    expect(find.text('Бэкап'), findsNothing);
  });
}
