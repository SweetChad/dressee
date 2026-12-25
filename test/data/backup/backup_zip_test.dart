import 'dart:convert';
import 'dart:typed_data';

import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

class _PhotoCodec implements PhotoBackupCodec {
  _PhotoCodec({this.restoring = false});

  final bool restoring;
  final List<String> restored = <String>[];

  @override
  Future<String?> encode(String path) async =>
      'data:image/jpeg;base64,${base64Encode(utf8.encode('bytes:$path'))}';

  @override
  Future<String> restore(String embedded, String oldPath) async {
    restored.add(oldPath);
    return '/restored/$oldPath';
  }
}

class _SelectivePhotoCodec implements PhotoBackupCodec {
  _SelectivePhotoCodec({this.throwing = false});

  final bool throwing;
  final List<String> restored = <String>[];

  @override
  Future<String?> encode(String path) async {
    if (path == '/photos/missing.jpg') {
      if (throwing) {
        throw StateError('disk error');
      }
      return null;
    }
    return 'data:image/jpeg;base64,${base64Encode(utf8.encode('bytes:$path'))}';
  }

  @override
  Future<String> restore(String embedded, String oldPath) async {
    restored.add(oldPath);
    return '/restored/$oldPath';
  }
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
  createdAt: DateTime.utc(2026, 1, 2),
);

Outfit _outfit() => Outfit(
  id: 'outfit-1',
  name: 'Летний образ',
  itemIds: const <String>['item-1'],
  context: const OutfitContext(
    season: Season.summer,
    weather: Weather.sunny,
    dayPart: DayPart.day,
  ),
  photoPath: '/photos/look.jpg',
  createdAt: DateTime.utc(2026, 1, 2),
);

Future<InMemoryLocalStorage> _seededStorage() async {
  final storage = InMemoryLocalStorage();
  await LocalWardrobeRepository(storage: storage).save(
    _item('item-1', '/photos/top.jpg'),
  );
  await LocalOutfitRepository(storage: storage).save(_outfit());
  final library = LocalLibraryRepository(storage: storage);
  await library.addFavorite(_outfit());
  await library.addToHistory(_outfit(), DateTime.utc(2026, 1, 3));
  return storage;
}

Future<Uint8List> _collect(Stream<List<int>> stream) async {
  final builder = BytesBuilder(copy: false);
  await for (final chunk in stream) {
    builder.add(chunk);
  }
  return builder.takeBytes();
}

void main() {
  test('exportArchive streams a zip with manifest, data and separate photos',
      () async {
    final storage = await _seededStorage();
    final service = BackupService(storage: storage, photos: _PhotoCodec());

    final export = await service.exportArchive();
    final bytes = await _collect(export.bytes);

    expect(export.skippedPhotos, isEmpty);
    expect(bytes.sublist(0, 4), <int>[0x50, 0x4b, 0x03, 0x04]);
    final raw = latin1.decode(bytes);
    expect(raw, contains('manifest.json'));
    expect(raw, contains('data.json'));
    expect(raw, contains('photos/0001.jpg'));
    expect(raw, contains('photos/0002.jpg'));
    // Photos are binary entries, not base64 data URLs inside JSON.
    expect(raw, isNot(contains('data:image')));
  });

  test('imports a zip archive and restores each photo once', () async {
    final source = await _seededStorage();
    final export = await BackupService(
      storage: source,
      photos: _PhotoCodec(),
    ).exportArchive();
    final bytes = await _collect(export.bytes);

    final target = InMemoryLocalStorage();
    final codec = _PhotoCodec(restoring: true);
    final result = await BackupService(
      storage: target,
      photos: codec,
    ).importArchive(bytes);

    expect(result.wardrobeCount, 1);
    expect(result.outfitCount, 1);
    expect(result.favoriteCount, 1);
    expect(result.historyCount, 1);
    expect(codec.restored.toSet(), <String>{
      '/photos/top.jpg',
      '/photos/look.jpg',
    });
    final items = await LocalWardrobeRepository(storage: target).getAll();
    expect(items.single.photoPath, '/restored//photos/top.jpg');
  });

  test('zip export skips an unavailable photo and the partial archive imports',
      () async {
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
    final service = BackupService(
      storage: storage,
      photos: _SelectivePhotoCodec(),
    );

    final export = await service.exportArchive();
    final bytes = await _collect(export.bytes);

    expect(export.skippedPhotos, <String>['/photos/missing.jpg']);
    expect(latin1.decode(bytes), contains('skippedPhotos'));

    final target = InMemoryLocalStorage();
    final codec = _SelectivePhotoCodec();
    final result = await BackupService(
      storage: target,
      photos: codec,
    ).importArchive(bytes);

    expect(result.wardrobeCount, 2);
    expect(codec.restored, <String>['/photos/good.jpg']);
    final items = await LocalWardrobeRepository(storage: target).getAll();
    expect(
      items.map((item) => item.photoPath).toSet(),
      <String>{'/restored//photos/good.jpg', '/photos/missing.jpg'},
    );
  });

  test('zip export skips a photo whose codec throws', () async {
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
    final service = BackupService(
      storage: storage,
      photos: _SelectivePhotoCodec(throwing: true),
    );

    final export = await service.exportArchive();
    final bytes = await _collect(export.bytes);

    expect(export.skippedPhotos, <String>['/photos/missing.jpg']);
    expect(latin1.decode(bytes), contains('photos/0001.jpg'));
  });

  test('legacy compact JSON archives stay importable through importArchive',
      () async {
    final source = await _seededStorage();
    final legacy = await BackupService(
      storage: source,
      photos: _PhotoCodec(),
    ).exportV2Json();

    final target = InMemoryLocalStorage();
    final result = await BackupService(
      storage: target,
      photos: _PhotoCodec(restoring: true),
    ).importArchive(Uint8List.fromList(utf8.encode(legacy)));

    expect(result.wardrobeCount, 1);
    expect(result.outfitCount, 1);
  });

  test('rejects corrupted bytes as not a backup', () async {
    final service = BackupService(
      storage: InMemoryLocalStorage(),
      photos: _PhotoCodec(),
    );

    expect(
      () => service.validateArchive(Uint8List.fromList(<int>[1, 2, 3])),
      throwsFormatException,
    );
    await expectLater(
      service.importArchive(Uint8List.fromList(<int>[1, 2, 3])),
      throwsFormatException,
    );
  });
}
