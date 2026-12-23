import 'dart:convert';

import 'package:dressee/data/data.dart';
import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/outfit_feedback.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingStorage extends InMemoryLocalStorage {
  final List<String> writes = <String>[];

  @override
  Future<void> write(String key, String value) {
    writes.add(key);
    return super.write(key, value);
  }
}

String _quarantineKey(String storageKey) => '$storageKey.quarantine';

List<Object?> _quarantineRecords(String? raw) {
  expect(raw, isNotNull, reason: 'quarantine key should be written');
  final decoded = jsonDecode(raw!) as Map<String, dynamic>;
  final records = decoded['records'];
  expect(records, isA<List<dynamic>>());
  return (records! as List<dynamic>)
      .map((entry) => (entry as Map<String, dynamic>)['raw'])
      .toList(growable: false);
}

List<String> _quarantineDatasets(String? raw) {
  expect(raw, isNotNull, reason: 'quarantine key should be written');
  final decoded = jsonDecode(raw!) as Map<String, dynamic>;
  final records = decoded['records'] as List<dynamic>;
  return records
      .map((entry) => (entry as Map<String, dynamic>)['dataset'] as String)
      .toList(growable: false);
}

WardrobeItem _item({String id = 'item-1', String name = 'White shirt'}) {
  return WardrobeItem(
    id: id,
    name: name,
    category: ItemCategory.top,
    colors: const <String>['#FFFFFF'],
    seasons: const <Season>{Season.summer},
    formality: Formality.casual,
    pattern: Pattern.solid,
    createdAt: DateTime.utc(2026, 12, 1, 10),
  );
}

Outfit _outfit({String id = 'outfit-1', String name = 'Summer walk'}) {
  return Outfit(
    id: id,
    name: name,
    itemIds: const <String>['item-1', 'item-2'],
    context: const OutfitContext(
      season: Season.summer,
      weather: Weather.sunny,
      dayPart: DayPart.day,
    ),
    createdAt: DateTime.utc(2026, 12, 1, 10),
  );
}

OutfitFeedback _feedback({
  List<String> itemIds = const <String>['top', 'bottom'],
  OutfitVerdict verdict = OutfitVerdict.like,
}) {
  return OutfitFeedback(
    itemIds: itemIds,
    verdict: verdict,
    updatedAt: DateTime.utc(2026, 12, 1, 12),
  );
}

Map<String, dynamic> _listEnvelope(List<Object?> items) => <String, dynamic>{
  LocalDataMigrations.versionField: LocalDataMigrations.currentVersion,
  LocalDataMigrations.itemsField: items,
};

Future<void> _expectReadOnlyWrite(
  Future<void> Function() action,
  _RecordingStorage storage,
  String key,
  String originalRaw,
) async {
  Object? error;
  try {
    await action();
  } on Object catch (caught) {
    error = caught;
  }
  expect(error, isNotNull, reason: 'write should throw in read-only mode');
  expect('$error', contains('только чтение'));
  expect(await storage.read(key), originalRaw);
  expect(storage.writes, isEmpty);
}

