import 'dart:convert';

import 'package:dressee/data/data.dart';
import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/outfit_feedback.dart';
import 'package:flutter_test/flutter_test.dart';

WardrobeItem _item(String id) => WardrobeItem(
  id: id,
  name: id,
  category: ItemCategory.top,
  colors: const ['#000000'],
  seasons: Season.values.toSet(),
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: DateTime.utc(2026, 12, 1),
);

Outfit _outfit(String id) => Outfit(
  id: id,
  name: id,
  itemIds: const ['item-1'],
  context: const OutfitContext(),
  createdAt: DateTime.utc(2026, 12, 1),
);

void main() {
  late InMemoryLocalStorage storage;
  late LocalDataChanges changes;
  late int notifications;

  setUp(() {
    storage = InMemoryLocalStorage();
    changes = LocalDataChanges();
    notifications = 0;
    changes.addListener(() => notifications++);
  });

  test('wardrobe repository notifies on save and delete', () async {
    final repository = LocalWardrobeRepository(
      storage: storage,
      changes: changes,
    );

    await repository.save(_item('item-1'));
    expect(notifications, 1);

    await repository.delete('item-1');
    expect(notifications, 2);
  });

  test('outfit repository notifies on save but not on markShown', () async {
    final repository = LocalOutfitRepository(
      storage: storage,
      changes: changes,
    );
    await repository.save(_outfit('outfit-1'));
    expect(notifications, 1);

    await repository.markShown('outfit-1', DateTime.utc(2026, 12, 2));
    expect(notifications, 1);
  });

  test('library repository notifies on mutations', () async {
    final repository = LocalLibraryRepository(
      storage: storage,
      changes: changes,
    );

    await repository.addFavorite(_outfit('outfit-1'));
    expect(notifications, 1);

    await repository.addToHistory(_outfit('outfit-1'), DateTime.utc(2026, 12, 2));
    expect(notifications, 2);

    await repository.clearHistory();
    expect(notifications, 3);
  });

  test('preference repository notifies on feedback changes', () async {
    final repository = LocalPreferenceRepository(
      storage: storage,
      changes: changes,
    );
    await repository.save(
      OutfitFeedback(
        itemIds: const ['item-1'],
        verdict: OutfitVerdict.like,
        updatedAt: DateTime.utc(2026, 12, 2),
      ),
    );
    expect(notifications, 1);
  });

  test('successful backup import notifies listeners', () async {
    await storage.write(LocalBackupKeys.wardrobe, '[]');
    await storage.write(LocalBackupKeys.outfits, '[]');
    await storage.write(
      LocalBackupKeys.library,
      jsonEncode(<String, dynamic>{
        'favorites': <dynamic>[],
        'history': <dynamic>[],
      }),
    );
    await storage.write(LocalBackupKeys.preferences, '[]');

    final archive = jsonEncode(<String, dynamic>{
      'format': BackupService.formatName,
      'version': BackupService.currentVersion,
      'wardrobe': <dynamic>[],
      'outfits': <dynamic>[],
      'favorites': <dynamic>[],
      'history': <dynamic>[],
      'preferences': <dynamic>[],
      'photos': <String, String>{},
    });
    final service = BackupService(storage: storage, changes: changes);
    await service.importJson(archive);
    expect(notifications, 1);
  });
}
