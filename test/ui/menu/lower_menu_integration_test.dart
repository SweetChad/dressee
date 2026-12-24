import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _CountingWardrobeRepository implements WardrobeRepository {
  final InMemoryWardrobeRepository _inner = InMemoryWardrobeRepository();
  int getAllCalls = 0;

  @override
  Future<List<WardrobeItem>> getAll() {
    getAllCalls += 1;
    return _inner.getAll();
  }

  @override
  Future<WardrobeItem?> getById(String id) => _inner.getById(id);

  @override
  Future<void> save(WardrobeItem item) => _inner.save(item);

  @override
  Future<void> delete(String id) => _inner.delete(id);
}

Future<_CountingWardrobeRepository> _pumpApp(WidgetTester tester) async {
  final wardrobe = _CountingWardrobeRepository();
  await tester.pumpWidget(
    DresseeApp(
      wardrobe: wardrobe,
      outfits: InMemoryOutfitRepository(),
      library: InMemoryLibraryRepository(),
    ),
  );
  await tester.pumpAndSettle();
  return wardrobe;
}

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('lower-menu-button')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('root shell replaces the local add FAB and adds an item', (
    tester,
  ) async {
    await _pumpApp(tester);

    expect(find.byKey(const Key('lower-menu-button')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-add-button')), findsNothing);

    await _openMenu(tester);
    await tester.tap(find.byKey(const Key('lower-menu-action-add-item')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('add-item-name')), findsOneWidget);
    expect(find.byKey(const Key('lower-menu-panel')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quick actions switch tabs, refresh looks and back closes menu', (
    tester,
  ) async {
    final wardrobe = await _pumpApp(tester);

    await _openMenu(tester);
    await tester.tap(find.byKey(const Key('lower-menu-action-evaluate-look')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('evaluation-screen')), findsOneWidget);

    final callsBeforeRefresh = wardrobe.getAllCalls;
    await _openMenu(tester);
    await tester.tap(find.byKey(const Key('lower-menu-action-refresh-looks')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('looks-empty')), findsOneWidget);
    expect(wardrobe.getAllCalls, greaterThan(callsBeforeRefresh));

    await _openMenu(tester);
    await tester.tap(find.byKey(const Key('lower-menu-action-backup')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('backup-menu')), findsOneWidget);

    await _openMenu(tester);
    expect(find.byKey(const Key('lower-menu-panel')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lower-menu-panel')), findsNothing);
    expect(find.byKey(const Key('backup-menu')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
