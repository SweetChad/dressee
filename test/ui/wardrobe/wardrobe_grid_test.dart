import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem buildItem(int index) {
  return WardrobeItem(
    id: 'item-$index',
    name: 'Вещь $index',
    category: ItemCategory.top,
    colors: const <String>['#FFFFFF'],
    seasons: Season.values.toSet(),
    formality: Formality.casual,
    pattern: Pattern.solid,
    createdAt: DateTime.utc(2026, 12, 14),
  );
}

Widget wrap(WardrobeRepository repository) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: WardrobeScreen(repository: repository),
  );
}

void main() {
  testWidgets('lays out wardrobe items in a compact grid on wide screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repository = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[
        for (var index = 0; index < 4; index++) buildItem(index),
      ],
    );

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    final first = find.byKey(const Key('wardrobe-item-item-0'));
    final second = find.byKey(const Key('wardrobe-item-item-1'));
    final third = find.byKey(const Key('wardrobe-item-item-2'));

    final firstTopLeft = tester.getTopLeft(first);
    final secondTopLeft = tester.getTopLeft(second);
    final thirdTopLeft = tester.getTopLeft(third);
    final firstSize = tester.getSize(first);

    expect(secondTopLeft.dy, firstTopLeft.dy);
    expect(thirdTopLeft.dy, firstTopLeft.dy);
    expect(secondTopLeft.dx, greaterThan(firstTopLeft.dx));
    expect(firstSize.width, lessThan(400));
  });

  testWidgets('keeps two columns on a narrow phone screen', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repository = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[buildItem(0), buildItem(1)],
    );

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    final first = find.byKey(const Key('wardrobe-item-item-0'));
    final second = find.byKey(const Key('wardrobe-item-item-1'));

    expect(tester.getTopLeft(second).dy, tester.getTopLeft(first).dy);
    expect(
      tester.getTopLeft(second).dx,
      greaterThan(tester.getTopLeft(first).dx),
    );
    expect(tester.getSize(first).width, lessThan(190));
  });
}
