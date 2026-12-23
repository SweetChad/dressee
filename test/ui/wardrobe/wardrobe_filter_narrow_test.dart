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
  colors: const <String>['#FFFFFF', '#2B4C7E'],
  seasons: const <Season>{Season.summer},
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: DateTime.utc(2026, 12, 14),
);

void main() {
  testWidgets('search and filters fit a 320 px screen with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          );
        },
        home: WardrobeScreen(
          repository: InMemoryWardrobeRepository(
            initialItems: <WardrobeItem>[_item()],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.enterText(
      find.byKey(const Key('wardrobe-search-field')),
      'рубашка',
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('wardrobe-filter-button')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('wardrobe-filters')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-filter-apply')), findsOneWidget);

    await tester.tap(find.byKey(const Key('wardrobe-filter-apply')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('wardrobe-item-item-1')), findsOneWidget);
  });
}
