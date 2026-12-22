import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/profile/profile_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Outfit _outfit(String id) => Outfit(
  id: id,
  name: 'Образ',
  itemIds: const <String>['item-1'],
  context: const OutfitContext(),
  createdAt: DateTime.utc(2026, 12, 14),
);

class _FailingLibraryRepository implements LibraryRepository {
  _FailingLibraryRepository({
    List<Outfit> favorites = const <Outfit>[],
    List<HistoryEntry> history = const <HistoryEntry>[],
  }) : _favorites = List<Outfit>.of(favorites),
       _history = List<HistoryEntry>.of(history);

  final List<Outfit> _favorites;
  final List<HistoryEntry> _history;

  @override
  Future<List<Outfit>> getFavorites() async => _favorites;

  @override
  Future<bool> isFavorite(String outfitId) async =>
      _favorites.any((outfit) => outfit.id == outfitId);

  @override
  Future<void> addFavorite(Outfit outfit) async {
    throw StateError('write failed');
  }

  @override
  Future<void> removeFavorite(String outfitId) async {
    throw StateError('write failed');
  }

  @override
  Future<List<HistoryEntry>> getHistory() async => _history;

  @override
  Future<void> addToHistory(Outfit outfit, DateTime shownAt) async {
    throw StateError('write failed');
  }

  @override
  Future<void> clearHistory() async {
    throw StateError('write failed');
  }
}

Widget _wrap(LibraryRepository repository) => MaterialApp(
  theme: AppTheme.light(),
  home: ProfileScreen(library: repository),
);

void main() {
  testWidgets('failed favorite removal shows an error and keeps the item', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(_FailingLibraryRepository(favorites: [_outfit('outfit-1')])),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('favorite-remove-outfit-1')));
    await tester.pumpAndSettle();

    expect(find.text('Не удалось удалить из избранного'), findsOneWidget);
    expect(find.byKey(const Key('favorite-item-outfit-1')), findsOneWidget);
  });

  testWidgets('failed history clear shows an error and keeps history', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        _FailingLibraryRepository(
          history: [
            HistoryEntry(
              outfit: _outfit('outfit-1'),
              shownAt: DateTime.utc(2026, 12, 20),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('История'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('history-clear')));
    await tester.pumpAndSettle();

    expect(find.text('Не удалось очистить историю'), findsOneWidget);
    expect(find.byKey(const Key('history-item-outfit-1')), findsOneWidget);
  });
}
