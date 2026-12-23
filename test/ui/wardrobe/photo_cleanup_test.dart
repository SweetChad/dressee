import 'package:dressee/data/data.dart';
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

Widget _wrap(WardrobeRepository repository, PhotoStorage photoStorage) =>
    MaterialApp(
      theme: AppTheme.light(),
      home: WardrobeScreen(repository: repository, photoStorage: photoStorage),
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
  testWidgets('keeps a shared photo while another item still uses it', (
    tester,
  ) async {
    const shared = '/durable/shared.jpg';
    final repository = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[_item('one', shared), _item('two', shared)],
    );
    final storage = _RecordingPhotoStorage();
    await tester.pumpWidget(_wrap(repository, storage));
    await tester.pumpAndSettle();

    await _deleteItem(tester, 'one');

    expect(storage.deleted, isEmpty);
    expect(find.byKey(const Key('wardrobe-item-two')), findsOneWidget);

    await _deleteItem(tester, 'two');

    expect(storage.deleted, <String>[shared]);
  });

  testWidgets('deletes the photo of a removed item', (tester) async {
    const photo = '/durable/unique.jpg';
    final repository = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[_item('one', photo)],
    );
    final storage = _RecordingPhotoStorage();
    await tester.pumpWidget(_wrap(repository, storage));
    await tester.pumpAndSettle();

    await _deleteItem(tester, 'one');

    expect(storage.deleted, <String>[photo]);
    expect(find.byKey(const Key('wardrobe-empty')), findsOneWidget);
  });
}
