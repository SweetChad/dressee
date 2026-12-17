import 'dart:convert';

import 'package:dressee/data/local/backup_service.dart';
import 'package:dressee/data/local/in_memory_local_storage.dart';
import 'package:dressee/data/local/local_storage.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

class TestPhotoBackupCodec implements PhotoBackupCodec {
  final Map<String, String> restored = <String, String>{};

  @override
  Future<String?> encode(String path) async =>
      'data:image/jpeg;base64,ZmFrZQ==';

  @override
  Future<String> restore(String embedded, String oldPath) async =>
      restored.putIfAbsent(oldPath, () => '/restored/${restored.length}.jpg');
}

WardrobeItem buildItem({String? photoPath = '/photos/top.jpg'}) => WardrobeItem(
  id: 'top',
  name: 'Рубашка',
  category: ItemCategory.top,
  colors: const <String>['#FFFFFF'],
  seasons: const <Season>{Season.summer},
  formality: Formality.casual,
  pattern: Pattern.solid,
  photoPath: photoPath,
  createdAt: DateTime.utc(2026, 1, 2),
  tags: const <String>['любимое'],
);

Outfit buildOutfit({String? photoPath = '/photos/look.jpg'}) => Outfit(
  id: 'look',
  name: 'Образ',
  itemIds: const <String>['top'],
  context: const OutfitContext(),
  createdAt: DateTime.utc(2026, 1, 3),
  photoPath: photoPath,
);

void main() {
  late InMemoryLocalStorage storage;
  late TestPhotoBackupCodec photos;
  late BackupService service;

  setUp(() {
    storage = InMemoryLocalStorage();
    photos = TestPhotoBackupCodec();
    service = BackupService(storage: storage, photos: photos);
  });

  test('exports all local data and embeds referenced photos', () async {
    await storage.write(
      LocalBackupKeys.wardrobe,
      jsonEncode(<dynamic>[buildItem().toJson()]),
    );
    await storage.write(
      LocalBackupKeys.outfits,
      jsonEncode(<dynamic>[buildOutfit().toJson()]),
    );
    await storage.write(
      LocalBackupKeys.library,
      jsonEncode(<String, dynamic>{
        'favorites': <dynamic>[buildOutfit().toJson()],
        'history': <dynamic>[
          <String, dynamic>{
            'outfit': buildOutfit().toJson(),
            'shownAt': '2026-01-04T00:00:00.000Z',
          },
        ],
      }),
    );
    await storage.write(LocalBackupKeys.preferences, '[]');

    final decoded = jsonDecode(await service.exportJson()) as Map;
    expect(decoded['format'], BackupService.formatName);
    expect(decoded['version'], BackupService.currentVersion);
    expect(decoded['wardrobe'], hasLength(1));
    expect(decoded['outfits'], hasLength(1));
    expect(decoded['favorites'], hasLength(1));
    expect(decoded['history'], hasLength(1));
    expect(
      (decoded['photos'] as Map).keys,
      containsAll(<String>['/photos/top.jpg', '/photos/look.jpg']),
    );
  });

  test(
    'imports a complete backup, replacing previous data and restoring photos',
    () async {
      await storage.write(LocalBackupKeys.wardrobe, '[{"old":true}]');
      await storage.write(LocalBackupKeys.outfits, '[]');
      await storage.write(
        LocalBackupKeys.library,
        '{"favorites":[],"history":[]}',
      );
      await storage.write(LocalBackupKeys.preferences, '[]');

      final sourceStorage = InMemoryLocalStorage();
      await sourceStorage.write(
        LocalBackupKeys.wardrobe,
        jsonEncode(<dynamic>[buildItem().toJson()]),
      );
      await sourceStorage.write(
        LocalBackupKeys.outfits,
        jsonEncode(<dynamic>[buildOutfit().toJson()]),
      );
      await sourceStorage.write(
        LocalBackupKeys.library,
        '{"favorites":[],"history":[]}',
      );
      await sourceStorage.write(LocalBackupKeys.preferences, '[]');
      final archive = await BackupService(
        storage: sourceStorage,
        photos: photos,
      ).exportJson();

      final result = await service.importJson(archive);
      expect(result.wardrobeCount, 1);
      expect(result.outfitCount, 1);
      final items =
          jsonDecode((await storage.read(LocalBackupKeys.wardrobe))!) as List;
      final restoredItem = WardrobeItem.fromJson(
        Map<String, dynamic>.from(items.single as Map),
      );
      expect(restoredItem.photoPath, '/restored/0.jpg');
      expect(photos.restored, contains('/photos/top.jpg'));
    },
  );

  test('rejects malformed backups without changing local data', () async {
    await storage.write(LocalBackupKeys.wardrobe, 'keep-me');
    for (final invalid in <String>[
      'not json',
      '{"format":"other","version":1}',
      '{"format":"dressee-backup","version":999}',
      '{"format":"dressee-backup","version":1,"wardrobe":[{}]}',
    ]) {
      await expectLater(service.importJson(invalid), throwsFormatException);
      expect(await storage.read(LocalBackupKeys.wardrobe), 'keep-me');
    }
  });

  test(
    'restores previous keys when storage write fails during import',
    () async {
      final failing = _FailOnceStorage();
      await failing.write(LocalBackupKeys.wardrobe, 'old wardrobe');
      await failing.write(LocalBackupKeys.outfits, 'old outfits');
      await failing.write(LocalBackupKeys.library, 'old library');
      await failing.write(LocalBackupKeys.preferences, 'old preferences');
      final sourceStorage = InMemoryLocalStorage();
      await sourceStorage.write(LocalBackupKeys.wardrobe, '[]');
      await sourceStorage.write(LocalBackupKeys.outfits, '[]');
      await sourceStorage.write(
        LocalBackupKeys.library,
        '{"favorites":[],"history":[]}',
      );
      await sourceStorage.write(LocalBackupKeys.preferences, '[]');
      final archive = await BackupService(
        storage: sourceStorage,
        photos: photos,
      ).exportJson();
      failing.failNextWrite = true;

      await expectLater(
        BackupService(storage: failing, photos: photos).importJson(archive),
        throwsStateError,
      );
      expect(await failing.read(LocalBackupKeys.wardrobe), 'old wardrobe');
      expect(await failing.read(LocalBackupKeys.outfits), 'old outfits');
      expect(await failing.read(LocalBackupKeys.library), 'old library');
      expect(
        await failing.read(LocalBackupKeys.preferences),
        'old preferences',
      );
    },
  );
}

class _FailOnceStorage implements LocalStorage {
  final Map<String, String> values = <String, String>{};
  bool failNextWrite = false;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    if (failNextWrite) {
      failNextWrite = false;
      throw StateError('write failed');
    }
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}
