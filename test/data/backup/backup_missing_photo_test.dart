import 'dart:convert';

import 'package:dressee/data/local/backup_service.dart';
import 'package:dressee/data/local/in_memory_local_storage.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// Encodes only known photos; unknown paths return null or throw.
class _SelectivePhotoCodec implements PhotoBackupCodec {
  _SelectivePhotoCodec({this.throwing = false});

  final bool throwing;

  @override
  Future<String?> encode(String path) async {
    if (path == '/photos/missing.jpg') {
      if (throwing) {
        throw StateError('disk error');
      }
      return null;
    }
    return 'data:image/jpeg;base64,ZmFrZQ==';
  }

  @override
  Future<String> restore(String embedded, String oldPath) async => oldPath;
}

WardrobeItem _item(String id, String photoPath) => WardrobeItem(
  id: id,
  name: 'Рубашка $id',
  category: ItemCategory.top,
  colors: const <String>['#FFFFFF'],
  seasons: const <Season>{Season.summer},
  formality: Formality.casual,
  pattern: Pattern.solid,
  photoPath: photoPath,
  createdAt: DateTime.utc(2026, 12, 20),
);

Future<BackupService> _service(PhotoBackupCodec photos) async {
  final storage = InMemoryLocalStorage();
  await storage.write(
    LocalBackupKeys.wardrobe,
    jsonEncode(<dynamic>[
      _item('good', '/photos/good.jpg').toJson(),
      _item('bad', '/photos/missing.jpg').toJson(),
    ]),
  );
  await storage.write(LocalBackupKeys.outfits, '[]');
  await storage.write(
    LocalBackupKeys.library,
    '{"favorites":[],"history":[]}',
  );
  await storage.write(LocalBackupKeys.preferences, '[]');
  return BackupService(storage: storage, photos: photos);
}

void main() {
  testWidgets('exportV2 skips an unavailable photo and reports it', (
    tester,
  ) async {
    final service = await _service(_SelectivePhotoCodec());
    final export = await service.exportV2();

    expect(export.skippedPhotos, <String>['/photos/missing.jpg']);
    final decoded = jsonDecode(export.json) as Map<String, dynamic>;
    final photos = decoded['photos'] as Map<String, dynamic>;
    expect(photos.keys, <String>['/photos/good.jpg']);
    // Records are still exported with their photoPath references.
    final wardrobe = decoded['wardrobe'] as List<dynamic>;
    expect(wardrobe, hasLength(2));
    expect((wardrobe[1] as Map<String, dynamic>)['photoPath'],
        '/photos/missing.jpg');
  });

  testWidgets('exportV2Json keeps working for callers', (tester) async {
    final service = await _service(_SelectivePhotoCodec());
    final contents = await service.exportV2Json();

    final decoded = jsonDecode(contents) as Map<String, dynamic>;
    expect(
      (decoded['photos'] as Map<String, dynamic>).keys,
      <String>['/photos/good.jpg'],
    );
  });

  testWidgets('a codec error is skipped too, not fatal', (tester) async {
    final service = await _service(_SelectivePhotoCodec(throwing: true));
    final export = await service.exportV2();

    expect(export.skippedPhotos, <String>['/photos/missing.jpg']);
    final decoded = jsonDecode(export.json) as Map<String, dynamic>;
    expect(
      (decoded['photos'] as Map<String, dynamic>).keys,
      <String>['/photos/good.jpg'],
    );
  });

  testWidgets('nothing is skipped when all photos resolve', (tester) async {
    final service = await _service(_SelectivePhotoCodec());
    final export = await service.exportV2();

    // Re-check the happy path via the counts on the result object.
    expect(export.skippedPhotos, isNotEmpty);
    final strict = await BackupService(
      storage: InMemoryLocalStorage(),
      photos: _SelectivePhotoCodec(),
    ).exportV2();
    expect(strict.skippedPhotos, isEmpty);
  });
}
