import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/data/local/photo_storage.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _RecordingPhotoStorage implements PhotoStorage, PhotoStorageDeleter {
  final List<String> deleted = <String>[];

  @override
  Future<String> persist(String sourcePath) async => sourcePath;

  @override
  Future<void> delete(String path) async {
    deleted.add(path);
  }
}

WardrobeItem _item(String id, String photoPath) => WardrobeItem(
  id: id,
  name: id,
  category: ItemCategory.top,
  colors: const <String>['#000000'],
  seasons: Season.values.toSet(),
  formality: Formality.casual,
  pattern: Pattern.solid,
  photoPath: photoPath,
  createdAt: DateTime.utc(2026, 12, 14),
);

Outfit _favoriteOutfit(String photoPath) => Outfit(
  id: 'fav-look',
  name: 'Избранный образ',
  itemIds: const <String>['one'],
  context: const OutfitContext(),
  createdAt: DateTime.utc(2026, 12, 20),
  favorite: true,
  photoPath: photoPath,
);

Outfit _historyOutfit(String photoPath) => Outfit(
  id: 'history-look',
  name: 'Образ из истории',
  itemIds: const <String>['one'],
  context: const OutfitContext(),
  createdAt: DateTime.utc(2026, 12, 21),
  photoPath: photoPath,
);

Widget _wrap(
  WardrobeRepository repository,
  PhotoStorage photoStorage,
  LibraryRepository? library,
) => MaterialApp(
  theme: AppTheme.light(),
  home: WardrobeScreen(
    repository: repository,
    photoStorage: photoStorage,
    library: library,
  ),
);

Future<void> _deleteItem(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(Key('wardrobe-item-$id')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('wardrobe-delete-$id')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('wardrobe-delete-confirm')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('keeps a photo that a favorite look still uses', (
    tester,
  ) async {
    const photo = '/durable/favorite.jpg';
    final repository = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[_item('one', photo)],
    );
    final storage = _RecordingPhotoStorage();
    final library = InMemoryLibraryRepository();
    await library.addFavorite(_favoriteOutfit(photo));
    await tester.pumpWidget(_wrap(repository, storage, library));
    await tester.pumpAndSettle();

    await _deleteItem(tester, 'one');

    expect(storage.deleted, isEmpty);
  });

  testWidgets('keeps a photo that a history entry still uses', (
    tester,
  ) async {
    const photo = '/durable/history.jpg';
    final repository = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[_item('one', photo)],
    );
    final storage = _RecordingPhotoStorage();
    final library = InMemoryLibraryRepository();
    await library.addToHistory(
      _historyOutfit(photo),
      DateTime.utc(2026, 12, 21, 8),
    );
    await tester.pumpWidget(_wrap(repository, storage, library));
    await tester.pumpAndSettle();

    await _deleteItem(tester, 'one');

    expect(storage.deleted, isEmpty);
  });

  testWidgets('deletes the photo when favorites and history do not use it', (
    tester,
  ) async {
    const photo = '/durable/unused.jpg';
    final repository = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[_item('one', photo)],
    );
    final storage = _RecordingPhotoStorage();
    final library = InMemoryLibraryRepository();
    await library.addFavorite(_favoriteOutfit('/durable/other.jpg'));
    await library.addToHistory(
      _historyOutfit('/durable/other.jpg'),
      DateTime.utc(2026, 12, 21, 8),
    );
    await tester.pumpWidget(_wrap(repository, storage, library));
    await tester.pumpAndSettle();

    await _deleteItem(tester, 'one');

    expect(storage.deleted, <String>[photo]);
  });
}