void main() {
  group('LocalWardrobeRepository safe reading', () {
    const key = LocalWardrobeRepository.storageKey;

    test('keeps valid records when one record has an unknown enum', () async {
      final storage = _RecordingStorage();
      final first = _item(id: 'item-1');
      final second = _item(id: 'item-2');
      final broken = <String, dynamic>{
        ..._item(id: 'item-3').toJson(),
        'category': 'spacesuit',
      };
      await storage.write(
        key,
        jsonEncode(
          _listEnvelope(<Object?>[first.toJson(), broken, second.toJson()]),
        ),
      );
      storage.writes.clear();
      final repository = LocalWardrobeRepository(storage: storage);

      final all = await repository.getAll();

      expect(all.map((item) => item.id), <String>['item-1', 'item-2']);
      expect(await repository.getById('item-1'), first);
      expect(await repository.getById('item-3'), isNull);
      expect(
        _quarantineRecords(await storage.read(_quarantineKey(key))),
        <Object?>[broken],
      );
      expect(storage.writes, <String>[_quarantineKey(key)]);
    });

    test('quarantines missing fields and non-map elements', () async {
      final storage = _RecordingStorage();
      final good = _item();
      final missingField = <String, dynamic>{'id': 'missing-name'};
      await storage.write(
        key,
        jsonEncode(
          _listEnvelope(<Object?>[
            good.toJson(),
            missingField,
            'not-a-map',
            42,
            null,
          ]),
        ),
      );
      final repository = LocalWardrobeRepository(storage: storage);

      expect(await repository.getAll(), <WardrobeItem>[good]);
      expect(
        _quarantineRecords(await storage.read(_quarantineKey(key))),
        <Object?>[missingField, 'not-a-map', 42, null],
      );
    });

    test('saving after partial corruption keeps good and new records '
        'and retains quarantined records across later saves', () async {
      final storage = _RecordingStorage();
      final existing = <String, dynamic>{
        ..._item(id: 'item-1').toJson(),
        'futureField': <String, dynamic>{'nested': true},
      };
      final broken = <String, dynamic>{
        ..._item(id: 'broken').toJson(),
        'formality': 'black-tie',
      };
      await storage.write(
        key,
        jsonEncode(_listEnvelope(<Object?>[existing, broken])),
      );
      final repository = LocalWardrobeRepository(storage: storage);
      final added = _item(id: 'item-2');

      await repository.save(added);

      var stored =
          jsonDecode((await storage.read(key))!) as Map<String, dynamic>;
      expect(
        (stored['items'] as List).map((entry) => (entry as Map)['id']).toList(),
        <String>['item-1', 'item-2'],
      );
      expect(
        (stored['items'] as List).first,
        containsPair('futureField', <String, dynamic>{'nested': true}),
      );
      expect(
        _quarantineRecords(await storage.read(_quarantineKey(key))),
        <Object?>[broken],
      );

      final third = _item(id: 'item-3');
      await repository.save(third);
      stored = jsonDecode((await storage.read(key))!) as Map<String, dynamic>;
      expect(
        (stored['items'] as List).map((entry) => (entry as Map)['id']).toList(),
        <String>['item-1', 'item-2', 'item-3'],
      );
      expect(
        _quarantineRecords(await storage.read(_quarantineKey(key))),
        <Object?>[broken],
      );
      final restarted = LocalWardrobeRepository(storage: storage);
      expect((await restarted.getAll()).map((item) => item.id), <String>[
        'item-1',
        'item-2',
        'item-3',
      ]);
    });

    test(
      'unreadable non-empty JSON enters read-only mode without writes',
      () async {
        final storage = _RecordingStorage();
        const raw = 'this is not json';
        await storage.write(key, raw);
        storage.writes.clear();
        final repository = LocalWardrobeRepository(storage: storage);

        expect(await repository.getAll(), isEmpty);
        expect(await repository.getById('item-1'), isNull);
        expect(storage.writes, isEmpty);

        await _expectReadOnlyWrite(
          () => repository.save(_item()),
          storage,
          key,
          raw,
        );
        await _expectReadOnlyWrite(
          () => repository.saveMany(<WardrobeItem>[_item()]),
          storage,
          key,
          raw,
        );
        await _expectReadOnlyWrite(
          () => repository.delete('item-1'),
          storage,
          key,
          raw,
        );
        expect(await storage.read(_quarantineKey(key)), isNull);
      },
    );

    test('wrong top-level shape also enters read-only mode', () async {
      final storage = _RecordingStorage();
      final raw = jsonEncode(<String, dynamic>{'not': 'a list'});
      await storage.write(key, raw);
      storage.writes.clear();
      final repository = LocalWardrobeRepository(storage: storage);

      expect(await repository.getAll(), isEmpty);
      await _expectReadOnlyWrite(
        () => repository.save(_item()),
        storage,
        key,
        raw,
      );
    });
  });

  group('LocalOutfitRepository safe reading', () {
    const key = LocalOutfitRepository.storageKey;

    test(
      'keeps valid outfits and quarantines broken records on save',
      () async {
        final storage = _RecordingStorage();
        final good = _outfit(id: 'outfit-1');
        final broken = <String, dynamic>{
          ..._outfit(id: 'broken').toJson(),
          'context': <String, dynamic>{
            'season': 'monsoon',
            'weather': 'sunny',
            'dayPart': 'day',
          },
        };
        await storage.write(
          key,
          jsonEncode(
            _listEnvelope(<Object?>[good.toJson(), broken, 'not-a-map']),
          ),
        );
        final repository = LocalOutfitRepository(storage: storage);

        expect(await repository.getAll(), <Outfit>[good]);
        final added = _outfit(id: 'outfit-2');
        await repository.save(added);

        final stored =
            jsonDecode((await storage.read(key))!) as Map<String, dynamic>;
        expect(
          (stored['items'] as List)
              .map((entry) => (entry as Map)['id'])
              .toList(),
          <String>['outfit-1', 'outfit-2'],
        );
        expect(
          _quarantineRecords(await storage.read(_quarantineKey(key))),
          <Object?>[broken, 'not-a-map'],
        );
      },
    );

    test(
      'unreadable JSON makes outfit mutations throw without writing',
      () async {
        final storage = _RecordingStorage();
        const raw = '{not json';
        await storage.write(key, raw);
        storage.writes.clear();
        final repository = LocalOutfitRepository(storage: storage);

        expect(await repository.getAll(), isEmpty);
        await _expectReadOnlyWrite(
          () => repository.save(_outfit()),
          storage,
          key,
          raw,
        );
        await _expectReadOnlyWrite(
          () => repository.delete('outfit-1'),
          storage,
          key,
          raw,
        );
        await _expectReadOnlyWrite(
          () => repository.markShown('outfit-1', DateTime.utc(2026, 12, 2)),
          storage,
          key,
          raw,
        );
        await _expectReadOnlyWrite(
          () => repository.markManyShown(<String>[
            'outfit-1',
          ], DateTime.utc(2026, 12, 2)),
          storage,
          key,
          raw,
        );
        expect(await storage.read(_quarantineKey(key)), isNull);
      },
    );
  });

  group('LocalLibraryRepository safe reading', () {
    const key = LocalLibraryRepository.storageKey;

    test(
      'keeps valid favorites and history while quarantining broken entries',
      () async {
        final storage = _RecordingStorage();
        final favorite = _outfit(id: 'favorite-1');
        final favoriteBroken = <String, dynamic>{
          ..._outfit(id: 'favorite-broken').toJson(),
          'itemIds': 'not-a-list',
        };
        final historyOutfit = _outfit(id: 'history-1');
        final historyBadDate = <String, dynamic>{
          'outfit': _outfit(id: 'history-broken').toJson(),
          'shownAt': 'not-a-date',
        };
        await storage.write(
          key,
          jsonEncode(<String, dynamic>{
            LocalDataMigrations.versionField:
                LocalDataMigrations.currentVersion,
            'favorites': <Object?>[favorite.toJson(), favoriteBroken, 7],
            'history': <Object?>[
              <String, dynamic>{
                'outfit': historyOutfit.toJson(),
                'shownAt': DateTime.utc(2026, 12, 2, 9).toIso8601String(),
              },
              historyBadDate,
              null,
            ],
          }),
        );
        final repository = LocalLibraryRepository(storage: storage);

        expect(await repository.getFavorites(), <Outfit>[favorite]);
        final history = await repository.getHistory();
        expect(history, hasLength(1));
        expect(history.single.outfit, historyOutfit);
        expect(
          _quarantineDatasets(await storage.read(_quarantineKey(key))),
          <String>['favorites', 'favorites', 'history', 'history'],
        );
        expect(
          _quarantineRecords(await storage.read(_quarantineKey(key))),
          <Object?>[favoriteBroken, 7, historyBadDate, null],
        );
      },
    );

    test(
      'mutating after partial corruption preserves records and quarantine',
      () async {
        final storage = _RecordingStorage();
        final favorite = _outfit(id: 'favorite-1');
        final favoriteBroken = <String, dynamic>{
          ..._outfit(id: 'favorite-broken').toJson(),
          'createdAt': 'bad-date',
        };
        final historyOutfit = _outfit(id: 'history-1');
        await storage.write(
          key,
          jsonEncode(<String, dynamic>{
            LocalDataMigrations.versionField:
                LocalDataMigrations.currentVersion,
            'favorites': <Object?>[favorite.toJson(), favoriteBroken],
            'history': <Object?>[
              <String, dynamic>{
                'outfit': historyOutfit.toJson(),
                'shownAt': DateTime.utc(2026, 12, 2, 9).toIso8601String(),
              },
            ],
            'futureTopLevel': <String, dynamic>{'keep': true},
          }),
        );
        final repository = LocalLibraryRepository(storage: storage);
        final newFavorite = _outfit(id: 'favorite-2');

        await repository.addFavorite(newFavorite);

        final stored =
            jsonDecode((await storage.read(key))!) as Map<String, dynamic>;
        expect(
          (stored['favorites'] as List)
              .map((entry) => (entry as Map)['id'])
              .toList(),
          <String>['favorite-1', 'favorite-2'],
        );
        expect(
          (stored['history'] as List)
              .map((entry) => ((entry as Map)['outfit'] as Map)['id'])
              .toList(),
          <String>['history-1'],
        );
        expect(stored['futureTopLevel'], <String, dynamic>{'keep': true});
        expect(
          _quarantineRecords(await storage.read(_quarantineKey(key))),
          <Object?>[favoriteBroken],
        );

        await repository.addToHistory(
          _outfit(id: 'history-2'),
          DateTime.utc(2026, 12, 3, 9),
        );
        expect(
          _quarantineRecords(await storage.read(_quarantineKey(key))),
          <Object?>[favoriteBroken],
        );
      },
    );

    test(
      'unreadable JSON makes library mutations throw without writing',
      () async {
        final storage = _RecordingStorage();
        const raw = 'this is not json';
        await storage.write(key, raw);
        storage.writes.clear();
        final repository = LocalLibraryRepository(storage: storage);

        expect(await repository.getFavorites(), isEmpty);
        expect(await repository.getHistory(), isEmpty);
        expect(await repository.isFavorite('outfit-1'), isFalse);
        await _expectReadOnlyWrite(
          () => repository.addFavorite(_outfit()),
          storage,
          key,
          raw,
        );
        await _expectReadOnlyWrite(
          () => repository.removeFavorite('outfit-1'),
          storage,
          key,
          raw,
        );
        await _expectReadOnlyWrite(
          () => repository.addToHistory(_outfit(), DateTime.utc(2026, 12, 2)),
          storage,
          key,
          raw,
        );
        await _expectReadOnlyWrite(
          () => repository.clearHistory(),
          storage,
          key,
          raw,
        );
        expect(await storage.read(_quarantineKey(key)), isNull);
      },
    );

    test('wrong library shape enters read-only mode', () async {
      final storage = _RecordingStorage();
      final raw = jsonEncode(<String, dynamic>{
        LocalDataMigrations.versionField: LocalDataMigrations.currentVersion,
        'favorites': 'not-a-list',
        'history': <Object?>[],
      });
      await storage.write(key, raw);
      storage.writes.clear();
      final repository = LocalLibraryRepository(storage: storage);

      expect(await repository.getFavorites(), isEmpty);
      await _expectReadOnlyWrite(
        () => repository.addFavorite(_outfit()),
        storage,
        key,
        raw,
      );
    });
  });

  group('LocalPreferenceRepository safe reading', () {
    const key = LocalPreferenceRepository.storageKey;

    test(
      'keeps valid feedback and quarantines broken records on save',
      () async {
        final storage = _RecordingStorage();
        final good = _feedback();
        final broken = <String, dynamic>{
          ..._feedback(
            itemIds: const <String>['shoes', 'top'],
            verdict: OutfitVerdict.dislike,
          ).toJson(),
          'verdict': 'love',
        };
        await storage.write(
          key,
          jsonEncode(
            _listEnvelope(<Object?>[good.toJson(), broken, 'not-a-map']),
          ),
        );
        final repository = LocalPreferenceRepository(storage: storage);

        expect(await repository.getAll(), <OutfitFeedback>[good]);
        final added = _feedback(itemIds: const <String>['dress', 'bag']);
        await repository.save(added);

        final stored =
            jsonDecode((await storage.read(key))!) as Map<String, dynamic>;
        expect(stored['items'], hasLength(2));
        expect(
          _quarantineRecords(await storage.read(_quarantineKey(key))),
          <Object?>[broken, 'not-a-map'],
        );
        final restarted = LocalPreferenceRepository(storage: storage);
        expect(await restarted.getAll(), hasLength(2));
      },
    );

    test(
      'unreadable JSON makes preference mutations throw without writing',
      () async {
        final storage = _RecordingStorage();
        const raw = '{broken';
        await storage.write(key, raw);
        storage.writes.clear();
        final repository = LocalPreferenceRepository(storage: storage);

        expect(await repository.getAll(), isEmpty);
        await _expectReadOnlyWrite(
          () => repository.save(_feedback()),
          storage,
          key,
          raw,
        );
        await _expectReadOnlyWrite(
          () => repository.remove(const <String>['top', 'bottom']),
          storage,
          key,
          raw,
        );
        expect(await storage.read(_quarantineKey(key)), isNull);
      },
    );
  });
}
