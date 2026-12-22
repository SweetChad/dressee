import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem _item(String id) => WardrobeItem(
  id: id,
  name: id,
  category: ItemCategory.top,
  colors: const <String>['#000000'],
  seasons: Season.values.toSet(),
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: DateTime.utc(2026, 12, 14),
);

void main() {
  testWidgets('scrolling list cards avoid per-card backdrop blur', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: WardrobeScreen(
          repository: InMemoryWardrobeRepository(
            initialItems: <WardrobeItem>[_item('item-1'), _item('item-2')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsOneWidget);
  });
}
