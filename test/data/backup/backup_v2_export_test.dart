import 'dart:convert';

import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

class _PhotoCodec implements PhotoBackupCodec {
  _PhotoCodec({this.restoring = false});

  final bool restoring;
  final List<String> restored = <String>[];

  @override
  Future<String?> encode(String path) async =>
      'data:image/jpeg;base64,${base64Encode(utf8.encode(path))}';

  @override
  Future<String> restore(String embedded, String oldPath) async {
    restored.add(oldPath);
    return '/restored/$oldPath';
  }
}

WardrobeItem _item() => WardrobeItem(
  id: 'item-1',
  name: 'Рубашка',
  category: ItemCategory.top,
  colors: const <String>['#FFFFFF'],
  seasons: const <Season>{Season.summer},
  formality: Formality.casual,
  pattern: Pattern.solid,
  photoPath: '/photos/top.jpg',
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
  await LocalWardrobeRepository(storage: storage).save(_item());
  await LocalOutfitRepository(storage: storage).save(_outfit());
  final library = LocalLibraryRepository(storage: storage);
  await library.addFavorite(_outfit());
  await library.addToHistory(_outfit(), DateTime.utc(2026, 1, 3));
  return storage;
}

void main() {
  test('compact export keeps photo data only in the root photos map', () async {
    final storage = await _seededStorage();
    final service = BackupService(storage: storage, photos: _PhotoCodec());

    final exported = jsonDecode(await service.exportV2Json()) as Map;

    expect(exported['format'], BackupService.formatName);
    expect(exported['version'], BackupService.compactVersion);
    expect(
      (exported['photos'] as Map).keys,
      containsAll(<String>['/photos/top.jpg', '/photos/look.jpg']),
    );
    for (final group in <String>['wardrobe', 'outfits', 'favorites']) {
      for (final record in exported[group] as List<dynamic>) {
        expect((record as Map).containsKey('photoData'), isFalse);
      }
    }
    final history = exported['history'] as List<dynamic>;
    for (final entry in history) {
      final outfit = (entry as Map)['outfit'] as Map;
      expect(outfit.containsKey('photoData'), isFalse);
    }
  });

  test('imports a compact archive and restores its photos once', () async {
    final source = await _seededStorage();
    final archive = await BackupService(
      storage: source,
      photos: _PhotoCodec(),
    ).exportV2Json();
    final target = InMemoryLocalStorage();
    final codec = _PhotoCodec(restoring: true);

    final result = await BackupService(
      storage: target,
      photos: codec,
    ).importJson(archive);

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

  test('rejects a compact archive whose photo reference is missing', () async {
    final storage = await _seededStorage();
    final archive =
        jsonDecode(
              await BackupService(
                storage: storage,
                photos: _PhotoCodec(),
              ).exportV2Json(),
            )
            as Map<String, dynamic>;
    (archive['photos'] as Map<String, dynamic>).remove('/photos/top.jpg');
    final target = InMemoryLocalStorage();
    final codec = _PhotoCodec(restoring: true);

    await expectLater(
      BackupService(storage: target, photos: codec).importJson(
        jsonEncode(archive),
      ),
      throwsFormatException,
    );
    expect(codec.restored, isEmpty);
  });

  test('legacy version 1 archives remain importable', () async {
    final source = await _seededStorage();
    final legacy = await BackupService(
      storage: source,
      photos: _PhotoCodec(),
    ).exportJson();
    expect((jsonDecode(legacy) as Map)['version'], 1);
    final target = InMemoryLocalStorage();

    final result = await BackupService(
      storage: target,
      photos: _PhotoCodec(restoring: true),
    ).importJson(legacy);

    expect(result.wardrobeCount, 1);
    expect(result.outfitCount, 1);
  });
}
