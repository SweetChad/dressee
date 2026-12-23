import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem _item({
  String id = 'item-1',
  String name = 'Белая рубашка',
  String? photoPath = '/photos/item.jpg',
  ItemCategory category = ItemCategory.top,
  List<String> colors = const <String>['#FFFFFF', '#2B4C7E'],
  Set<Season> seasons = const <Season>{Season.summer, Season.winter},
  Formality formality = Formality.business,
  Pattern pattern = Pattern.floral,
  List<String> tags = const <String>['тёплое', 'база'],
}) {
  return WardrobeItem(
    id: id,
    name: name,
    category: category,
    colors: colors,
    seasons: seasons,
    formality: formality,
    pattern: pattern,
    photoPath: photoPath,
    tags: tags,
    createdAt: DateTime.utc(2026, 12, 14, 9, 30),
  );
}

Widget _wrap(
  List<WardrobeItem> items, {
  Size size = const Size(800, 1200),
  TextScaler textScaler = TextScaler.noScaling,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    builder: (context, child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: child!,
      );
    },
    home: WardrobeScreen(
      repository: InMemoryWardrobeRepository(initialItems: items),
    ),
  );
}

void main() {
  testWidgets('narrow grid uses two compact image cards per row', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap(<WardrobeItem>[_item(id: 'item-1'), _item(id: 'item-2')]),
    );
    await tester.pumpAndSettle();

    final first = find.byKey(const Key('wardrobe-item-item-1'));
    final second = find.byKey(const Key('wardrobe-item-item-2'));
    expect(tester.getTopLeft(second).dy, tester.getTopLeft(first).dy);
    expect(
      tester.getTopLeft(second).dx,
      greaterThan(tester.getTopLeft(first).dx),
    );
    expect(tester.getSize(first).width, lessThan(190));
  });

  testWidgets('wide grid uses three compact image cards per row', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap(<WardrobeItem>[
        _item(id: 'item-1'),
        _item(id: 'item-2'),
        _item(id: 'item-3'),
      ]),
    );
    await tester.pumpAndSettle();

    final first = find.byKey(const Key('wardrobe-item-item-1'));
    final second = find.byKey(const Key('wardrobe-item-item-2'));
    final third = find.byKey(const Key('wardrobe-item-item-3'));
    expect(tester.getTopLeft(second).dy, tester.getTopLeft(first).dy);
    expect(tester.getTopLeft(third).dy, tester.getTopLeft(first).dy);
    expect(
      tester.getTopLeft(second).dx,
      greaterThan(tester.getTopLeft(first).dx),
    );
    expect(
      tester.getTopLeft(third).dx,
      greaterThan(tester.getTopLeft(second).dx),
    );
  });

  testWidgets('main card keeps only photo and name, details open on tap', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(<WardrobeItem>[_item()]));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-photo-item-1')), findsOneWidget);
    expect(find.text('Белая рубашка'), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-edit-item-1')), findsNothing);
    expect(find.byKey(const Key('wardrobe-delete-item-1')), findsNothing);
    expect(find.text('тёплое'), findsNothing);
    expect(find.text('Цветочный'), findsNothing);
    expect(find.text('Верх'), findsNothing);

    await tester.tap(find.byKey(const Key('wardrobe-item-item-1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-item-details')), findsOneWidget);
    expect(find.text('Верх'), findsOneWidget);
    expect(find.text('Цветочный'), findsOneWidget);
    expect(find.text('Деловой'), findsOneWidget);
    expect(find.text('Лето'), findsOneWidget);
    expect(find.text('Зима'), findsOneWidget);
    expect(find.text('тёплое'), findsOneWidget);
    expect(find.text('#2B4C7E'), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-edit-item-1')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-delete-item-1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('wardrobe-edit-item-1')));
    await tester.pumpAndSettle();
    final nameField = tester.widget<TextField>(
      find.byKey(const Key('add-item-name')),
    );
    expect(nameField.controller?.text, 'Белая рубашка');
  });

  testWidgets('details sheet can delete an item after confirmation', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(<WardrobeItem>[_item()]));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-item-item-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wardrobe-delete-item-1')));
    await tester.pumpAndSettle();
    expect(find.text('Удалить вещь?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('wardrobe-delete-confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-empty')), findsOneWidget);
  });

  testWidgets('item details fit a 320 px screen with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap(
        <WardrobeItem>[
          _item(
            name: 'Очень длинное название вещи для проверки переноса строк',
          ),
        ],
        size: const Size(320, 640),
        textScaler: const TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('wardrobe-item-item-1')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('wardrobe-item-details')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-edit-item-1')), findsOneWidget);
  });
}
