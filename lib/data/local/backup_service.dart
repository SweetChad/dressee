import 'dart:convert';
import 'dart:typed_data';

import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/outfit_feedback.dart';

import '../library/library.dart';
import 'local_data_changes.dart';
import 'local_data_migrations.dart';
import 'local_storage.dart';
import 'local_storage_keys.dart';
import 'local_write_queue.dart';
import 'backup_photo_codec.dart';
import 'zip_archive.dart';

export 'backup_photo_codec.dart';

/// Storage keys used by the local repositories and backup archive.
abstract final class LocalBackupKeys {
  static const wardrobe = LocalStorageKeys.wardrobe;
  static const outfits = LocalStorageKeys.outfits;
  static const library = LocalStorageKeys.library;
  static const preferences = LocalStorageKeys.preferences;

  static const all = LocalStorageKeys.all;
}

/// Platform specific encoding/restoration of photo references.
abstract interface class PhotoBackupCodec {
  /// Returns a self-contained data URL, or null if the photo cannot be read.
  Future<String?> encode(String path);

  /// Persists an embedded photo and returns its new local reference.
  Future<String> restore(String embedded, String oldPath);
}

/// A codec for tests and platforms where photo bytes cannot be accessed.
class PassthroughPhotoBackupCodec implements PhotoBackupCodec {
  const PassthroughPhotoBackupCodec();

  @override
  Future<String?> encode(String path) async => null;

  @override
  Future<String> restore(String embedded, String oldPath) async => oldPath;
}

/// An exported archive plus the photos that could not be embedded.
class BackupExportResult {
  const BackupExportResult(this.json, {this.skippedPhotos = const []});

  final String json;

  /// Photo paths that were left out because the file is gone or unreadable.
  /// Records keep their `photoPath`, so the UI can warn about a partial backup.
  final List<String> skippedPhotos;
}

/// A ZIP archive export whose bytes are generated lazily while consumed.
class BackupArchiveExport {
  BackupArchiveExport(this.bytes, this.skippedPhotos);

  final Stream<List<int>> bytes;

  /// Filled while [bytes] is consumed with photo paths that could not be read.
  final List<String> skippedPhotos;
}

/// Counts in an import result, used by the UI for a clear success message.
class BackupImportResult {
  const BackupImportResult({
    required this.wardrobeCount,
    required this.outfitCount,
    required this.favoriteCount,
    required this.historyCount,
    required this.preferenceCount,
  });

  final int wardrobeCount;
  final int outfitCount;
  final int favoriteCount;
  final int historyCount;
  final int preferenceCount;
}

/// Exports and replaces the app's complete local dataset as versioned JSON.
class BackupService {
  BackupService({
    required this.storage,
    PhotoBackupCodec? photos,
    this.changes,
  }) : photos = photos ?? createPlatformBackupPhotoCodec();

  static const String formatName = 'dressee-backup';
  static const int currentVersion = 1;
  static const int compactVersion = 2;
  static const int archiveVersion = 3;

  final LocalStorage storage;
  final PhotoBackupCodec photos;
  final LocalDataChanges? changes;

  /// Exports the legacy version 1 archive with embedded per-record photos.
  Future<String> exportJson() async =>
      (await exportV1()).json;

  /// Exports version 1 and reports photos that could not be embedded.
  Future<BackupExportResult> exportV1() =>
      _export(version: currentVersion, embedRecordPhotos: true);

  /// Exports version 2, storing each photo only once under the root `photos`.
  Future<String> exportV2Json() async => (await exportV2()).json;

  /// Exports version 2 and reports photos that could not be embedded.
  Future<BackupExportResult> exportV2() =>
      _export(version: compactVersion, embedRecordPhotos: false);

