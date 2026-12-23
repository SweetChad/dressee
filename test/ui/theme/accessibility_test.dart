import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem _item() => WardrobeItem(
  id: 'item-1',
  name: 'Белая рубашка',
  category: ItemCategory.top,
  colors: const <String>['#FFFFFF'],
  seasons: const <Season>{Season.summer},
  formality: Formality.casual,
  pattern: Pattern.solid,
  tags: const <String>['базовая'],
  createdAt: DateTime.utc(2026, 6, 1),
);

void main() {
  testWidgets('wardrobe meets contrast and tap target guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: WardrobeScreen(
          repository: InMemoryWardrobeRepository(
            initialItems: <WardrobeItem>[_item()],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });
}
