import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem _item({
  required String id,
  required String name,
  ItemCategory category = ItemCategory.top,
  Set<Season> seasons = const <Season>{Season.summer},
  List<String> colors = const <String>['#FFFFFF'],
  required DateTime createdAt,
}) {
  return WardrobeItem(
    id: id,
    name: name,
    category: category,
    colors: colors,
    seasons: seasons,
    formality: Formality.casual,
    pattern: Pattern.solid,
    createdAt: createdAt,
  );
}

List<WardrobeItem> _sampleItems() => <WardrobeItem>[
  _item(
    id: 'item-1',
    name: 'Белая рубашка',
    category: ItemCategory.top,
    seasons: const <Season>{Season.summer},
    colors: const <String>['#FFFFFF'],
    createdAt: DateTime.utc(2026, 12, 1),
  ),
  _item(
    id: 'item-2',
    name: 'Синие джинсы',
    category: ItemCategory.bottom,
    seasons: const <Season>{Season.winter},
    colors: const <String>['#2B4C7E'],
    createdAt: DateTime.utc(2026, 12, 3),
  ),
  _item(
    id: 'item-3',
    name: 'Летнее платье',
    category: ItemCategory.dress,
    seasons: const <Season>{Season.summer},
    colors: const <String>['#FFFFFF'],
    createdAt: DateTime.utc(2026, 12, 2),
  ),
];

Widget _wrap(List<WardrobeItem> items, {Size size = const Size(800, 1200)}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: WardrobeScreen(
      repository: InMemoryWardrobeRepository(initialItems: items),
    ),
  );
}

void main() {
  testWidgets('search filters the grid and can be cleared', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(_sampleItems()));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('wardrobe-search-field')),
      'джинс',
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-item-item-2')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-item-item-1')), findsNothing);
    expect(find.byKey(const Key('wardrobe-item-item-3')), findsNothing);

    await tester.tap(find.byKey(const Key('wardrobe-search-clear')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-item-item-1')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-item-item-2')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-item-item-3')), findsOneWidget);
  });

  testWidgets('filter sheet narrows items and shows an empty result state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(_sampleItems()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-filter-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-filters')), findsOneWidget);
    await tester.tap(find.byKey(const Key('wardrobe-filter-category-bottom')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wardrobe-filter-apply')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-item-item-2')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-item-item-1')), findsNothing);
    expect(find.byKey(const Key('wardrobe-item-item-3')), findsNothing);

    await tester.tap(find.byKey(const Key('wardrobe-filter-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wardrobe-filter-season-winter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wardrobe-filter-apply')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-item-item-2')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('wardrobe-search-field')),
      'нет такой вещи',
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-no-results')), findsOneWidget);

    await tester.tap(find.byKey(const Key('wardrobe-reset-filters')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-no-results')), findsNothing);
    expect(find.byKey(const Key('wardrobe-item-item-1')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-item-item-2')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-item-item-3')), findsOneWidget);
  });

  testWidgets('sort menu switches between newest and name order', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final items = <WardrobeItem>[
      _item(
        id: 'item-old',
        name: 'Атласная блуза',
        createdAt: DateTime.utc(2026, 12, 1),
      ),
      _item(
        id: 'item-new',
        name: 'Яблочный жакет',
        createdAt: DateTime.utc(2026, 12, 3),
      ),
    ];
    await tester.pumpWidget(_wrap(items, size: const Size(360, 900)));
    await tester.pumpAndSettle();

    final oldCard = find.byKey(const Key('wardrobe-item-item-old'));
    final newCard = find.byKey(const Key('wardrobe-item-item-new'));
    bool comesBefore(Finder first, Finder second) {
      final firstPos = tester.getTopLeft(first);
      final secondPos = tester.getTopLeft(second);
      if (firstPos.dy != secondPos.dy) {
        return firstPos.dy < secondPos.dy;
      }
      return firstPos.dx < secondPos.dx;
    }

    expect(comesBefore(newCard, oldCard), isTrue);

    await tester.tap(find.byKey(const Key('wardrobe-sort-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wardrobe-sort-name')));
    await tester.pumpAndSettle();

    expect(comesBefore(oldCard, newCard), isTrue);
  });

  testWidgets('filter by color uses the colors present in the wardrobe', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(_sampleItems()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-filter-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wardrobe-filter-color-#2B4C7E')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wardrobe-filter-apply')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-item-item-2')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-item-item-1')), findsNothing);
    expect(find.byKey(const Key('wardrobe-item-item-3')), findsNothing);
  });
}
