import 'dart:convert';

import 'package:dressee/data/local/local.dart';
import 'package:dressee/data/preferences/local_preference_repository.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/outfit_feedback.dart';
import 'package:flutter_test/flutter_test.dart';

WardrobeItem _item() => WardrobeItem(
  id: 'item-1',
  name: 'Рубашка',
  category: ItemCategory.top,
  colors: const <String>['#FFFFFF'],
  seasons: const <Season>{Season.summer},
  formality: Formality.casual,
  pattern: Pattern.solid,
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
  createdAt: DateTime.utc(2026, 1, 2),
);

void main() {
  test('exports data written by versioned local repositories', () async {
    final storage = InMemoryLocalStorage();
    final item = _item();
    final outfit = _outfit();
    await LocalWardrobeRepository(storage: storage).save(item);
    await LocalOutfitRepository(storage: storage).save(outfit);
    final library = LocalLibraryRepository(storage: storage);
    await library.addFavorite(outfit);
    await library.addToHistory(outfit, DateTime.utc(2026, 1, 3));
    await LocalPreferenceRepository(storage: storage).save(
      OutfitFeedback(
        itemIds: const <String>['item-1'],
        verdict: OutfitVerdict.like,
        updatedAt: DateTime.utc(2026, 1, 4),
      ),
    );

    final service = BackupService(
      storage: storage,
      photos: const PassthroughPhotoBackupCodec(),
    );
    final exported = jsonDecode(await service.exportJson()) as Map;
    expect(exported['wardrobe'], hasLength(1));
    expect(exported['outfits'], hasLength(1));
    expect(exported['favorites'], hasLength(1));
    expect(exported['history'], hasLength(1));
    expect(exported['preferences'], hasLength(1));

    final target = InMemoryLocalStorage();
    final result = await BackupService(
      storage: target,
      photos: const PassthroughPhotoBackupCodec(),
    ).importJson(await service.exportJson());
    expect(result.wardrobeCount, 1);
    expect(result.outfitCount, 1);
    expect(result.preferenceCount, 1);
  });

  test('import refuses to overwrite data from a newer app version', () async {
    final sourceStorage = InMemoryLocalStorage();
    await LocalWardrobeRepository(storage: sourceStorage).save(_item());
    final archive = await BackupService(
      storage: sourceStorage,
      photos: const PassthroughPhotoBackupCodec(),
    ).exportJson();

    final target = InMemoryLocalStorage();
    const key = LocalWardrobeRepository.storageKey;
    final future = jsonEncode(<String, dynamic>{
      'schemaVersion': LocalDataMigrations.currentVersion + 5,
      'items': <Object?>[_item().toJson()],
    });
    await target.write(key, future);

    await expectLater(
      BackupService(
        storage: target,
        photos: const PassthroughPhotoBackupCodec(),
      ).importJson(archive),
      throwsFormatException,
    );
    expect(await target.read(key), future);
  });
}
