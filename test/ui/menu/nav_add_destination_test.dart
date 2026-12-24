import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(
    DresseeApp(
      wardrobe: InMemoryWardrobeRepository(),
      outfits: InMemoryOutfitRepository(),
      library: InMemoryLibraryRepository(),
    ),
  );
  await tester.pumpAndSettle();
}

NavigationBar _bar(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar));

void main() {
  testWidgets('add button is the fifth and last bottom bar destination', (
    tester,
  ) async {
    await _pumpApp(tester);

    final destinations = _bar(tester).destinations;
    expect(destinations, hasLength(5));
    expect((destinations.last as NavigationDestination).label, 'Добавить');
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('tapping the add destination toggles the menu, not the tab', (
    tester,
  ) async {
    await _pumpApp(tester);
    final startIndex = _bar(tester).selectedIndex;

    await tester.tap(find.byKey(const Key('lower-menu-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lower-menu-panel')), findsOneWidget);
    expect(_bar(tester).selectedIndex, 4);

    await tester.tap(find.byKey(const Key('lower-menu-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lower-menu-panel')), findsNothing);
    expect(_bar(tester).selectedIndex, startIndex);
  });

  testWidgets('choosing another tab while the menu is open closes it', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.byKey(const Key('lower-menu-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lower-menu-panel')), findsOneWidget);

    await tester.tap(find.text('Профиль'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('lower-menu-panel')), findsNothing);
    expect(_bar(tester).selectedIndex, 3);
  });

  testWidgets('the scrim leaves the bottom bar tappable', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.byKey(const Key('lower-menu-button')));
    await tester.pumpAndSettle();

    final scrim = tester.getRect(find.byKey(const Key('lower-menu-scrim')));
    final bar = tester.getRect(find.byType(NavigationBar));
    expect(scrim.bottom, lessThanOrEqualTo(bar.top + 0.5));
  });
}