  /// Exports format 3: a ZIP archive with `manifest.json`, `data.json` and
  /// each photo stored once as a binary file under `photos/`.
  ///
  /// The stream reads and adds one photo at a time, so the whole archive is
  /// never held in memory while it is written to disk.
  Future<BackupArchiveExport> exportArchive() async {
    final raw = <String, String?>{
      for (final key in LocalBackupKeys.all) key: await storage.read(key),
    };
    final wardrobe = _decodeList<WardrobeItem>(
      raw[LocalBackupKeys.wardrobe],
      WardrobeItem.fromJson,
    );
    final outfits = _decodeList<Outfit>(
      raw[LocalBackupKeys.outfits],
      Outfit.fromJson,
    );
    final library = _decodeLibrary(raw[LocalBackupKeys.library]);
    final preferences = _decodeList<OutfitFeedback>(
      raw[LocalBackupKeys.preferences],
      OutfitFeedback.fromJson,
    );
    final paths = <String>{
      for (final item in wardrobe)
        if (_isPhotoPath(item.photoPath)) item.photoPath!,
      for (final outfit in outfits)
        if (_isPhotoPath(outfit.photoPath)) outfit.photoPath!,
      for (final outfit in library.favorites.values)
        if (_isPhotoPath(outfit.photoPath)) outfit.photoPath!,
      for (final entry in library.history.values)
        if (_isPhotoPath(entry.outfit.photoPath)) entry.outfit.photoPath!,
    };
    final skipped = <String>[];

    Stream<List<int>> build() async* {
      final encoder = ZipStreamEncoder();
      final photoEntries = <String, String>{};
      var index = 0;
      for (final path in paths) {
        index += 1;
        // A single missing or unreadable photo must not break the archive:
        // keep the record, omit its file and report it to the caller.
        String? embedded;
        try {
          embedded = await photos.encode(path);
        } on Object catch (_) {
          embedded = null;
        }
        final bytes = _decodePhotoData(embedded);
        if (bytes == null) {
          skipped.add(path);
          continue;
        }
        final entryName =
            'photos/${index.toString().padLeft(4, '0')}${_photoExtension(path)}';
        photoEntries[path] = entryName;
        yield* encoder.addFile(entryName, bytes);
      }

      final exportedAt = DateTime.now().toUtc().toIso8601String();
      final data = <String, dynamic>{
        'format': formatName,
        'version': archiveVersion,
        'exportedAt': exportedAt,
        'wardrobe': wardrobe.map((item) => item.toJson()).toList(),
        'outfits': outfits.map((outfit) => outfit.toJson()).toList(),
        'favorites': library.favorites.values
            .map((outfit) => outfit.toJson())
            .toList(),
        'history': library.history.values
            .map(
              (entry) => <String, dynamic>{
                'outfit': entry.outfit.toJson(),
                'shownAt': entry.shownAt.toIso8601String(),
              },
            )
            .toList(),
        'preferences': preferences.map((entry) => entry.toJson()).toList(),
        'photos': photoEntries,
      };
      final manifest = <String, dynamic>{
        'format': formatName,
        'version': archiveVersion,
        'exportedAt': exportedAt,
        'wardrobeCount': wardrobe.length,
        'outfitCount': outfits.length,
        'favoriteCount': library.favorites.length,
        'historyCount': library.history.length,
        'preferenceCount': preferences.length,
        'photoCount': photoEntries.length,
        'skippedPhotos': List<String>.from(skipped),
      };
      yield* encoder.addFile(
        'manifest.json',
        utf8.encode(jsonEncode(manifest)),
      );
      yield* encoder.addFile('data.json', utf8.encode(jsonEncode(data)));
      yield encoder.finish();
    }

    return BackupArchiveExport(build(), skipped);
  }

