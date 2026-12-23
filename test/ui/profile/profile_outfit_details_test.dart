import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/profile/profile_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Outfit _outfit({String id = 'outfit-1', String name = 'Летняя прогулка'}) {
  return Outfit(
    id: id,
    name: name,
    itemIds: const <String>['item-1', 'item-2'],
    context: const OutfitContext(
      season: Season.summer,
      weather: Weather.sunny,
      dayPart: DayPart.day,
      occasion: Occasion.everyday,
    ),
    createdAt: DateTime(2026, 12, 14, 9, 30),
  );
}

InMemoryWardrobeRepository _wardrobe() {
  return InMemoryWardrobeRepository(
    initialItems: <WardrobeItem>[
      WardrobeItem(
        id: 'item-1',
        name: 'Белая рубашка',
        category: ItemCategory.top,
        colors: const <String>['#FFFFFF'],
        seasons: Season.values.toSet(),
        formality: Formality.casual,
        pattern: Pattern.solid,
        createdAt: DateTime.utc(2026, 12, 10),
      ),
      WardrobeItem(
        id: 'item-2',
        name: 'Синие джинсы',
        category: ItemCategory.bottom,
        colors: const <String>['#2B4C7E'],
        seasons: Season.values.toSet(),
        formality: Formality.casual,
        pattern: Pattern.solid,
        createdAt: DateTime.utc(2026, 12, 10),
      ),
    ],
  );
}

Widget _wrap(
  LibraryRepository library, {
  OutfitRepository? outfits,
  WardrobeRepository? wardrobe,
  Size size = const Size(800, 1000),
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
    home: ProfileScreen(library: library, outfits: outfits, wardrobe: wardrobe),
  );
}

void main() {
  testWidgets('history card opens details with context and item names', (
    tester,
  ) async {
    final library = InMemoryLibraryRepository(
      initialHistory: <HistoryEntry>[
        HistoryEntry(outfit: _outfit(), shownAt: DateTime(2026, 12, 20, 18, 5)),
      ],
    );
    await tester.pumpWidget(_wrap(library, wardrobe: _wardrobe()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('История'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('history-item-outfit-1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('outfit-details')), findsOneWidget);
    expect(find.text('Вещи в образе'), findsOneWidget);
    expect(find.text('Белая рубашка'), findsOneWidget);
    expect(find.text('Синие джинсы'), findsOneWidget);
    expect(find.text('Лето'), findsOneWidget);
    expect(find.text('Солнечно'), findsOneWidget);
    expect(find.text('День'), findsOneWidget);
    expect(find.text('Повседневный'), findsOneWidget);
    expect(find.text('20.12.2026 18:05'), findsWidgets);
  });

  testWidgets('saved outfit card opens details with its items', (tester) async {
    final outfits = InMemoryOutfitRepository(
      initialOutfits: <Outfit>[_outfit(id: 'outfit-2', name: 'Офисный образ')],
    );
    await tester.pumpWidget(
      _wrap(
        InMemoryLibraryRepository(),
        outfits: outfits,
        wardrobe: _wardrobe(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Образы'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('outfit-item-outfit-2')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('outfit-details')), findsOneWidget);
    expect(find.text('Офисный образ'), findsWidgets);
    expect(find.text('Вещи в образе'), findsOneWidget);
    expect(find.text('Белая рубашка'), findsOneWidget);
    expect(find.text('Синие джинсы'), findsOneWidget);
  });

  testWidgets('favorite card is clickable and shows details', (tester) async {
    final library = InMemoryLibraryRepository(
      initialFavorites: <Outfit>[
        _outfit(id: 'favorite-1', name: 'Любимый образ'),
      ],
    );
    await tester.pumpWidget(_wrap(library, wardrobe: _wardrobe()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('favorite-item-favorite-1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('outfit-details')), findsOneWidget);
    expect(find.text('Любимый образ'), findsWidgets);
    expect(find.text('Белая рубашка'), findsOneWidget);
  });

  testWidgets('history details fit a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final library = InMemoryLibraryRepository(
      initialHistory: <HistoryEntry>[
        HistoryEntry(outfit: _outfit(), shownAt: DateTime(2026, 12, 20, 18, 5)),
      ],
    );
    await tester.pumpWidget(
      _wrap(
        library,
        wardrobe: _wardrobe(),
        size: const Size(320, 640),
        textScaler: const TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('История'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('history-item-outfit-1')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('outfit-details')), findsOneWidget);
    expect(find.byKey(const Key('outfit-details-close')), findsOneWidget);
  });
}
