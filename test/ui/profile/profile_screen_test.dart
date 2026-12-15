import 'dart:async';

import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/profile/profile_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Outfit buildOutfit({
  String id = 'outfit-1',
  String name = 'Летняя прогулка',
  DateTime? createdAt,
}) {
  return Outfit(
    id: id,
    name: name,
    itemIds: const <String>['item-1', 'item-2'],
    context: const OutfitContext(
      season: Season.summer,
      weather: Weather.sunny,
      dayPart: DayPart.day,
    ),
    createdAt: createdAt ?? DateTime(2026, 12, 14, 9, 30),
  );
}

Widget wrap(LibraryRepository library) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: ProfileScreen(library: library),
  );
}

/// Repository whose favorites request stays pending until completed.
class PendingLibraryRepository implements LibraryRepository {
  PendingLibraryRepository(this.favoritesFuture);

  final Future<List<Outfit>> favoritesFuture;

  @override
  Future<List<Outfit>> getFavorites() => favoritesFuture;

  @override
  Future<bool> isFavorite(String outfitId) async => false;

  @override
  Future<void> addFavorite(Outfit outfit) async {}

  @override
  Future<void> removeFavorite(String outfitId) async {}

  @override
  Future<List<HistoryEntry>> getHistory() async => const <HistoryEntry>[];

  @override
  Future<void> addToHistory(Outfit outfit, DateTime shownAt) async {}

  @override
  Future<void> clearHistory() async {}
}

/// Fails the first favorites request, then returns an empty list.
class FlakyLibraryRepository implements LibraryRepository {
  int calls = 0;

  @override
  Future<List<Outfit>> getFavorites() async {
    calls += 1;
    if (calls == 1) {
      throw StateError('network down');
    }
    return const <Outfit>[];
  }

  @override
  Future<bool> isFavorite(String outfitId) async => false;

  @override
  Future<void> addFavorite(Outfit outfit) async {}

  @override
  Future<void> removeFavorite(String outfitId) async {}

  @override
  Future<List<HistoryEntry>> getHistory() async => const <HistoryEntry>[];

  @override
  Future<void> addToHistory(Outfit outfit, DateTime shownAt) async {}

  @override
  Future<void> clearHistory() async {}
}

void main() {
  testWidgets('shows a loading indicator while data is loading',
      (tester) async {
    final completer = Completer<List<Outfit>>();
    final repository = PendingLibraryRepository(completer.future);

    await tester.pumpWidget(wrap(repository));
    await tester.pump();

    expect(find.byKey(const Key('profile-loading')), findsOneWidget);

    completer.complete(const <Outfit>[]);
    await tester.pumpAndSettle();
  });

  testWidgets('shows empty states for favorites and history', (tester) async {
    await tester.pumpWidget(wrap(InMemoryLibraryRepository()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('favorites-empty')), findsOneWidget);

    await tester.tap(find.text('История'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('history-empty')), findsOneWidget);
  });

  testWidgets('renders favorite outfits with name and date', (tester) async {
    final repository = InMemoryLibraryRepository(
      initialFavorites: <Outfit>[
        buildOutfit(
          id: 'outfit-1',
          name: 'Летняя прогулка',
          createdAt: DateTime(2026, 12, 14, 9, 30),
        ),
        buildOutfit(
          id: 'outfit-2',
          name: 'Деловой образ',
          createdAt: DateTime(2026, 12, 15, 10, 0),
        ),
      ],
    );

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('favorite-item-outfit-1')), findsOneWidget);
    expect(find.byKey(const Key('favorite-item-outfit-2')), findsOneWidget);
    expect(find.text('Летняя прогулка'), findsOneWidget);
    expect(find.text('Деловой образ'), findsOneWidget);
    expect(find.text('14.12.2026'), findsOneWidget);
    expect(find.text('15.12.2026'), findsOneWidget);
    expect(
      find.byKey(const Key('favorite-remove-outfit-1')),
      findsOneWidget,
    );
  });

  testWidgets('removes a favorite and refreshes the list', (tester) async {
    final repository = InMemoryLibraryRepository(
      initialFavorites: <Outfit>[buildOutfit(id: 'outfit-1')],
    );

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('favorite-item-outfit-1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('favorite-remove-outfit-1')));
    await tester.pumpAndSettle();

    expect(await repository.isFavorite('outfit-1'), isFalse);
    expect(find.byKey(const Key('favorite-item-outfit-1')), findsNothing);
    expect(find.byKey(const Key('favorites-empty')), findsOneWidget);
  });

  testWidgets('renders history with a formatted date and clears it',
      (tester) async {
    final repository = InMemoryLibraryRepository(
      initialHistory: <HistoryEntry>[
        HistoryEntry(
          outfit: buildOutfit(id: 'outfit-1', name: 'Летняя прогулка'),
          shownAt: DateTime(2026, 12, 20, 18, 5),
        ),
      ],
    );

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('История'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('history-item-outfit-1')), findsOneWidget);
    expect(find.text('Летняя прогулка'), findsOneWidget);
    expect(find.text('20.12.2026 18:05'), findsOneWidget);

    await tester.tap(find.byKey(const Key('history-clear')));
    await tester.pumpAndSettle();

    expect(await repository.getHistory(), isEmpty);
    expect(find.byKey(const Key('history-item-outfit-1')), findsNothing);
    expect(find.byKey(const Key('history-empty')), findsOneWidget);
  });

  testWidgets('shows an error with retry when loading fails', (tester) async {
    final repository = FlakyLibraryRepository();

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('profile-error')), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile-retry')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('profile-error')), findsNothing);
    expect(find.byKey(const Key('favorites-empty')), findsOneWidget);
  });
}
