import 'dart:convert';
import 'dart:io';

import 'package:dressee/data/local/file_local_storage.dart';
import 'package:dressee/data/local/local.dart';
import 'package:dressee/data/preferences/local_preference_repository.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/outfit_feedback.dart';
import 'package:flutter_test/flutter_test.dart';

WardrobeItem _item({String id = 'item-1'}) => WardrobeItem(
  id: id,
  name: 'Рубашка',
  category: ItemCategory.top,
  colors: const <String>['#FFFFFF'],
  seasons: const <Season>{Season.summer},
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: DateTime.utc(2026, 1, 2),
);

Outfit _outfit({String id = 'outfit-1'}) => Outfit(
  id: id,
  name: 'Летний образ',
  itemIds: const <String>['item-1', 'item-2'],
  context: const OutfitContext(
    season: Season.summer,
    weather: Weather.sunny,
    dayPart: DayPart.day,
  ),
  createdAt: DateTime.utc(2026, 1, 2),
);

Map<String, dynamic> _withUnknown(Map<String, dynamic> json) =>
    <String, dynamic>{
      ...json,
      'futureField': <String, dynamic>{'nested': true},
    };

void main() {
  group('LocalDataMigrations pure v1 to v2', () {
    test('wraps v1 list data without dropping unknown record fields', () {
      final old = <Object?>[
        <String, dynamic>{
          ..._item().toJson(),
          'futureField': <String, dynamic>{'nested': true},
        },
      ];

      final migrated = LocalDataMigrations.migrateListV1ToV2(old);

      expect(migrated['schemaVersion'], LocalDataMigrations.currentVersion);
      expect(migrated['items'], old);
    });

    test('versions library data without dropping unknown fields', () {
      final old = <String, dynamic>{
        'favorites': <Object?>[
          <String, dynamic>{
            ..._outfit().toJson(),
            'futureField': <String, dynamic>{'nested': true},
          },
        ],
        'history': <Object?>[],
        'futureTopLevel': <String, dynamic>{'keep': 1},
      };

      final migrated = LocalDataMigrations.migrateLibraryV1ToV2(old);

      expect(migrated['schemaVersion'], LocalDataMigrations.currentVersion);
      expect(migrated['favorites'], old['favorites']);
      expect(migrated['history'], old['history']);
      expect(migrated['futureTopLevel'], <String, dynamic>{'keep': 1});
    });
  });

  group('Local repositories migrate stored data on load', () {
    late Directory directory;
    late FileLocalStorage storage;

    setUp(() {
      directory = Directory.systemTemp.createTempSync(
        'dressee_schema_migration_',
      );
      storage = FileLocalStorage(directory.path);
    });

    tearDown(() {
      if (directory.existsSync()) {
        directory.deleteSync(recursive: true);
      }
    });

    File premigrateFile(String key) => File(
      '${directory.path}${Platform.pathSeparator}'
      '${FileLocalStorage.sanitizeKey(key)}.json.premigrate',
    );

    test(
      'migrates a v1 wardrobe fixture, keeps fields and backs it up',
      () async {
        final record = _withUnknown(_item().toJson());
        final original = jsonEncode(<Object?>[record]);
        const key = LocalWardrobeRepository.storageKey;
        await storage.write(key, original);

        final repository = LocalWardrobeRepository(storage: storage);
        final items = await repository.getAll();

        expect(items, hasLength(1));
        expect(items.single.id, 'item-1');
        expect(premigrateFile(key).existsSync(), isTrue);
        expect(premigrateFile(key).readAsStringSync(), original);

        final migrated =
            jsonDecode((await storage.read(key))!) as Map<String, dynamic>;
        expect(migrated['schemaVersion'], LocalDataMigrations.currentVersion);
        expect(migrated['items'], <Object?>[record]);

        final saved = await storage.read(key);
        final reloaded = await LocalWardrobeRepository(storage: storage)
            .getAll();
        expect(reloaded.single.id, 'item-1');
        expect(await storage.read(key), saved);
      },
    );

    test('migrates v1 outfits, library and preferences', () async {
      final outfitRecord = _withUnknown(_outfit().toJson());
      final historyEntry = <String, dynamic>{
        'outfit': _withUnknown(_outfit().toJson()),
        'shownAt': DateTime.utc(2026, 1, 3).toIso8601String(),
        'unknownHistoryField': 'keep',
      };
      final libraryRecord = <String, dynamic>{
        'favorites': <Object?>[outfitRecord],
        'history': <Object?>[historyEntry],
        'unknownTopLevel': <String, dynamic>{'keep': true},
      };
      final feedback = OutfitFeedback(
        itemIds: const <String>['item-2', 'item-1'],
        verdict: OutfitVerdict.like,
        updatedAt: DateTime.utc(2026, 1, 4),
      );
      final feedbackRecord = <String, dynamic>{
        ...feedback.toJson(),
        'futureField': 'keep',
      };

      await storage.write(
        LocalOutfitRepository.storageKey,
        jsonEncode(<Object?>[outfitRecord]),
      );
      await storage.write(
        LocalLibraryRepository.storageKey,
        jsonEncode(libraryRecord),
      );
      await storage.write(
        LocalPreferenceRepository.storageKey,
        jsonEncode(<Object?>[feedbackRecord]),
      );

      final outfits = await LocalOutfitRepository(storage: storage).getAll();
      final favorites = await LocalLibraryRepository(storage: storage)
          .getFavorites();
      final history = await LocalLibraryRepository(storage: storage)
          .getHistory();
      final preferences = await LocalPreferenceRepository(storage: storage)
          .getAll();

      expect(outfits.single.id, 'outfit-1');
      expect(favorites.single.id, 'outfit-1');
      expect(history.single.outfit.id, 'outfit-1');
      expect(preferences.single.verdict, OutfitVerdict.like);

      final storedOutfits = jsonDecode(
        (await storage.read(LocalOutfitRepository.storageKey))!,
      ) as Map<String, dynamic>;
      final storedLibrary = jsonDecode(
        (await storage.read(LocalLibraryRepository.storageKey))!,
      ) as Map<String, dynamic>;
      final storedPreferences = jsonDecode(
        (await storage.read(LocalPreferenceRepository.storageKey))!,
      ) as Map<String, dynamic>;

      expect(
        storedOutfits['schemaVersion'],
        LocalDataMigrations.currentVersion,
      );
      expect(storedOutfits['items'], <Object?>[outfitRecord]);
      expect(
        storedLibrary['schemaVersion'],
        LocalDataMigrations.currentVersion,
      );
      expect(storedLibrary['unknownTopLevel'], <String, dynamic>{'keep': true});
      expect(storedLibrary['favorites'], <Object?>[outfitRecord]);
      expect(storedLibrary['history'], <Object?>[historyEntry]);
      expect(
        storedPreferences['schemaVersion'],
        LocalDataMigrations.currentVersion,
      );
      expect(storedPreferences['items'], <Object?>[feedbackRecord]);
    });

    test('reloading already migrated data is a no-op', () async {
      const key = LocalWardrobeRepository.storageKey;
      final current = jsonEncode(<String, dynamic>{
        'schemaVersion': LocalDataMigrations.currentVersion,
        'items': <Object?>[_withUnknown(_item().toJson())],
      });
      await storage.write(key, current);

      final items = await LocalWardrobeRepository(storage: storage).getAll();

      expect(items.single.id, 'item-1');
      expect(await storage.read(key), current);
      expect(premigrateFile(key).existsSync(), isFalse);
    });

    test('future schema version is reported and never overwritten', () async {
      const key = LocalWardrobeRepository.storageKey;
      final future = jsonEncode(<String, dynamic>{
        'schemaVersion': LocalDataMigrations.currentVersion + 10,
        'items': <Object?>[_withUnknown(_item().toJson())],
      });
      await storage.write(key, future);
      final notices = SchemaVersionNotifier();
      final repository = LocalWardrobeRepository(
        storage: storage,
        schemaNotices: notices,
      );

      await expectLater(
        repository.getAll(),
        throwsA(isA<UnsupportedSchemaVersionException>()),
      );
      await expectLater(
        repository.save(_item(id: 'item-2')),
        throwsA(isA<UnsupportedSchemaVersionException>()),
      );

      expect(await storage.read(key), future);
      expect(notices.blockedKeys, contains(key));
      expect(premigrateFile(key).existsSync(), isFalse);
    });

    test(
      'migrates library and preferences from a v1 fixture via restart',
      () async {
        final oldLibrary = <String, dynamic>{
          'favorites': <Object?>[_outfit().toJson()],
          'history': <Object?>[],
        };
        const libraryKey = LocalLibraryRepository.storageKey;
        await storage.write(libraryKey, jsonEncode(oldLibrary));

        final favorites = await LocalLibraryRepository(storage: storage)
            .getFavorites();
        expect(favorites.single.id, 'outfit-1');
        expect(
          premigrateFile(libraryKey).readAsStringSync(),
          jsonEncode(oldLibrary),
        );

        const preferencesKey = LocalPreferenceRepository.storageKey;
        final oldPreferences = <Object?>[
          OutfitFeedback(
            itemIds: const <String>['item-1'],
            verdict: OutfitVerdict.dislike,
            updatedAt: DateTime.utc(2026, 1, 5),
          ).toJson(),
        ];
        await storage.write(preferencesKey, jsonEncode(oldPreferences));

        final reloaded = await LocalPreferenceRepository(storage: storage)
            .getAll();
        expect(reloaded.single.verdict, OutfitVerdict.dislike);
        expect(
          premigrateFile(preferencesKey).readAsStringSync(),
          jsonEncode(oldPreferences),
        );
      },
    );
  });
}
