import 'dart:convert';
import 'dart:io';

import 'package:dressee/data/local/backup_service.dart';
import 'package:dressee/data/local/file_local_storage.dart';
import 'package:dressee/data/local/in_memory_local_storage.dart';
import 'package:dressee/data/local/local_storage.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

class _TrackedPhotoCodec implements PhotoBackupCodec {
  int restoreCalls = 0;

  @override
  Future<String?> encode(String path) async =>
      'data:image/jpeg;base64,${base64Encode(utf8.encode('photo:$path'))}';

  @override
  Future<String> restore(String embedded, String oldPath) async {
    restoreCalls += 1;
    return '/restored/$restoreCalls.jpg';
  }
}

class _FaultyTransactionalStorage implements TransactionalLocalStorage {
  _FaultyTransactionalStorage(this._delegate);

  final FileLocalStorage _delegate;
  int _writes = 0;
  int? failAtWrite;
  bool failRestore = false;

  @override
  Future<String?> read(String key) => _delegate.read(key);

  @override
  Future<void> write(String key, String value) async {
    _writes += 1;
    if (_writes == failAtWrite) {
      throw StateError('write failed');
    }
    await _delegate.write(key, value);
  }

  @override
  Future<void> delete(String key) => _delegate.delete(key);

  @override
  Future<void> beginImportSnapshot(Iterable<String> keys) =>
      _delegate.beginImportSnapshot(keys);

  @override
  Future<void> markImportComplete() => _delegate.markImportComplete();

  @override
  Future<void> restoreImportSnapshot() async {
    if (failRestore) {
      failRestore = false;
      throw StateError('restore failed');
    }
    await _delegate.restoreImportSnapshot();
  }
}

WardrobeItem _item(String id, String name, String photoPath) => WardrobeItem(
  id: id,
  name: name,
  category: ItemCategory.top,
  colors: const <String>['#FFFFFF'],
  seasons: const <Season>{Season.summer},
  formality: Formality.casual,
  pattern: Pattern.solid,
  photoPath: photoPath,
  createdAt: DateTime.utc(2026, 1, 2),
  tags: const <String>[],
);

Outfit _outfit(String id, String name, String photoPath) => Outfit(
  id: id,
  name: name,
  itemIds: const <String>['top'],
  context: const OutfitContext(),
  createdAt: DateTime.utc(2026, 1, 3),
  photoPath: photoPath,
);

Map<String, String> _oldValues() => <String, String>{
  LocalBackupKeys.wardrobe: jsonEncode(<dynamic>[
    _item('old-top', 'Старая рубашка', '/photos/old-top.jpg').toJson(),
  ]),
  LocalBackupKeys.outfits: jsonEncode(<dynamic>[
    _outfit('old-look', 'Старый образ', '/photos/old-look.jpg').toJson(),
  ]),
  LocalBackupKeys.library: jsonEncode(<String, dynamic>{
    'favorites': <dynamic>[],
    'history': <dynamic>[],
  }),
  LocalBackupKeys.preferences: '[]',
};

Future<String> _buildArchive() async {
  final source = InMemoryLocalStorage();
  await source.write(
    LocalBackupKeys.wardrobe,
    jsonEncode(<dynamic>[
      _item('new-top', 'Новая рубашка', '/photos/new-top.jpg').toJson(),
    ]),
  );
  await source.write(
    LocalBackupKeys.outfits,
    jsonEncode(<dynamic>[
      _outfit('new-look', 'Новый образ', '/photos/new-look.jpg').toJson(),
    ]),
  );
  await source.write(
    LocalBackupKeys.library,
    jsonEncode(<String, dynamic>{
      'favorites': <dynamic>[
        _outfit('new-look', 'Новый образ', '/photos/new-look.jpg').toJson(),
      ],
      'history': <dynamic>[],
    }),
  );
  await source.write(LocalBackupKeys.preferences, '[]');
  return BackupService(
    storage: source,
    photos: _TrackedPhotoCodec(),
  ).exportJson();
}

String _newValue(String key) => switch (key) {
  LocalBackupKeys.wardrobe => jsonEncode(<dynamic>[
    _item('new-top', 'Новая рубашка', '/photos/new-top.jpg').toJson(),
  ]),
  LocalBackupKeys.outfits => jsonEncode(<dynamic>[
    _outfit('new-look', 'Новый образ', '/photos/new-look.jpg').toJson(),
  ]),
  LocalBackupKeys.library => jsonEncode(<String, dynamic>{
    'favorites': <dynamic>[],
    'history': <dynamic>[],
  }),
  _ => '[]',
};