  Future<BackupExportResult> _export({
    required int version,
    required bool embedRecordPhotos,
  }) async {
    final raw = <String, String?>{
      for (final key in LocalBackupKeys.all) key: await storage.read(key),
    };
    final wardrobe = _decodeList<WardrobeItem>(
      raw[LocalBackupKeys.wardrobe],
      WardrobeItem.fromJson,
    );
    final outfits = _decodeList<Outfit>(
      raw[LocalBackupKeys.outfits],
      Outfit.fromJson,
    );
    final library = _decodeLibrary(raw[LocalBackupKeys.library]);
    final preferences = _decodeList<OutfitFeedback>(
      raw[LocalBackupKeys.preferences],
      OutfitFeedback.fromJson,
    );

    final photosByPath = <String, String>{};
    final paths = <String>{
      for (final item in wardrobe)
        if (_isPhotoPath(item.photoPath)) item.photoPath!,
      for (final outfit in outfits)
        if (_isPhotoPath(outfit.photoPath)) outfit.photoPath!,
      for (final outfit in library.favorites.values)
        if (_isPhotoPath(outfit.photoPath)) outfit.photoPath!,
      for (final entry in library.history.values)
        if (_isPhotoPath(entry.outfit.photoPath)) entry.outfit.photoPath!,
    };
    final skipped = <String>[];
    for (final path in paths) {
      // A single missing or unreadable photo must not break the whole backup:
      // keep the record, skip its image and report it to the caller.
      String? embedded;
      try {
        embedded = await photos.encode(path);
      } on Object catch (_) {
        embedded = null;
      }
      if (embedded != null && embedded.startsWith('data:')) {
        photosByPath[path] = embedded;
      } else {
        skipped.add(path);
      }
    }

    Map<String, dynamic> encodeRecord(Map<String, dynamic> record) {
      return embedRecordPhotos ? _encodePhoto(record, photosByPath) : record;
    }

    final json = const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
      'format': formatName,
      'version': version,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'wardrobe': wardrobe
          .map((item) => encodeRecord(item.toJson()))
          .toList(),
      'outfits': outfits
          .map((outfit) => encodeRecord(outfit.toJson()))
          .toList(),
      'favorites': library.favorites.values
          .map((outfit) => encodeRecord(outfit.toJson()))
          .toList(),
      'history': library.history.values
          .map(
            (entry) => <String, dynamic>{
              'outfit': encodeRecord(entry.outfit.toJson()),
              'shownAt': entry.shownAt.toIso8601String(),
            },
          )
          .toList(),
      'preferences': preferences.map((entry) => entry.toJson()).toList(),
      'photos': photosByPath,
    });
    return BackupExportResult(json, skippedPhotos: skipped);
  }

  Future<BackupImportResult> importJson(String source) async {
    return _applyImport(_validate(source));
  }

  /// Imports a ZIP archive (format 3) or a legacy JSON archive (formats 1/2).
  Future<BackupImportResult> importArchive(List<int> bytes) async {
    return _applyImport(_validateArchiveBytes(bytes));
  }

  Future<BackupImportResult> _applyImport(_BackupArchive archive) async {
    final photoMap = archive.photos;
    final restoredPhotos = <String, String>{};

    Future<List<Map<String, dynamic>>> restoreRecords(
      List<Map<String, dynamic>> records,
    ) async {
      final restored = <Map<String, dynamic>>[];
      for (final record in records) {
        final copy = Map<String, dynamic>.from(record);
        final path = copy['photoPath'];
        if (path is String) {
          final embedded = photoMap[path];
          if (embedded != null) {
            var restored = restoredPhotos[path];
            if (restored == null) {
              restored = await photos.restore(embedded, path);
              restoredPhotos[path] = restored;
            }
            copy['photoPath'] = restored;
          }
        }
        restored.add(copy);
      }
      return restored;
    }

    final wardrobe = await restoreRecords(archive.wardrobe);
    final outfits = await restoreRecords(archive.outfits);
    final favorites = await restoreRecords(archive.favorites);
    final history = <Map<String, dynamic>>[];
    for (final entry in archive.history) {
      final outfit = (await restoreRecords(<Map<String, dynamic>>[
        Map<String, dynamic>.from(entry['outfit']! as Map),
      ])).single;
      history.add(<String, dynamic>{
        'outfit': outfit,
        'shownAt': entry['shownAt'],
      });
    }

    final changes = <String, String>{
      LocalBackupKeys.wardrobe: jsonEncode(wardrobe),
      LocalBackupKeys.outfits: jsonEncode(outfits),
      LocalBackupKeys.library: jsonEncode(<String, dynamic>{
        'favorites': favorites,
        'history': history,
      }),
      LocalBackupKeys.preferences: jsonEncode(archive.preferences),
    };

    Future<void> withKeyLocks(int index, Future<void> Function() action) {
      if (index == LocalBackupKeys.all.length) return action();
      return runLocalWrite(storage, LocalBackupKeys.all[index], () async {
        await withKeyLocks(index + 1, action);
      });
    }

    final transactional = storage is TransactionalLocalStorage
        ? storage as TransactionalLocalStorage
        : null;

    await withKeyLocks(0, () async {
      for (final key in LocalBackupKeys.all) {
        final raw = await storage.read(key);
        if (raw == null) {
          continue;
        }
        Object? decoded;
        try {
          decoded = jsonDecode(raw);
        } on Object catch (_) {
          // Corrupt values are intentionally replaceable by an import.
          continue;
        }
        if (decoded is Map) {
          final version = decoded[LocalDataMigrations.versionField];
          if (version is int &&
              version > LocalDataMigrations.currentVersion) {
            throw const FormatException(
              'Данные созданы более новой версией приложения',
            );
          }
        }
      }
      if (transactional != null) {
        await transactional.beginImportSnapshot(LocalBackupKeys.all);
        try {
          for (final key in LocalBackupKeys.all) {
            await storage.write(key, changes[key]!);
          }
          await transactional.markImportComplete();
        } on Object catch (_) {
          try {
            await transactional.restoreImportSnapshot();
          } on Object catch (_) {
            // Keep the snapshot so the next startup can restore it.
          }
          rethrow;
        }
        return;
      }

      final previous = <String, String?>{
        for (final key in LocalBackupKeys.all) key: await storage.read(key),
      };
      final written = <String>[];
      try {
        for (final key in LocalBackupKeys.all) {
          written.add(key);
          await storage.write(key, changes[key]!);
        }
      } on Object catch (_) {
        for (final key in written.reversed) {
          final oldValue = previous[key];
          if (oldValue == null) {
            await storage.delete(key);
          } else {
            await storage.write(key, oldValue);
          }
        }
        rethrow;
      }
    });
    this.changes?.notifyChanged();

    return BackupImportResult(
      wardrobeCount: wardrobe.length,
      outfitCount: outfits.length,
      favoriteCount: favorites.length,
      historyCount: history.length,
      preferenceCount: archive.preferences.length,
    );
  }

  /// Validates an archive without writing to local storage.
  void validateJson(String source) {
    _validate(source);
  }

  /// Validates a ZIP (format 3) or legacy JSON backup without writing data.
  void validateArchive(List<int> bytes) {
    _validateArchiveBytes(bytes);
  }

  _BackupArchive _validateArchiveBytes(List<int> bytes) {
    final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    if (_looksLikeZip(data)) {
      return _validateZip(data);
    }
    return _validate(_decodeUtf8(data));
  }

  _BackupArchive _validateZip(Uint8List source) {
    try {
      final entries = readZipArchive(source);
      final manifestBytes = entries['manifest.json'];
      final dataBytes = entries['data.json'];
      if (manifestBytes == null || dataBytes == null) {
        throw const FormatException('Архив повреждён');
      }

      Map<String, dynamic> decodeJsonObject(Uint8List bytes) {
        try {
          final decoded = jsonDecode(utf8.decode(bytes));
          if (decoded is! Map) {
            throw const FormatException('Архив повреждён');
          }
          return Map<String, dynamic>.from(decoded);
        } on FormatException {
          rethrow;
        } on Object catch (_) {
          throw const FormatException('Архив повреждён');
        }
      }

      final manifest = decodeJsonObject(manifestBytes);
      final root = decodeJsonObject(dataBytes);
      if (manifest['format'] != formatName || root['format'] != formatName) {
        throw const FormatException('Это не резервная копия dressee');
      }
      if (manifest['version'] != archiveVersion ||
          root['version'] != archiveVersion) {
        throw const FormatException('Версия резервной копии не поддерживается');
      }
      final rawPhotos = root['photos'];
      if (rawPhotos is! Map) {
        throw const FormatException('Поле "photos" повреждено');
      }
      final photos = <String, String>{};
      for (final entry in rawPhotos.entries) {
        if (entry.key is! String || entry.value is! String) {
          throw const FormatException('Фото в резервной копии повреждено');
        }
        final entryName = entry.value as String;
        final photoBytes = entries[entryName];
        if (photoBytes == null || photoBytes.isEmpty) {
          throw const FormatException('В архиве отсутствует файл фото');
        }
        photos[entry.key as String] = _photoDataUrl(photoBytes, entryName);
      }
      final allowedMissingPhotos = <String>{};
      final rawSkipped = manifest['skippedPhotos'];
      if (rawSkipped is! List) {
        throw const FormatException('Манифест архива повреждён');
      }
      for (final value in rawSkipped) {
        if (value is! String) {
          throw const FormatException('Манифест архива повреждён');
        }
        allowedMissingPhotos.add(value);
      }
      return _validateDataset(
        root,
        photos: photos,
        allowRootPhotoReferences: true,
        allowedMissingPhotos: allowedMissingPhotos,
      );
    } on FormatException {
      rethrow;
    } on Object catch (error) {
      throw FormatException('Резервная копия повреждена: $error');
    }
  }

  _BackupArchive _validate(String source) {
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map) throw const FormatException('Ожидался объект JSON');
      final root = Map<String, dynamic>.from(decoded);
      if (root['format'] != formatName) {
        throw const FormatException('Это не резервная копия dressee');
      }
      final version = root['version'];
      if (version != currentVersion && version != compactVersion) {
        throw const FormatException('Версия резервной копии не поддерживается');
      }
      final rawPhotos = root['photos'];
      if (rawPhotos is! Map) {
        throw const FormatException('Поле "photos" повреждено');
      }
      final photos = <String, String>{};
      for (final entry in rawPhotos.entries) {
        if (entry.key is! String || entry.value is! String) {
          throw const FormatException('Фото в резервной копии повреждено');
        }
        final embedded = entry.value as String;
        if (!_isReadablePhotoData(embedded)) {
          throw const FormatException('Фото в резервной копии повреждено');
        }
        photos[entry.key as String] = embedded;
      }
      return _validateDataset(
        root,
        photos: photos,
        allowRootPhotoReferences: version == compactVersion,
      );
    } on FormatException {
      rethrow;
    } on Object catch (error) {
      throw FormatException('Резервная копия повреждена: $error');
    }
  }

  _BackupArchive _validateDataset(
    Map<String, dynamic> root, {
    required Map<String, String> photos,
    required bool allowRootPhotoReferences,
    Set<String> allowedMissingPhotos = const <String>{},
  }) {
    List<Map<String, dynamic>> mapList(String key) {
        final value = root[key];
        if (value is! List) throw FormatException('Поле "$key" повреждено');
        return value.map((element) {
          if (element is! Map) {
            throw FormatException('Запись в "$key" повреждена');
          }
          return Map<String, dynamic>.from(element);
        }).toList();
      }

      final rawWardrobe = mapList('wardrobe');
      final rawOutfits = mapList('outfits');
      final rawFavorites = mapList('favorites');
      final rawHistory = mapList('history');
      final preferences = mapList('preferences');
      final wardrobe = rawWardrobe
          .map(
            (record) => _validatePhoto(
              record,
              photos,
              allowRootReference: allowRootPhotoReferences,
              allowedMissingPhotos: allowedMissingPhotos,
            ),
          )
          .toList();
      final outfits = rawOutfits
          .map(
            (record) => _validatePhoto(
              record,
              photos,
              allowRootReference: allowRootPhotoReferences,
              allowedMissingPhotos: allowedMissingPhotos,
            ),
          )
          .toList();
      final favorites = rawFavorites
          .map(
            (record) => _validatePhoto(
              record,
              photos,
              allowRootReference: allowRootPhotoReferences,
              allowedMissingPhotos: allowedMissingPhotos,
            ),
          )
          .toList();
      for (final record in wardrobe) {
        WardrobeItem.fromJson(record);
      }
      for (final record in <Map<String, dynamic>>[...outfits, ...favorites]) {
        Outfit.fromJson(record);
      }
      final history = <Map<String, dynamic>>[];
      for (final entry in rawHistory) {
        if (entry['outfit'] is! Map ||
            DateTime.tryParse('${entry['shownAt']}') == null) {
          throw const FormatException('Запись истории повреждена');
        }
        final outfit = _validatePhoto(
          Map<String, dynamic>.from(entry['outfit'] as Map),
          photos,
          allowRootReference: allowRootPhotoReferences,
          allowedMissingPhotos: allowedMissingPhotos,
        );
        Outfit.fromJson(outfit);
        history.add(<String, dynamic>{
          'outfit': outfit,
          'shownAt': entry['shownAt'],
        });
      }
      for (final record in preferences) {
        OutfitFeedback.fromJson(record);
      }
      return _BackupArchive(
        wardrobe: wardrobe,
        outfits: outfits,
        favorites: favorites,
        history: history,
        preferences: preferences,
        photos: photos,
      );
  }

  bool _isReadablePhotoData(String value) {
    final match = RegExp(
      r'^data:([^;,]+);base64,([A-Za-z0-9+/=\s]*)$',
      dotAll: true,
    ).firstMatch(value);
    if (match == null) {
      return false;
    }
    try {
      base64Decode(match.group(2)!.replaceAll(RegExp(r'\s+'), ''));
      return true;
    } on FormatException {
      return false;
    }
  }

  Map<String, dynamic> _validatePhoto(
    Map<String, dynamic> record,
    Map<String, String> photos, {
    bool allowRootReference = false,
    Set<String> allowedMissingPhotos = const <String>{},
  }) {
    final copy = Map<String, dynamic>.from(record);
    final embedded = copy.remove('photoData');
    final path = copy['photoPath'];
    if (embedded != null) {
      if (path is! String ||
          embedded is! String ||
          !embedded.startsWith('data:')) {
        throw const FormatException('Ссылка на фото повреждена');
      }
      final registered = photos[path];
      if (registered != embedded) {
        throw const FormatException('Фото отсутствует в архиве');
      }
    } else if (allowRootReference) {
      if (path is String &&
          _isPhotoPath(path) &&
          !photos.containsKey(path) &&
          !allowedMissingPhotos.contains(path)) {
        throw const FormatException('В архиве отсутствует файл фото');
      }
    } else if (path case final String value when !value.startsWith('data:')) {
      throw const FormatException('В архиве отсутствует файл фото');
    }
    return copy;
  }

  Map<String, dynamic> _encodePhoto(
    Map<String, dynamic> record,
    Map<String, String> photos,
  ) {
    final path = record['photoPath'];
    final embedded = path is String ? photos[path] : null;
    return <String, dynamic>{
      ...record,
      if (embedded case final String value) 'photoData': value,
    };
  }

  bool _isPhotoPath(String? path) =>
      path != null && path.isNotEmpty && !path.startsWith('data:');

  bool _looksLikeZip(List<int> bytes) =>
      bytes.length >= 2 && bytes[0] == 0x50 && bytes[1] == 0x4b;

  String _decodeUtf8(List<int> bytes) {
    try {
      return utf8.decode(bytes);
    } on FormatException {
      throw const FormatException('Это не резервная копия dressee');
    }
  }

  Uint8List? _decodePhotoData(String? embedded) {
    if (embedded == null) return null;
    final match = RegExp(
      r'^data:([^;,]+);base64,(.*)$',
      dotAll: true,
    ).firstMatch(embedded);
    if (match == null) return null;
    try {
      return base64Decode(match.group(2)!.replaceAll(RegExp(r'\s+'), ''));
    } on FormatException {
      return null;
    }
  }

  String _photoExtension(String path) {
    final dot = path.lastIndexOf('.');
    final separator = path.lastIndexOf(RegExp(r'[/\\]'));
    if (dot <= separator) return '.jpg';
    final extension = path.substring(dot).toLowerCase();
    return switch (extension) {
      '.jpg' || '.jpeg' || '.png' || '.gif' || '.webp' => extension,
      _ => '.jpg',
    };
  }

  String _photoMime(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  String _photoDataUrl(Uint8List bytes, String entryName) =>
      'data:${_photoMime(entryName)};base64,${base64Encode(bytes)}';

  List<T> _decodeList<T>(
    String? raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (raw == null) {
      return <T>[];
    }
    final decoded = jsonDecode(raw);
    final List<dynamic> items;
    if (decoded is List) {
      items = decoded;
    } else if (decoded is Map) {
      final version = decoded[LocalDataMigrations.versionField];
      if (version is int && version > LocalDataMigrations.currentVersion) {
        throw const FormatException(
          'Данные созданы более новой версией приложения',
        );
      }
      final rawItems = decoded[LocalDataMigrations.itemsField];
      if (version != LocalDataMigrations.currentVersion || rawItems is! List) {
        throw const FormatException('Локальные данные повреждены');
      }
      items = rawItems;
    } else {
      throw const FormatException('Локальные данные повреждены');
    }
    return items.map((element) {
      if (element is! Map) {
        throw const FormatException('Локальная запись повреждена');
      }
      return fromJson(Map<String, dynamic>.from(element));
    }).toList();
  }

  _LibraryData _decodeLibrary(String? raw) {
    if (raw == null) {
      return _LibraryData.empty();
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Локальная библиотека повреждена');
    }
    final data = Map<String, dynamic>.from(decoded);
    final version = data[LocalDataMigrations.versionField];
    if (version is int && version > LocalDataMigrations.currentVersion) {
      throw const FormatException(
        'Данные созданы более новой версией приложения',
      );
    }
    if (version != null && version != LocalDataMigrations.currentVersion) {
      throw const FormatException('Локальная библиотека повреждена');
    }
    final rawFavorites = data['favorites'];
    final rawHistory = data['history'];
    if (rawFavorites is! List || rawHistory is! List) {
      throw const FormatException('Локальная библиотека повреждена');
    }
    final favorites = <String, Outfit>{};
    for (final value in rawFavorites) {
      if (value is! Map) {
        throw const FormatException('Избранное повреждено');
      }
      final outfit = Outfit.fromJson(Map<String, dynamic>.from(value));
      favorites[outfit.id] = outfit;
    }
    final history = <String, HistoryEntry>{};
    for (final value in rawHistory) {
      if (value is! Map || value['outfit'] is! Map) {
        throw const FormatException('История повреждена');
      }
      final entry = Map<String, dynamic>.from(value);
      final outfit = Outfit.fromJson(
        Map<String, dynamic>.from(entry['outfit'] as Map),
      );
      final shownAt = DateTime.tryParse('${entry['shownAt']}');
      if (shownAt == null) {
        throw const FormatException('Дата истории повреждена');
      }
      history[outfit.id] = HistoryEntry(outfit: outfit, shownAt: shownAt);
    }
    return _LibraryData(favorites: favorites, history: history);
  }
}

class _BackupArchive {
  const _BackupArchive({
    required this.wardrobe,
    required this.outfits,
    required this.favorites,
    required this.history,
    required this.preferences,
    required this.photos,
  });

  final List<Map<String, dynamic>> wardrobe;
  final List<Map<String, dynamic>> outfits;
  final List<Map<String, dynamic>> favorites;
  final List<Map<String, dynamic>> history;
  final List<Map<String, dynamic>> preferences;
  final Map<String, String> photos;
}

class _LibraryData {
  const _LibraryData({required this.favorites, required this.history});

  factory _LibraryData.empty() => _LibraryData(
    favorites: <String, Outfit>{},
    history: <String, HistoryEntry>{},
  );

  final Map<String, Outfit> favorites;
  final Map<String, HistoryEntry> history;
}
