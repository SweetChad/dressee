import 'dart:async';

import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem buildItem({
  String id = 'item-1',
  String name = 'Белая рубашка',
  ItemCategory category = ItemCategory.top,
  List<String> colors = const <String>['#FFFFFF'],
}) {
  return WardrobeItem(
    id: id,
    name: name,
    category: category,
    colors: colors,
    seasons: Season.values.toSet(),
    formality: Formality.casual,
    pattern: Pattern.solid,
    createdAt: DateTime(2026, 12, 14),
  );
}

Widget wrap(
  WardrobeRepository repository, {
  Future<String?> Function()? photoPicker,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: WardrobeScreen(repository: repository, photoPicker: photoPicker),
  );
}

/// Repository whose [getAll] stays pending until the future is completed.
class PendingWardrobeRepository implements WardrobeRepository {
  PendingWardrobeRepository(this.future);

  final Future<List<WardrobeItem>> future;

  @override
  Future<List<WardrobeItem>> getAll() => future;

  @override
  Future<WardrobeItem?> getById(String id) async => null;

  @override
  Future<void> save(WardrobeItem item) async {}

  @override
  Future<void> delete(String id) async {}
}

/// Fails the first [getAll] call, then returns [items].
class FlakyWardrobeRepository implements WardrobeRepository {
  FlakyWardrobeRepository(this.items);

  final List<WardrobeItem> items;
  int calls = 0;

  @override
  Future<List<WardrobeItem>> getAll() async {
    calls += 1;
    if (calls == 1) {
      throw StateError('network down');
    }
    return items;
  }

  @override
  Future<WardrobeItem?> getById(String id) async => null;

  @override
  Future<void> save(WardrobeItem item) async {}

  @override
  Future<void> delete(String id) async {}
}

void main() {
  testWidgets('shows a loading indicator while items are being loaded', (
    tester,
  ) async {
    final completer = Completer<List<WardrobeItem>>();
    final repository = PendingWardrobeRepository(completer.future);

    await tester.pumpWidget(wrap(repository));
    await tester.pump();

    expect(find.byKey(const Key('wardrobe-loading')), findsOneWidget);

    completer.complete(const <WardrobeItem>[]);
    await tester.pumpAndSettle();
  });

  testWidgets('shows the empty state when there are no items', (tester) async {
    await tester.pumpWidget(wrap(InMemoryWardrobeRepository()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-empty')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-list')), findsNothing);
  });

  testWidgets('renders saved items with category and color', (tester) async {
    final repository = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[
        buildItem(id: 'item-1', name: 'Белая рубашка'),
        buildItem(
          id: 'item-2',
          name: 'Синие джинсы',
          category: ItemCategory.bottom,
          colors: const <String>['#2B4C7E'],
        ),
      ],
    );

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-list')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-item-item-1')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-item-item-2')), findsOneWidget);
    expect(find.text('Белая рубашка'), findsOneWidget);
    expect(find.text('Синие джинсы'), findsOneWidget);

    await tester.tap(find.byKey(const Key('wardrobe-item-item-1')));
    await tester.pumpAndSettle();
    expect(find.text('Верх'), findsOneWidget);
    expect(find.text('#FFFFFF'), findsOneWidget);
    await tester.tap(find.byKey(const Key('wardrobe-details-close')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-item-item-2')));
    await tester.pumpAndSettle();
    expect(find.text('Низ'), findsOneWidget);
    expect(find.text('#2B4C7E'), findsOneWidget);
  });

  testWidgets('shows an error with retry when loading fails', (tester) async {
    final repository = FlakyWardrobeRepository(<WardrobeItem>[buildItem()]);

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-error')), findsOneWidget);

    await tester.tap(find.byKey(const Key('wardrobe-retry')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-error')), findsNothing);
    expect(find.byKey(const Key('wardrobe-list')), findsOneWidget);
  });

  testWidgets('tapping the add button opens the add item sheet', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(InMemoryWardrobeRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('add-item-name')), findsOneWidget);
    expect(find.byKey(const Key('add-item-category')), findsOneWidget);
    expect(find.byKey(const Key('add-item-color')), findsOneWidget);
    expect(find.byKey(const Key('add-item-save')), findsOneWidget);
    expect(find.byKey(const Key('add-item-cancel')), findsOneWidget);
  });

  testWidgets('adding a valid item saves it and shows it in the list', (
    tester,
  ) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(
      wrap(repository, photoPicker: () async => '/photos/item.jpg'),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-photo')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('add-item-name')), 'Джинсы');
    await tester.tap(find.byKey(const Key('add-item-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Низ').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pumpAndSettle();

    final saved = await repository.getAll();
    expect(saved, hasLength(1));
    expect(saved.single.name, 'Джинсы');
    expect(saved.single.category, ItemCategory.bottom);
    expect(saved.single.colors, <String>['#1C1B1A']);
    expect(saved.single.photoPath, '/photos/item.jpg');

    expect(find.byKey(const Key('add-item-name')), findsNothing);
    expect(find.byKey(const Key('wardrobe-list')), findsOneWidget);
    expect(find.text('Джинсы'), findsOneWidget);
  });

  testWidgets('a blank name does not save and keeps the sheet open', (
    tester,
  ) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('add-item-name')), '   ');
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pump();

    expect(await repository.getAll(), isEmpty);
    expect(find.byKey(const Key('add-item-name')), findsOneWidget);
    expect(find.text('Укажите название'), findsOneWidget);
  });

  testWidgets('an invalid color shows a friendly error and does not save', (
    tester,
  ) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('add-item-name')), 'Платье');
    await tester.enterText(find.byKey(const Key('add-item-color')), 'red');
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pump();

    expect(await repository.getAll(), isEmpty);
    expect(find.byKey(const Key('add-item-name')), findsOneWidget);
    expect(find.text('Формат: #RRGGBB'), findsOneWidget);
  });

  testWidgets('delete confirmation is a glass dialog', (tester) async {
    final repository = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[buildItem()],
    );

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-item-item-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wardrobe-delete-item-1')));
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    expect(dialog, findsOneWidget);
    expect(
      tester.widget<AlertDialog>(dialog).backgroundColor,
      Colors.transparent,
    );
    expect(
      find.ancestor(of: dialog, matching: find.byType(BackdropFilter)),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);
  });
}