void main() {
  late List<Directory> directories;

  setUp(() {
    directories = <Directory>[];
  });

  tearDown(() {
    for (final directory in directories) {
      if (directory.existsSync()) {
        directory.deleteSync(recursive: true);
      }
    }
  });

  Directory createDirectory() {
    final directory = Directory.systemTemp.createTempSync(
      'dressee_safe_import_',
    );
    directories.add(directory);
    return directory;
  }

  File snapshotFile(Directory directory) => File(
    '${directory.path}${Platform.pathSeparator}'
    '${FileLocalStorage.importSnapshotFileName}',
  );

  Future<FileLocalStorage> seedFileStorage(Directory directory) async {
    final storage = FileLocalStorage(directory.path);
    final old = _oldValues();
    for (final key in LocalBackupKeys.all) {
      await storage.write(key, old[key]!);
    }
    return storage;
  }

  test('recovers an interrupted import snapshot at the next startup', () async {
    final directory = createDirectory();
    final storage = await seedFileStorage(directory);
    final old = _oldValues();

    await storage.beginImportSnapshot(LocalBackupKeys.all);
    await storage.write(
      LocalBackupKeys.wardrobe,
      _newValue(LocalBackupKeys.wardrobe),
    );
    expect(
      await storage.read(LocalBackupKeys.wardrobe),
      _newValue(LocalBackupKeys.wardrobe),
    );
    expect(snapshotFile(directory).existsSync(), isTrue);

    final restarted = FileLocalStorage(directory.path);

    for (final key in LocalBackupKeys.all) {
      expect(await restarted.read(key), old[key]);
    }
    expect(snapshotFile(directory).existsSync(), isFalse);
  });

  test('keeps imported data and drops the snapshot on next startup', () async {
    final directory = createDirectory();
    final storage = await seedFileStorage(directory);

    await storage.beginImportSnapshot(LocalBackupKeys.all);
    for (final key in LocalBackupKeys.all) {
      await storage.write(key, _newValue(key));
    }
    await storage.markImportComplete();
    expect(snapshotFile(directory).existsSync(), isTrue);

    final restarted = FileLocalStorage(directory.path);

    for (final key in LocalBackupKeys.all) {
      expect(await restarted.read(key), _newValue(key));
    }
    expect(snapshotFile(directory).existsSync(), isFalse);
  });

  test('a successful file import cleans its snapshot on the next startup',
      () async {
    final directory = createDirectory();
    final storage = await seedFileStorage(directory);
    final archive = await _buildArchive();

    await BackupService(
      storage: storage,
      photos: _TrackedPhotoCodec(),
    ).importJson(archive);

    expect(snapshotFile(directory).existsSync(), isTrue);
    final restarted = FileLocalStorage(directory.path);
    expect(snapshotFile(directory).existsSync(), isFalse);
    final items = jsonDecode(
      (await restarted.read(LocalBackupKeys.wardrobe))!,
    ) as List;
    expect(
      WardrobeItem.fromJson(Map<String, dynamic>.from(items.single as Map)).id,
      'new-top',
    );
  });

  test('restores old data when the import fails while writing any key',
      () async {
    final archive = await _buildArchive();
    final old = _oldValues();

    for (var failAt = 1; failAt <= LocalBackupKeys.all.length; failAt++) {
      final directory = createDirectory();
      final delegate = await seedFileStorage(directory);
      final storage = _FaultyTransactionalStorage(delegate)
        ..failAtWrite = failAt;
      final codec = _TrackedPhotoCodec();

      await expectLater(
        BackupService(storage: storage, photos: codec).importJson(archive),
        throwsStateError,
      );
      for (final key in LocalBackupKeys.all) {
        expect(await delegate.read(key), old[key], reason: 'failAt=$failAt');
      }

      final restarted = FileLocalStorage(directory.path);
      for (final key in LocalBackupKeys.all) {
        expect(
          await restarted.read(key),
          old[key],
          reason: 'restart after failAt=$failAt',
        );
      }
      expect(snapshotFile(directory).existsSync(), isFalse);
    }
  });

  test('recovers old data on startup when rollback itself fails', () async {
    final directory = createDirectory();
    final delegate = await seedFileStorage(directory);
    final old = _oldValues();
    final storage = _FaultyTransactionalStorage(delegate)
      ..failAtWrite = 2
      ..failRestore = true;
    final archive = await _buildArchive();

    await expectLater(
      BackupService(
        storage: storage,
        photos: _TrackedPhotoCodec(),
      ).importJson(archive),
      throwsStateError,
    );
    expect(snapshotFile(directory).existsSync(), isTrue);

    final restarted = FileLocalStorage(directory.path);

    for (final key in LocalBackupKeys.all) {
      expect(await restarted.read(key), old[key]);
    }
    expect(snapshotFile(directory).existsSync(), isFalse);
  });

  test('rejects an unreadable embedded photo before touching data', () async {
    final directory = createDirectory();
    final storage = await seedFileStorage(directory);
    final old = _oldValues();
    final archive = jsonDecode(await _buildArchive()) as Map<String, dynamic>;
    final photos = archive['photos'] as Map<String, dynamic>;
    for (final key in photos.keys.toList()) {
      photos[key] = 'data:image/jpeg;base64,@@@not-base64@@@';
    }
    for (final group in <String>['wardrobe', 'outfits']) {
      final records = archive[group] as List<dynamic>;
      for (final record in records.cast<Map<String, dynamic>>()) {
        record['photoData'] = photos[record['photoPath']];
      }
    }
    final codec = _TrackedPhotoCodec();

    await expectLater(
      BackupService(storage: storage, photos: codec).importJson(
        jsonEncode(archive),
      ),
      throwsFormatException,
    );

    expect(codec.restoreCalls, 0);
    for (final key in LocalBackupKeys.all) {
      expect(await storage.read(key), old[key]);
    }
    expect(snapshotFile(directory).existsSync(), isFalse);
  });

  test('keeps the missing-photo error text and leaves data untouched',
      () async {
    final directory = createDirectory();
    final storage = await seedFileStorage(directory);
    final old = _oldValues();
    final archive = jsonDecode(await _buildArchive()) as Map<String, dynamic>;
    final wardrobe = archive['wardrobe'] as List<dynamic>;
    final first = Map<String, dynamic>.from(wardrobe.first as Map);
    first.remove('photoData');
    wardrobe[0] = first;
    final codec = _TrackedPhotoCodec();

    await expectLater(
      BackupService(storage: storage, photos: codec).importJson(
        jsonEncode(archive),
      ),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          'В архиве отсутствует файл фото',
        ),
      ),
    );

    expect(codec.restoreCalls, 0);
    for (final key in LocalBackupKeys.all) {
      expect(await storage.read(key), old[key]);
    }
    expect(snapshotFile(directory).existsSync(), isFalse);
  });
}
