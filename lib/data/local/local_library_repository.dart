import 'dart:convert';

import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';

import 'local_storage.dart';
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
  LocalLibraryRepository({required this.storage});

  static const String storageKey = 'dressee.library.v1';

  final LocalStorage storage;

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
      await _persist(data);
    });
  }

  Future<_LibraryData> _load() async {
    final raw = await storage.read(storageKey);
    if (raw == null) {
      return _LibraryData.empty();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return _LibraryData.empty();
      }
      final rawFavorites = decoded['favorites'];
      final rawHistory = decoded['history'];
      if (rawFavorites is! List || rawHistory is! List) {
        return _LibraryData.empty();
      }
      final favorites = <String, Outfit>{};
      for (final element in rawFavorites) {
        if (element is! Map) {
          return _LibraryData.empty();
        }
        final outfit = Outfit.fromJson(Map<String, dynamic>.from(element));
        favorites[outfit.id] = outfit;
      }
      final history = <String, HistoryEntry>{};
      for (final element in rawHistory) {
        if (element is! Map) {
          return _LibraryData.empty();
        }
        final rawOutfit = element['outfit'];
        if (rawOutfit is! Map) {
          return _LibraryData.empty();
        }
        final outfit = Outfit.fromJson(Map<String, dynamic>.from(rawOutfit));
        final shownAt = DateTime.tryParse('${element['shownAt']}');
        if (shownAt == null) {
          return _LibraryData.empty();
        }
        history[outfit.id] = HistoryEntry(outfit: outfit, shownAt: shownAt);
      }
      return _LibraryData(favorites: favorites, history: history);
    } catch (_) {
      return _LibraryData.empty();
    }
  }

  Future<void> _persist(_LibraryData data) async {
    final encoded = jsonEncode(<String, dynamic>{
      'favorites': data.favorites.values
          .map((outfit) => outfit.toJson())
          .toList(),
      'history': data.history.values
          .map(
            (entry) => <String, dynamic>{
              'outfit': entry.outfit.toJson(),
              'shownAt': entry.shownAt.toIso8601String(),
            },
          )
          .toList(),
    });
    await storage.write(storageKey, encoded);
  }
}

class _LibraryData {
  _LibraryData({
    required this.favorites,
    required this.history,
  });

  factory _LibraryData.empty() => _LibraryData(
    favorites: <String, Outfit>{},
    history: <String, HistoryEntry>{},
  );

  final Map<String, Outfit> favorites;
  final Map<String, HistoryEntry> history;
}
