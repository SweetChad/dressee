import 'dart:convert';

import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';

import 'local_data_changes.dart';
import 'local_data_migrations.dart';
import 'local_storage.dart';
import 'local_storage_keys.dart';
import 'local_write_queue.dart';

/// A [LibraryRepository] that keeps favorites and history in [LocalStorage].
///
/// Both lists live under a single JSON key. Every method loads the current
/// snapshot, mutates it and writes it back, so separate instances over the same
/// storage observe each other's writes and survive an application restart.
///
/// Missing, corrupt or wrongly shaped data is treated as an empty library
/// instead of throwing; the next write replaces it with a valid snapshot.
class LocalLibraryRepository implements LibraryRepository {
  LocalLibraryRepository({
    required this.storage,
    this.schemaNotices,
    this.changes,
  });

  static const String storageKey = LocalStorageKeys.library;

  final LocalStorage storage;
  final SchemaVersionNotifier? schemaNotices;
  final LocalDataChanges? changes;

  @override
  Future<List<Outfit>> getFavorites() {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      final sorted = data.favorites.values.toList()
        ..sort((a, b) {
          final byDate = a.createdAt.compareTo(b.createdAt);
          return byDate != 0 ? byDate : a.id.compareTo(b.id);
        });
      return List<Outfit>.unmodifiable(sorted);
    });
  }

  @override
  Future<bool> isFavorite(String outfitId) {
    return runLocalWrite(storage, storageKey, () async {
      return (await _load()).favorites.containsKey(outfitId);
    });
  }

  @override
  Future<void> addFavorite(Outfit outfit) {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      data.favorites[outfit.id] = outfit;
      await _persist(data);
    });
  }

  @override
  Future<void> removeFavorite(String outfitId) {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      if (data.favorites.remove(outfitId) == null) {
        return;
      }
      data.favoriteRecords.remove(outfitId);
      await _persist(data);
    });
  }

  @override
  Future<List<HistoryEntry>> getHistory() {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      final sorted = data.history.values.toList()
        ..sort((a, b) {
          final byDate = b.shownAt.compareTo(a.shownAt);
          return byDate != 0 ? byDate : a.outfit.id.compareTo(b.outfit.id);
        });
      return List<HistoryEntry>.unmodifiable(sorted);
    });
  }

  @override
  Future<void> addToHistory(Outfit outfit, DateTime shownAt) {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      data.history[outfit.id] = HistoryEntry(outfit: outfit, shownAt: shownAt);
      await _persist(data);
    });
  }

  @override
  Future<void> clearHistory() {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      if (data.history.isEmpty) {
        return;
      }
      data.history.clear();
      data.historyRecords.clear();
      await _persist(data);
    });
  }

  Future<_LibraryData> _load() async {
    try {
      final decoded = await LocalDataMigrations.loadCurrent(
        storage: storage,
        key: storageKey,
        listDataset: false,
        migrations: LocalDataMigrations.libraryMigrations,
        notifier: schemaNotices,
      );
      if (decoded == null) {
        return _LibraryData.empty();
      }
      final rawFavorites = decoded['favorites'];
      final rawHistory = decoded['history'];
      if (rawFavorites is! List || rawHistory is! List) {
        return _LibraryData.empty();
      }
      final data = _LibraryData.empty();
      for (final entry in decoded.entries) {
        if (entry.key == LocalDataMigrations.versionField ||
            entry.key == 'favorites' ||
            entry.key == 'history') {
          continue;
        }
        data.extraFields[entry.key] = entry.value;
      }
      for (final element in rawFavorites) {
        if (element is! Map) {
          return _LibraryData.empty();
        }
        final raw = Map<String, dynamic>.from(element);
        final outfit = Outfit.fromJson(raw);
        data.favorites[outfit.id] = outfit;
        data.favoriteRecords[outfit.id] = raw;
      }
      for (final element in rawHistory) {
        if (element is! Map) {
          return _LibraryData.empty();
        }
        final raw = Map<String, dynamic>.from(element);
        final rawOutfit = raw['outfit'];
        if (rawOutfit is! Map) {
          return _LibraryData.empty();
        }
        final outfitMap = Map<String, dynamic>.from(rawOutfit);
        final outfit = Outfit.fromJson(outfitMap);
        final shownAt = DateTime.tryParse('${raw['shownAt']}');
        if (shownAt == null) {
          return _LibraryData.empty();
        }
        data.history[outfit.id] = HistoryEntry(
          outfit: outfit,
          shownAt: shownAt,
        );
        data.historyRecords[outfit.id] = raw;
        data.historyOutfitRecords[outfit.id] = outfitMap;
      }
      return data;
    } on UnsupportedSchemaVersionException {
      rethrow;
    } on Object catch (_) {
      return _LibraryData.empty();
    }
  }

  Future<void> _persist(_LibraryData data) async {
    final favorites = data.favorites.values
        .map((outfit) {
          final raw = data.favoriteRecords[outfit.id];
          final json = outfit.toJson();
          return raw == null ? json : <String, dynamic>{...raw, ...json};
        })
        .toList(growable: false);

    final history = data.history.values
        .map((entry) {
          final raw = data.historyRecords[entry.outfit.id];
          final rawOutfit = data.historyOutfitRecords[entry.outfit.id];
          final outfitJson = entry.outfit.toJson();
          final encodedEntry = <String, dynamic>{
            'outfit': rawOutfit == null
                ? outfitJson
                : <String, dynamic>{...rawOutfit, ...outfitJson},
            'shownAt': entry.shownAt.toIso8601String(),
          };
          return raw == null
              ? encodedEntry
              : <String, dynamic>{...raw, ...encodedEntry};
        })
        .toList(growable: false);

    final encoded = jsonEncode(<String, dynamic>{
      ...data.extraFields,
      LocalDataMigrations.versionField: LocalDataMigrations.currentVersion,
      'favorites': favorites,
      'history': history,
    });
    await storage.write(storageKey, encoded);
    changes?.notifyChanged();
  }
}

class _LibraryData {
  _LibraryData({required this.favorites, required this.history});

  factory _LibraryData.empty() => _LibraryData(
    favorites: <String, Outfit>{},
    history: <String, HistoryEntry>{},
  );

  final Map<String, Outfit> favorites;
  final Map<String, HistoryEntry> history;
  final Map<String, Map<String, dynamic>> favoriteRecords =
      <String, Map<String, dynamic>>{};
  final Map<String, Map<String, dynamic>> historyRecords =
      <String, Map<String, dynamic>>{};
  final Map<String, Map<String, dynamic>> historyOutfitRecords =
      <String, Map<String, dynamic>>{};
  final Map<String, dynamic> extraFields = <String, dynamic>{};
}
